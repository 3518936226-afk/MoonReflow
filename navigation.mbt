///|
/// A source coordinate and a preferred screen row. The display row start is
/// never written back into this position during resize.
#derive(Eq, Debug)
pub struct Anchor {
  line : Int32
  offset : Int32
  at : Int32
}

///|
priv struct Cursor {
  line : Int32
  row : Int32
}

///|
/// Keep the row containing this UTF-16 offset at the requested screen row
/// if there is enough preceding text. End of line pins the last grapheme of nonempty text.
/// Invalid coordinates return false without changing the current view.
pub fn Viewport::pin(
  self : Viewport,
  line~ : Int32,
  offset~ : Int32 = 0,
  at~ : Int32 = 0,
) -> Bool {
  if line < self.first_line() ||
    line > self.last_line() ||
    offset < 0 ||
    offset > self.store.length(line) ||
    at < 0 {
    return false
  }
  let saved = if offset > 0 && offset == self.store.length(line) {
    self.index(line).cluster
  } else {
    offset
  }
  let next : Anchor? = Some({ line, offset: saved, at, })
  if self.evicted || self.focus != next {
    self.generation += 1L
    self.focus = next
    self.evicted = false
  }
  true
}

///|
/// None in live mode. The saved preferred screen row survives temporary
/// reductions in window height.
pub fn Viewport::anchor(self : Viewport) -> Anchor? {
  self.focus
}

///|
/// Whether a retained-line limit displaced the reader. Cleared by the next
/// successful navigation. A displaced reader stays on the oldest line.
pub fn Viewport::was_evicted(self : Viewport) -> Bool {
  self.evicted
}

///|
/// Return to the live tail and resume following new output.
pub fn Viewport::follow(self : Viewport) -> Unit {
  if self.focus is Some(_) || self.evicted {
    self.generation += 1L
  }
  self.focus = None
  self.evicted = false
}

///|
/// Whether new output is followed automatically.
pub fn Viewport::is_following(self : Viewport) -> Bool {
  self.focus is None
}

///|
/// Change the window without eagerly recomputing any offscreen rows.
/// If the original width is restored, unmodified cached lines can be reused.
pub fn Viewport::resize(
  self : Viewport,
  width~ : Int32,
  height~ : Int32,
) -> Unit {
  let p = policy(width, self.policy.tab, self.policy.wide)
  if self.policy.width != p.width && self.directory is Some(d) {
    d.next = -1
    d.pending = None
  }
  let h = height.clamp(min=1, max=1_048_576)
  if self.policy.width != p.width || self.height != h {
    self.generation += 1L
  }
  self.policy = p
  self.height = h
}

///|
fn Viewport::retreat(self : Viewport, from : Cursor, rows : Int32) -> Cursor {
  let mut line = from.line
  let mut row = from.row
  let mut left = rows
  while left > row && line > self.first_line() {
    left -= row + 1
    line -= 1
    row = self.index(line).count() - 1
  }
  { line, row: (row - left).max(0), }
}

///|
fn Viewport::preferred_row(self : Viewport, a : Anchor) -> Int32 {
  a.at.min(self.height - 1)
}

///|
fn Viewport::top_for(self : Viewport, a : Anchor) -> Cursor {
  let line = a.line
  let row = self.index(line).locate(a.offset)
  self.retreat({ line, row, }, self.preferred_row(a))
}

///|
fn Viewport::from_top(self : Viewport, top : Cursor) -> Array[Row] {
  let mut line = top.line
  let mut i = top.row
  let out = []
  while line <= self.last_line() && out.length() < self.height {
    let index = self.index(line)
    while i < index.count() && out.length() < self.height {
      out.push(self.row(line, index, i))
      i += 1
    }
    line += 1
    i = 0
  }
  out
}

///|
fn Viewport::tail_top(self : Viewport) -> Cursor {
  let line = self.last_line()
  let row = self.index(line).count() - 1
  self.retreat({ line, row, }, self.height - 1)
}

///|
fn Viewport::forward(self : Viewport, from : Cursor, rows : Int32) -> Cursor {
  let mut line = from.line
  let mut row = from.row
  let mut left = rows
  while left > 0 {
    let available = self.index(line).count() - row
    if left < available || line == self.last_line() {
      row += left.min(available - 1)
      break
    }
    left -= available
    line += 1
    row = 0
  }
  { line, row, }
}

///|
fn Viewport::scroll_indexed(
  self : Viewport,
  d : Directory,
  delta : Int32,
) -> Unit {
  let first = self.first_line()
  let last = self.last_line()
  let mut prefix = -1L
  let from = self.frame_rank(d)
  if self.focus is None || (self.focus is Some(anchor) && anchor.line == last) {
    prefix = d.before(first, last)
  }
  let next = if delta < 0 {
    (from + delta.to_int64()).max(0L)
  } else {
    if prefix < 0L {
      prefix = d.before(first, last)
    }
    let total = prefix + self.index(last).count().to_int64()
    let tail = (total - self.height.to_int64()).max(0L)
    if delta.to_int64() >= tail - from {
      self.follow()
      return
    }
    from + delta.to_int64()
  }
  if next == from {
    return
  }
  let dest = if prefix >= 0L && next >= prefix {
    Cursor::{ line: last, row: (next - prefix).to_int(), }
  } else {
    d.select(first, next)
  }
  ignore(self.pin(line=dest.line, offset=self.index(dest.line).start(dest.row)))
}

///|
/// Move by physical rows. Negative values read earlier output. Moving
/// down to a full tail frame resumes follow mode. A zero delta is a no-op.
pub fn Viewport::scroll(self : Viewport, delta : Int32) -> Unit {
  if delta == 0 || (self.is_following() && delta > 0) {
    return
  }
  if self.directory is Some(d) && d.ready(self.last_line()) {
    self.scroll_indexed(d, delta)
    return
  }
  let from = match self.focus {
    Some(a) => self.top_for(a)
    None => self.tail_top()
  }
  let next = if delta < 0 {
    self.retreat(from, -delta.max(-2147483647))
  } else {
    let dest = self.forward(from, delta)
    let tail = self.tail_top()
    if dest.line > tail.line || (dest.line == tail.line && dest.row >= tail.row) {
      self.follow()
      return
    }
    dest
  }
  if next.line == from.line && next.row == from.row {
    return
  }
  let line = next.line
  let offset = self.index(line).start(next.row)
  ignore(self.pin(line~, offset~))
}

///|
/// Rebuild a source coordinate without moving a reader. Offsets are UTF-16
/// units. The consuming viewport checks line retention and offset bounds.
pub fn Anchor::Anchor(
  line~ : Int32,
  offset~ : Int32,
  at~ : Int32 = 0,
) -> Anchor {
  { line, offset, at, }
}
