///|
/// A visible source cluster. start/end refer to the original hard line.
/// text_start/text_end refer to the rendered Row.text, including expansion
/// of prior tabs and replacements. All four offsets are half-open UTF-16.
/// column and columns instead refer to terminal cells.
#derive(Eq, Debug)
pub struct CellBox {
  row : Int32
  column : Int32
  columns : Int32
  start : Int32
  end : Int32
  text_start : Int32
  text_end : Int32
}

///|
priv enum Target {
  Source(Int32)
  Cell(Int32)
}

///|
fn Viewport::box_on(
  self : Viewport,
  line : Int32,
  index : Wrap,
  i : Int32,
  y : Int32,
  target : Target,
) -> CellBox? {
  let start = index.start(i)
  let raw = self.store.range(line, start, index.end(i))
  let mut shown = 0
  let mut result = None
  each_cell(raw, self.policy, (a, b, x, n, mode, separate) => {
    if separate {
      shown += 1
    }
    let matched = match target {
      Cell(col) => x <= col && col < x + n
      Source(pos) => start + a <= pos && pos < start + b
    }
    let next = shown + (if mode == 0 { b - a } else { n })
    if matched {
      result = Some(CellBox::{
        row: y,
        column: x,
        columns: n,
        start: start + a,
        end: start + b,
        text_start: shown,
        text_end: next,
      })
    }
    shown = next
    !matched
  })
  result
}

///|
/// Resolve an offset inside a visible grapheme, including a combining
/// mark or the second surrogate of a scalar. Endpoints and offscreen
/// coordinates have no box. A zero-width grapheme may have zero columns.
pub fn Viewport::locate(
  self : Viewport,
  line~ : Int32,
  offset~ : Int32,
) -> CellBox? {
  if offset < 0 || line < self.first_line() || line > self.last_line() {
    return None
  }
  if offset >= self.store.length(line) {
    return None
  }
  guard self.screen_y(line, offset) is Some(y) else { return None }
  let index = self.index(line)
  let i = index.locate(offset)
  self.box_on(line, index, i, y, Source(offset))
}

///|
/// Map a visible terminal cell to the first UTF-16 offset of its grapheme.
/// Both halves of a wide glyph and every expanded tab cell hit one position.
/// Coordinates in empty padding have no source.
pub fn Viewport::hit(self : Viewport, row~ : Int32, column~ : Int32) -> Anchor? {
  if row < 0 || row >= self.height || column < 0 || column >= self.policy.width {
    return None
  }
  guard self.screen_cursor(row) is Some(dest) else { return None }
  let index = self.index(dest.line)
  match self.box_on(dest.line, index, dest.row, row, Cell(column)) {
    Some(box) => Some({ line: dest.line, offset: box.start, at: row, })
    None => None
  }
}

///|
/// Keep the grapheme under a pointer at the same preferred screen row.
pub fn Viewport::pin_at(self : Viewport, row~ : Int32, column~ : Int32) -> Bool {
  match self.hit(row~, column~) {
    None => false
    Some(pos) => self.pin(line=pos.line, offset=pos.offset, at=row)
  }
}

///|
/// Top in absolute display coordinates. Reuse the directory even for tall
/// windows, and avoid indexing a remote live tail for a pinned reader.
fn Viewport::frame_rank(self : Viewport, d : Directory) -> Int64 {
  match self.focus {
    Some(a) => {
      let base = d.before(self.first_line(), a.line)
      let rank = base + self.index(a.line).locate(a.offset).to_int64()
      (rank - self.preferred_row(a).to_int64()).max(0L)
    }
    None => (self.total_rows().unwrap() - self.height.to_int64()).max(0L)
  }
}

///|
/// A point query never needs to materialize another row's display text.
fn Viewport::screen_cursor(self : Viewport, y : Int32) -> Cursor? {
  if self.directory is Some(d) && d.next == self.last_line() {
    let target = self.frame_rank(d) + y.to_int64()
    let prefix = d.before(self.first_line(), self.last_line())
    if target < prefix {
      return Some(d.select(self.first_line(), target))
    }
    let row = target - prefix
    if row >= self.index(self.last_line()).count().to_int64() {
      return None
    }
    return Some({ line: self.last_line(), row: row.to_int(), })
  }
  let top = match self.focus {
    Some(a) => self.top_for(a)
    None => self.tail_top()
  }
  let mut line = top.line
  let mut i = top.row.to_int64() + y.to_int64()
  while line <= self.last_line() {
    let count = self.index(line).count().to_int64()
    if i < count {
      return Some({ line, row: i.to_int(), })
    }
    i -= count
    line += 1
  }
  None
}

///|
fn Viewport::screen_y(self : Viewport, line : Int32, offset : Int32) -> Int32? {
  if self.directory is Some(d) && d.next == self.last_line() {
    let top = self.frame_rank(d)
    let base = d.before(self.first_line(), line)
    if base >= top + self.height.to_int64() {
      return None
    }
    let y = base + self.index(line).locate(offset).to_int64() - top
    return if y >= 0L && y < self.height.to_int64() {
      Some(y.to_int())
    } else {
      None
    }
  }
  let top = match self.focus {
    Some(a) => self.top_for(a)
    None => self.tail_top()
  }
  if line < top.line {
    return None
  }
  let mut y = -top.row.to_int64()
  for i in top.line..<line {
    y += self.index(i).count().to_int64()
    if y >= self.height.to_int64() {
      return None
    }
  }
  y += self.index(line).locate(offset).to_int64()
  if y >= 0L && y < self.height.to_int64() {
    Some(y.to_int())
  } else {
    None
  }
}
