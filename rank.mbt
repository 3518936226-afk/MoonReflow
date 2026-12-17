///|
/// A Fenwick tree over 128-line pages. Each retained committed line has
/// one 32-bit height. Only page aggregates need 64 bits. Physical slots
/// follow a ring so eviction never shifts a prefix or renumbers a line.
/// The active line is deliberately outside this tree.
priv struct Directory {
  epoch : Int32
  capacity : Int32
  // -1 means a width change invalidated even the empty prefix.
  mut next : Int32
  mut known : Int32
  limits : Array[Int32]
  heights : Array[Int32]
  tree : Array[Int64]
}

///|
fn Directory::new(first : Int32, cap : Int32) -> Directory {
  {
    epoch: first,
    capacity: cap,
    next: first,
    known: first,
    limits: [],
    heights: [],
    tree: [],
  }
}

///|
fn Directory::slot(self : Directory, id : Int32) -> Int32 {
  (id - self.epoch) % self.capacity
}

///|
fn Directory::pages(self : Directory, count : Int32) -> Int64 {
  let mut i = count
  let mut sum = 0L
  while i > 0 {
    sum += self.tree[i - 1]
    i = i & (i - 1)
  }
  sum
}

///|
/// A positive code stores a height that depends on the current width.
/// A nonpositive code stores the negated intrinsic width of a single
/// unwrapped line without tabs or substitutions. For any window at
/// least that wide, its height MUST stay one. Empty lines use zero.
fn fit_code(index : Wrap) -> Int32 {
  let rows = index.count()
  if rows == 1 && !index.special {
    if index.plain {
      -index.size
    } else {
      -index.widths[0]
    }
  } else {
    rows
  }
}

///|
fn needed(code : Int32) -> Int32 {
  if code > 0 {
    1_048_577
  } else {
    -code
  }
}

///|
fn Directory::height(self : Directory, i : Int32) -> Int32 {
  self.heights[i].max(1)
}

///|
fn Directory::set_limit(
  self : Directory,
  slot : Int32,
  value : Int32,
  previous : Int32,
) -> Unit {
  let page = slot >> 7
  let next = needed(value)
  if page == self.limits.length() {
    self.limits.push(next)
  } else if next >= self.limits[page] {
    self.limits[page] = next
  } else if previous == self.limits[page] {
    // On a decrease of the maximum, inspect just this page. Never
    // discard the maximum of a different line on a partial rebuild.
    let first = page << 7
    let mut bound = 0
    for j in first..<(first + (self.heights.length() - first).min(128)) {
      bound = bound.max(needed(self.heights[j]))
      if bound == previous {
        break
      }
    }
    self.limits[page] = bound
  }
}

///|
fn Directory::reuse(self : Directory, w : Int32, budget : Int32) -> Int32 {
  if self.next >= self.known {
    return 0
  }
  let i = self.slot(self.next)
  if self.limits[i >> 7] <= w {
    // Never skip across the page, ring seam, initialization frontier or
    // caller's budget, even when every retained line is known to fit.
    let available = (128 - (i & 127)).min(self.capacity - i)
    available.min(self.known - self.next).min(budget)
  } else if needed(self.heights[i]) <= w {
    1
  } else {
    0
  }
}

///|
fn Directory::invalidate(self : Directory, line : Int32) -> Unit {
  // An edit outside the current valid prefix must not leave a false
  // proof behind. Keep its previous height until measurement catches up.
  if line < self.known {
    let i = self.slot(line)
    self.heights[i] = self.height(i)
    self.limits[i >> 7] = 1_048_577
  }
}

///|
fn Directory::put(self : Directory, line : Int32, code : Int32) -> Unit {
  let slot = self.slot(line)
  let page = (slot >> 7) + 1
  if page > self.tree.length() {
    // Include older pages covered by the new Fenwick node.
    self.tree.push(self.pages(page - 1) - self.pages(page & (page - 1)))
  }
  let mut previous = -1
  let old = if slot == self.heights.length() {
    self.heights.push(code)
    0
  } else {
    let prior = self.heights[slot]
    previous = needed(prior)
    self.heights[slot] = code
    prior.max(1)
  }
  self.set_limit(slot, code, previous)
  self.known = self.known.max(line + 1)
  let delta = (code.max(1) - old).to_int64()
  if delta == 0L {
    return
  }
  let mut i = page
  while i <= self.tree.length() {
    self.tree[i - 1] += delta
    i += i & -i
  }
}

