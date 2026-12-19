///|
/// A Fenwick tree over 128-line pages. Each retained committed line has
/// one 32-bit entry. Only page aggregates need 64 bits. Physical slots
/// follow a ring so eviction never shifts a prefix or renumbers a line.
/// The active line is deliberately outside this tree.
priv struct Directory {
  epoch : Int32
  capacity : Int32
  // -1 means a width change invalidated even the empty prefix.
  mut next : Int32
  mut known : Int32
  mut pending : Slot?
  mut slicing : Bool
  limits : Array[ValidWidths]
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
    pending: None,
    slicing: false,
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
/// A positive value is an ordinary height with no proof. Otherwise the
/// magnitude packs a 20-bit intrinsic cell count and (height - 1) in
/// 11 bits. A larger entry always falls back to the ordinary height.
fn fit_code(index : Wrap) -> Int32 {
  let rows = index.count()
  if rows > 2048 || index.special || !index.portable {
    return rows
  }
  let mut cells = 0
  if index.plain {
    cells = index.size
  } else {
    for width in index.widths {
      cells += width
      if cells > 1_048_575 {
        return rows
      }
    }
  }
  if cells > 1_048_575 {
    return rows
  }
  -((cells << 11) | (rows - 1))
}

///|
fn saved_height(code : Int32) -> Int32 {
  if code > 0 {
    code
  } else {
    (-code & 2047) + 1
  }
}

///|
/// Widths in this inclusive interval preserve a height, not particular
/// break offsets. For k rows and W cells require
///   (k-1) * w < W <= k * w - (k-1).
/// A nonfinal row wastes at most one cell. A kth break would require
/// the last two parts together to exceed w. See docs/ARCHITECTURE.md.
fn lower(code : Int32) -> Int32 {
  if code > 0 {
    return 1_048_577
  }
  let k = saved_height(code)
  let cells = -code >> 11
  if k == 1 {
    cells
  } else {
    ((cells + 2 * (k - 1)) / k).max(2)
  }
}

///|
fn upper(code : Int32) -> Int32 {
  if code > 0 {
    return 0
  }
  let k = saved_height(code)
  if k == 1 {
    1_048_576
  } else {
    ((-code >> 11) - 1) / (k - 1)
  }
}

///|
/// Re-encode a certified line's height for a new width when the proof
/// determines the exact row count without inspecting clusters.
/// Requires w >= 2 so 2-cell glyphs are never replaced by '?'.
/// For W >= 1 and k = ceil(W / w), the row count is exactly k when
/// W + (k - 1) <= k * w, equivalently (W - 1) % w + k <= w.
fn reheight(code : Int32, w : Int32) -> Int32? {
  if code > 0 || w < 2 {
    return None
  }
  let cells = -code >> 11
  if cells == 0 {
    return Some(0)
  }
  let k = (cells - 1) / w + 1
  if k > 2048 {
    return None
  }
  if (cells - 1) % w + k <= w {
    Some(-((cells << 11) | (k - 1)))
  } else {
    None
  }
}

///|
fn Directory::height(self : Directory, i : Int32) -> Int32 {
  saved_height(self.heights[i])
}

///|
priv struct ValidWidths {
  mut lo : Int32
  mut hi : Int32
  mut dirty : Bool
}

///|
fn Directory::rebuild_limit(self : Directory, page : Int32) -> Unit {
  let bounds = self.limits[page]
  let first = page << 7
  let end = first + (self.heights.length() - first).min(128)
  let mut lo = 0
  let mut hi = 1_048_576
  for j in first..<end {
    let code = self.heights[j]
    lo = lo.max(lower(code))
    hi = hi.min(upper(code))
    if code > 0 {
      break
    }
  }
  bounds.lo = lo
  bounds.hi = hi
  bounds.dirty = false
}

///|
fn Directory::set_limit(
  self : Directory,
  slot : Int32,
  value : Int32,
  previous : Int32,
) -> Unit {
  let page = slot >> 7
  let lo = lower(value)
  let hi = upper(value)
  if page == self.limits.length() {
    self.limits.push({ lo, hi, dirty: false, })
    return
  }
  let bounds = self.limits[page]
  if bounds.dirty {
    return
  }
  if previous != -2147483648 &&
    (
      (bounds.lo == lower(previous) && lo < bounds.lo) ||
      (bounds.hi == upper(previous) && hi > bounds.hi)
    ) {
    // Defer recomputing the intersection until the page is scanned from
    // its start, avoiding quadratic rescans during per-line updates.
    bounds.lo = 1_048_577
    bounds.hi = 0
    bounds.dirty = true
  } else {
    bounds.lo = bounds.lo.max(lo)
    bounds.hi = bounds.hi.min(hi)
  }
}

///|
fn Directory::reuse(self : Directory, w : Int32, budget : Int32) -> Int32 {
  if self.next >= self.known || budget <= 0 {
    return 0
  }
  let i = self.slot(self.next)
  let page = i >> 7
  let bounds = self.limits[page]
  if bounds.dirty && (i & 127) == 0 {
    self.rebuild_limit(page)
  }
  if bounds.lo <= w && w <= bounds.hi {
    // Never skip across the page, ring seam, initialization frontier or
    // caller's budget, even when every retained line is known to fit.
    let available = (128 - (i & 127)).min(self.capacity - i)
    available.min(self.known - self.next).min(budget)
  } else {
    let code = self.heights[i]
    if lower(code) <= w && w <= upper(code) {
      1
    } else {
      match reheight(code, w) {
        Some(next) => {
          self.put(self.next, next)
          1
        }
        None => 0
      }
    }
  }
}

///|
fn Directory::invalidate(self : Directory, line : Int32) -> Unit {
  // An edit outside the current valid prefix must not leave a false
  // proof behind. Keep its previous height until measurement catches up.
  if line < self.known {
    let i = self.slot(line)
    self.heights[i] = self.height(i)
    self.limits[i >> 7] = { lo: 1_048_577, hi: 0, dirty: false, }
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
  let mut previous = -2147483648
  let old = if slot == self.heights.length() {
    self.heights.push(code)
    0
  } else {
    let prior = self.heights[slot]
    previous = prior
    self.heights[slot] = code
    saved_height(prior)
  }
  self.set_limit(slot, code, previous)
  self.known = self.known.max(line + 1)
  let delta = (saved_height(code) - old).to_int64()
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
fn Viewport::prepare_directory(self : Viewport) -> Directory {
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
  directory
}

///|
/// Prepare exact scroll coordinates for at most `budget` more committed
/// lines. Completion is explicit. New committed lines require another call,
/// a tail-only append does not. A width change requires fresh validation.
/// A certificate can skip unchanged heights without segmentation.
/// The budget counts hard lines, not time or the number of characters.
pub fn Viewport::measure(self : Viewport, budget~ : Int32) -> Bool {
  let directory = self.prepare_directory()
  // Calling the legacy hard-line API restores its eager live-tail behavior.
  directory.pending = None
  directory.slicing = false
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
  guard self.directory is Some(d) && d.ready(self.last_line()) else {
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
    (!d.slicing || line < d.next) &&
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
  guard self.directory is Some(d) && d.ready(self.last_line()) && row >= 0L else {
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
