///|
/// Replace a grapheme-aligned interval within one retained hard line.
/// A pin follows the original text across insertion and clamps to the
/// left edge of deleted text. Invalid IDs, ranges and line breaks reject
/// the whole edit. For a live line the stream continues after the new end.
pub fn Viewport::edit(
  self : Viewport,
  line~ : Int32,
  start~ : Int32,
  end~ : Int32,
  insert~ : String,
  style~ : Int32 = 0,
) -> Bool {
  if start < 0 || end < start || insert.contains("\r") || insert.contains("\n") {
    return false
  }
  guard self.source(line) is Some(src) else { return false }
  if end > src.length() ||
    src.length() - (end - start) > 2147483646 - insert.length() {
    return false
  }
  if !edit_boundaries(src, start, end) {
    return false
  }
  if src[start:end] == insert[:] {
    return true
  }
  let next = src[:start].to_owned() + insert + src[end:].to_owned()
  self.generation += 1L
  self.store.splice_style(line, start, end, insert.length(), style)
  if line == self.last_line() {
    // A real edit of the open line interrupts any pending CR/LF pair.
    self.store.cr = false
    self.store.tail.parts.clear()
    self.store.tail.starts.clear()
    self.store.tail.size = 0
    self.store.tail.add(next)
  } else {
    self.store.lines[line % self.store.capacity] = next
  }
  let index = line % self.cache.length()
  if self.cache[index] is Some(old) && old.id == line {
    self.cache[index] = None
  }
  if self.directory is Some(d) {
    if d.pending is Some(job) && job.id == line {
      d.pending = None
    }
    if line < d.next {
      d.put(line, fit_code(self.index(line)))
    } else {
      d.invalidate(line)
    }
  }
  if self.focus is Some(a) && a.line == line && a.offset >= start {
    let offset = if a.offset < end {
      start
    } else {
      a.offset - (end - start) + insert.length()
    }
    // An edit can erase the entire suffix or pair a new regional
    // indicator with a previously independent one. Preserve source
    // affinity while snapping a remapped pin to the resulting cluster.
    self.focus = Some({ line, offset: edited_pin(next, offset), at: a.at, })
  }
  true
}

///|
fn edit_boundaries(s : String, start : Int32, end : Int32) -> Bool {
  if (start == 0 || start == s.length()) && (end == 0 || end == s.length()) {
    return true
  }
  let scan = @cells.Scanner()
  let mut i = 0
  let mut found = start == 0
  for ch in s {
    if scan.push(ch) {
      if i == start {
        found = true
      }
      if i >= end {
        return found && i == end
      }
      if i > start && !found {
        return false
      }
    }
    i += ch.utf16_len()
  }
  found && end == i
}

///|
fn edited_pin(s : String, offset : Int32) -> Int32 {
  if offset == 0 {
    return 0
  }
  let scan = @cells.Scanner()
  let mut i = 0
  let mut last = 0
  for ch in s {
    if scan.push(ch) {
      last = i
    }
    i += ch.utf16_len()
    if i > offset {
      break
    }
  }
  last
}
