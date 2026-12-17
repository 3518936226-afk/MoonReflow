///|
/// A half-open interval in a retained hard line, measured in UTF-16.
#derive(Eq, Debug)
pub struct Match {
  line : Int32
  start : Int32
  end : Int32
}

///|
/// Find the first case-sensitive literal match at or after a source
/// coordinate. Scans at most max_lines hard lines, starting with line
/// (by default the first retained line). No layout or navigation is
/// performed. An offset inside a surrogate pair advances to its end.
/// No normalization, wrapping around EOF or cross-line matching.
pub fn Viewport::find(
  self : Viewport,
  needle : String,
  line? : Int32,
  offset~ : Int32 = 0,
  max_lines~ : Int32 = 2147483647,
) -> Match? {
  let from = line.unwrap_or(self.first_line())
  if needle.is_empty() ||
    needle.contains("\n") ||
    needle.contains("\r") ||
    max_lines <= 0 ||
    from < self.first_line() ||
    from > self.last_line() ||
    offset < 0 ||
    offset > self.store.length(from) {
    return None
  }
  let n = max_lines.min(self.last_line() - from + 1)
  for i in from..<(from + n) {
    let text = self.source(i).unwrap()
    let mut x = if i == from { offset } else { 0 }
    if x < text.length() && text[x].is_trailing_surrogate() {
      x += 1
    }
    if text[x:].find(needle[:]) is Some(at) {
      return Some({ line: i, start: x + at, end: x + at + needle.length(), })
    }
  }
  None
}
