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
  r : Row,
  y : Int32,
  target : Target,
) -> CellBox? {
  let raw = self.store.range(r.line, r.start, r.end)
  let mut shown = 0
  let mut result = None
  each_cell(raw, self.policy, (a, b, x, n, mode) => {
    let matched = match target {
      Cell(col) => x <= col && col < x + n
      Source(pos) => r.start + a <= pos && pos < r.start + b
    }
    let next = shown + (if mode == 0 { b - a } else { n })
    if matched {
      result = Some(CellBox::{
        row: y,
        column: x,
        columns: n,
        start: r.start + a,
        end: r.start + b,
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
  let visible = self.rows()
  for y in 0..<visible.length() {
    let r = visible[y]
    if r.line == line && offset >= r.start && offset < r.end {
      return self.box_on(r, y, Source(offset))
    }
  }
  None
}

///|
/// Map a visible terminal cell to the first UTF-16 offset of its grapheme.
/// Both halves of a wide glyph and every expanded tab cell hit one position.
/// Coordinates in empty padding have no source.
pub fn Viewport::hit(self : Viewport, row~ : Int32, column~ : Int32) -> Anchor? {
  if row < 0 || row >= self.height || column < 0 || column >= self.policy.width {
    return None
  }
  let visible = self.rows()
  if row >= visible.length() {
    return None
  }
  let r = visible[row]
  if column >= r.columns {
    return None
  }
  match self.box_on(r, row, Cell(column)) {
    Some(box) => Some({ line: r.line, offset: box.start, at: row, })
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
