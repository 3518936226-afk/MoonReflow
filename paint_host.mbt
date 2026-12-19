///|
/// A host value whose measured width agrees with the requested cell count.
/// Substitutions affect this value only. Source coordinates remain unchanged.
pub struct HostText[T] {
  value : T
  substituted : Bool
}

///|
/// Convert a painted row or painted span for a renderer with its own width
/// policy. The callback returns the prepared value and its measured width.
/// Only the width of the entire supplied string is guaranteed. Split at
/// style or cursor boundaries when those intermediate positions matter.
///
/// On disagreement, replace conflicting clusters with the same number of
/// ASCII question marks (zero for a nonspacing cluster). Measure the joined
/// result again. A renderer that cannot even fit the plain fallback gets
/// None. Use this with painted output, never to sanitize untrusted input.
pub fn[T] Viewport::fit_paint(
  self : Viewport,
  text : String,
  columns~ : Int32,
  render~ : (String) -> (T, Int32),
) -> HostText[T]? {
  if columns < 0 || columns > self.policy.width {
    return None
  }
  let (value, width) = render(text)
  if width == columns {
    return Some({ value, substituted: false, })
  }
  let cuts = @cells.boundaries(text)
  let out = StringBuilder()
  let mut total = 0
  let mut valid = true
  for i in 1..<cuts.length() {
    let part = text[cuts[i - 1]:cuts[i]].to_owned()
    let n = @cells.columns(part, ambiguous_wide=self.policy.wide)
    if n < 0 || n > columns - total {
      valid = false
      break
    }
    total += n
    let (_, actual) = render(part)
    if n == actual {
      out.write_string(part)
    } else {
      out.write_string("?".repeat(n))
    }
  }
  if valid && total == columns {
    let (repaired, actual) = render(out.to_string())
    if actual == columns {
      return Some({ value: repaired, substituted: true, })
    }
  }
  let (fallback, actual) = render("?".repeat(columns))
  if actual == columns {
    Some({ value: fallback, substituted: true, })
  } else {
    None
  }
}
