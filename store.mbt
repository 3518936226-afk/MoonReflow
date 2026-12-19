///|
/// Only the open line needs chunked storage. The last fragment accepts
/// small appends, but we never concatenate an unbounded prefix per token.
priv struct Tail {
  parts : Array[String]
  starts : Array[Int32]
  mut size : Int32
}

///|
fn Tail::new() -> Tail {
  { parts: [], starts: [], size: 0, }
}

///|
fn Tail::add(self : Tail, text : String) -> Unit {
  if text.is_empty() {
    return
  }
  let last = self.parts.length() - 1
  if last >= 0 && self.parts[last].length() <= 512 - text.length() {
    self.parts[last] = self.parts[last] + text
  } else {
    self.starts.push(self.size)
    self.parts.push(text)
  }
  self.size += text.length()
}

///|
fn Tail::all(self : Tail) -> String {
  match self.parts {
    [] => ""
    [only] => only
    _ => self.parts.join("")
  }
}

///|
fn floor_index(offsets : Array[Int32], offset : Int32) -> Int32 {
  match offsets.binary_search(offset) {
    Ok(i) => i
    Err(i) => (i - 1).max(0)
  }
}

///|
fn Tail::range(self : Tail, start : Int32, end : Int32) -> String {
  if start == end {
    return ""
  }
  let i = floor_index(self.starts, start)
  let j = floor_index(self.starts, end - 1)
  if i == j {
    let base = self.starts[i]
    return self.parts[i][start - base:end - base].to_owned()
  }
  let out = StringBuilder(capacity=end - start)
  out.write_view(self.parts[i][start - self.starts[i]:])
  for k in (i + 1)..<j {
    out.write_string(self.parts[k])
  }
  out.write_view(self.parts[j][:end - self.starts[j]])
  out.to_string()
}

///|
/// Committed lines occupy a ring. Line IDs never get reused on eviction.
priv struct Store {
  lines : Array[String]
  colors : Map[Int32, Array[Band]]
  capacity : Int32
  tail : Tail
  mut last : Int32
  mut cr : Bool
}

///|
fn Store::new(capacity : Int32) -> Store {
  {
    lines: [],
    colors: Map([]),
    capacity,
    tail: Tail::new(),
    last: 0,
    cr: false,
  }
}

///|
fn Store::first(self : Store) -> Int32 {
  (self.last - self.capacity + 1).max(0)
}

///|
fn Store::length(self : Store, line : Int32) -> Int32 {
  if line == self.last {
    self.tail.size
  } else {
    self.lines[line % self.capacity].length()
  }
}

///|
fn Store::range(
  self : Store,
  line : Int32,
  start : Int32,
  end : Int32,
) -> String {
  if line == self.last {
    self.tail.range(start, end)
  } else {
    self.lines[line % self.capacity][start:end].to_owned()
  }
}

///|
fn Store::finish(self : Store, piece : String) -> Unit {
  let text = if self.tail.size == 0 {
    piece
  } else {
    self.tail.add(piece)
    let s = self.tail.all()
    self.tail.parts.clear()
    self.tail.starts.clear()
    self.tail.size = 0
    s
  }
  let slot = self.last % self.capacity
  if slot == self.lines.length() {
    self.lines.push(text)
  } else {
    self.lines[slot] = text
  }
  self.last += 1
  if self.last >= self.capacity {
    if !self.colors.is_empty() {
      self.colors.remove(self.last - self.capacity)
    }
    self.lines[self.last % self.capacity] = ""
  }
}

///|
fn Store::append(self : Store, text : String, style : Int32) -> Unit {
  if text.is_empty() {
    return
  }
  let mut pos = if self.cr && text[0].to_int() == 10 { 1 } else { 0 }
  self.cr = false
  let mut start = pos
  while pos < text.length() {
    let c = text[pos].to_int()
    if c == 10 || c == 13 {
      if style != 0 {
        self.color_tail(pos - start, style)
      }
      self.finish(text[start:pos].to_owned())
      if c == 13 {
        if pos + 1 == text.length() {
          self.cr = true
        } else if text[pos + 1].to_int() == 10 {
          pos += 1
        }
      }
      start = pos + 1
    }
    pos += 1
  }
  if start < pos {
    if style != 0 {
      self.color_tail(pos - start, style)
    }
    self.tail.add(text[start:pos].to_owned())
  }
}

///|
/// Cursor for the preflight pass. The view and its layout are untouched.
priv struct Admission {
  mut n : Int32
  mut lines : Int32
  mut cr : Bool
}

///|
fn Store::admission(self : Store) -> Admission {
  { n: self.tail.size, lines: self.last, cr: self.cr, }
}

///|
fn Store::fits(self : Store, chunk : String, cap : Int32) -> Bool {
  let n = self.tail.size
  if cap < n {
    return false
  }
  // Most single chunks need no scan or cursor allocation.
  if chunk.length() <= cap - n && chunk.length() <= 2147483646 - self.last {
    return true
  }
  self.admission().accept(chunk, cap)
}

///|
fn Admission::accept(self : Admission, chunk : String, cap : Int32) -> Bool {
  let mut n = self.n
  let mut lines = self.lines
  let mut cr = self.cr
  for i in 0..<chunk.length() {
    let u = chunk[i].to_int()
    if u == 10 || u == 13 {
      if !(u == 10 && cr) {
        if lines == 2147483646 {
          return false
        }
        lines += 1
      }
      n = 0
    } else {
      if n == cap {
        return false
      }
      n += 1
    }
    cr = u == 13
  }
  self.n = n
  self.lines = lines
  self.cr = cr
  true
}
