///|
fn Viewport::valid_anchor(self : Viewport, a : Anchor) -> Bool {
  a.line >= self.first_line() &&
  a.line <= self.last_line() &&
  a.offset >= 0 &&
  a.offset <= self.store.length(a.line)
}

///|
/// Expand `[start, end]` within one source line to full extended grapheme
/// cluster boundaries. `offset == s.length()` represents the end-of-line
/// insertion point and adds no extra characters.
fn cluster_span(s : String, start : Int32, end : Int32) -> (Int32, Int32) {
  let len = s.length()
  if start == len {
    return (len, len)
  }
  if start == 0 && end == len {
    return (0, len)
  }
  let scan = @cells.Scanner()
  let mut i = 0
  let mut lo = 0
  for ch in s {
    if scan.push(ch) {
      if i <= start {
        lo = i
      }
      if i > end {
        return (lo, i)
      }
    }
    i += ch.utf16_len()
    if end == len && i > start {
      return (lo, len)
    }
  }
  (lo, i)
}

///|
/// Both hits include their whole grapheme. Source order wins over drag
/// direction and screen position. End-of-line selects an empty position.
/// Soft wraps disappear and hard lines are joined with LF. Tabs and raw
/// controls remain, so do not render the result directly in a terminal.
/// Invalid or evicted endpoints return None. Re-select after edits.
pub fn Viewport::selected_text(
  self : Viewport,
  a : Anchor,
  b : Anchor,
) -> String? {
  if !self.valid_anchor(a) || !self.valid_anchor(b) {
    return None
  }
  let (start, end) = if a.line < b.line ||
    (a.line == b.line && a.offset <= b.offset) {
    (a, b)
  } else {
    (b, a)
  }
  if start.line == end.line {
    let src = self.source(start.line).unwrap()
    let (lo, hi) = cluster_span(src, start.offset, end.offset)
    return if lo == 0 && hi == src.length() {
      Some(src)
    } else {
      Some(src[lo:hi].to_owned())
    }
  }
  let out = StringBuilder()
  let first_src = self.source(start.line).unwrap()
  let (lo, _) = cluster_span(first_src, start.offset, first_src.length())
  out.write_view(first_src[lo:])
  for line in (start.line + 1)..<end.line {
    out.write_char('\n')
    out.write_string(self.source(line).unwrap())
  }
  out.write_char('\n')
  let last_src = self.source(end.line).unwrap()
  let (_, hi) = cluster_span(last_src, 0, end.offset)
  out.write_view(last_src[:hi])
  Some(out.to_string())
}