///|
fn Directory::prefix(self : Directory, slots : Int32) -> Int64 {
  let full = slots >> 7
  let mut total = self.pages(full)
  for i in (full << 7)..<slots {
    total += self.height(i).to_int64()
  }
  total
}

///|
/// Sum [first, line) in retained order. It crosses at most one ring seam.
fn Directory::before(self : Directory, first : Int32, line : Int32) -> Int64 {
  let lo = self.slot(first)
  let n = line - first
  let rest = self.capacity - lo
  if n <= rest {
    self.prefix(lo + n) - self.prefix(lo)
  } else {
    self.prefix(self.capacity) - self.prefix(lo) + self.prefix(n - rest)
  }
}

///|
/// Locate a row measured from the first physical slot. A single Fenwick
/// descent plus at most one page scan, independent of scrolling distance.
fn Directory::select_slot(self : Directory, target : Int64) -> (Int32, Int32) {
  let mut step = 1
  while step <= self.tree.length() / 2 {
    step *= 2
  }
  let mut page = 0
  let mut left = target
  while step > 0 {
    let next = page + step
    if next <= self.tree.length() && self.tree[next - 1] <= left {
      left -= self.tree[next - 1]
      page = next
    }
    step = step >> 1
  }
  let mut i = page << 7
  while self.height(i).to_int64() <= left {
    left -= self.height(i).to_int64()
    i += 1
  }
  (i, left.to_int())
}

///|
fn Directory::select(self : Directory, first : Int32, target : Int64) -> Cursor {
  let start = self.slot(first)
  let total = self.pages(self.tree.length())
  let t = self.prefix(start) + target
  let (slot, row) = self.select_slot(if t >= total { t - total } else { t })
  let rel = if slot >= start {
    slot - start
  } else {
    self.capacity - start + slot
  }
  { line: first + rel, row, }
}

///|
/// Prepare exact scroll coordinates for at most `budget` more committed
/// lines. Completion is explicit. New committed lines require another call,
/// a tail-only append does not. A width change requires fresh validation.
/// A certificate can skip guaranteed single rows without segmentation.
/// The budget counts hard lines, not time or the number of characters.
pub fn Viewport::measure(self : Viewport, budget~ : Int32) -> Bool {
  let directory = match self.directory {
    Some(d) => d
    None => {
      let d = Directory::new(self.first_line(), self.store.capacity)
      self.directory = Some(d)
      d
    }
  }
  if directory.next < 0 {
    directory.next = self.first_line()
  }
  let mut n = budget
  while n > 0 && directory.next < self.last_line() {
    let line = directory.next
    let skip = directory.reuse(self.policy.width, n)
    if skip > 0 {
      directory.next += skip
      n -= skip
    } else {
      directory.put(line, fit_code(self.index(line)))
      directory.next += 1
      n -= 1
    }
  }
  directory.next == self.last_line()
}

///|
/// Exact number of visible and offscreen physical rows when ready.
/// Returns None instead of an estimate or an implicit full reflow.
pub fn Viewport::total_rows(self : Viewport) -> Int64? {
  guard self.directory is Some(d) && d.next == self.last_line() else {
    return None
  }
  let prefix = d.before(self.first_line(), self.last_line())
  Some(prefix + self.index(self.last_line()).count().to_int64())
}

///|
/// Get the absolute physical row of a source offset, zero-based from the
/// first retained line. Only the required prefix must be measured.
pub fn Viewport::row_number(
  self : Viewport,
  line~ : Int32,
  offset~ : Int32 = 0,
) -> Int64? {
  guard self.directory is Some(d) &&
    line >= self.first_line() &&
    line <= d.next &&
    offset >= 0 &&
    offset <= self.store.length(line) else {
    return None
  }
  let row = self.index(line).locate(offset)
  Some(d.before(self.first_line(), line) + row.to_int64())
}

///|
/// Put a physical row at the top. Requires a ready index, and does not
/// change state on an invalid request. Explicit seeking enters pinned mode.
pub fn Viewport::seek_row(self : Viewport, row : Int64) -> Bool {
  guard self.directory is Some(d) && d.next == self.last_line() && row >= 0L else {
    return false
  }
  let prefix = d.before(self.first_line(), self.last_line())
  let dest = if row >= prefix {
    let line = self.last_line()
    if row - prefix >= self.index(line).count().to_int64() {
      return false
    }
    Cursor::{ line, row: (row - prefix).to_int(), }
  } else {
    d.select(self.first_line(), row)
  }
  self.pin(line=dest.line, offset=self.index(dest.line).start(dest.row))
}
