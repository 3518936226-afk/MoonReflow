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
  let source = self.store.range(r.line, r.start, r.end)
  let ends = @cells.boundaries(source)
  let mut col = 0
  for i in 1..<ends.length() {
    let start = ends[i - 1]
    let text = source[start:ends[i]].to_owned()
    let k = kind(source.get_char(start).unwrap())
    let w = @cells.columns(text, ambiguous_wide=self.policy.wide)
    col += advance(self.policy, k, col, w)
    if column < col {
      return Some({ line: r.line, offset: r.start + start, at: row, })
    }
  }
  None
}

///|
/// Keep the grapheme under a pointer at the same preferred screen row.
pub fn Viewport::pin_at(self : Viewport, row~ : Int32, column~ : Int32) -> Bool {
  match self.hit(row~, column~) {
    None => false
    Some(pos) => self.pin(line=pos.line, offset=pos.offset, at=row)
  }
}
