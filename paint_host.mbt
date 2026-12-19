///|
/// A host value whose measured width agrees with the requested cell count.
/// Substitutions affect this value only. Source coordinates remain unchanged.
pub struct HostText[T] {
  value : T
  substituted : Bool
}

///|
/// Convert a painted row or painted span for a renderer with its own width
/// policy. Split at cursor and style boundaries when intermediate positions
/// matter. Opposite width errors inside an accepted block can cancel out.
///
/// On disagreement, probe groups of complete graphemes and refine mismatched
/// groups. Repeated short fragments can share a width within this call.
/// A renderer should measure the same text consistently. The assembled
/// value always receives a fresh measurement. If probes run out, use a full
/// span of question marks. Return None if the host cannot fit even that.
/// There are at most max(0, max_probes) + 3 render calls per invocation,
/// including the first measurement, recheck and final fallback. This bounds
/// calls, not the cost of rendering one very large string.
pub fn[T] Viewport::fit_paint(
  self : Viewport,
  text : String,
  columns~ : Int32,
  render~ : (String) -> (T, Int32),
  max_probes~ : Int32 = 256,
) -> HostText[T]? {
  if columns < 0 || columns > self.policy.width {
    return None
  }
  let (value, width) = render(text)
  if width == columns {
    return Some({ value, substituted: false, })
  }
  if max_probes > 0 {
    let probes : PaintProbes = { left: max_probes, saved: {}, }
    if self.repair_paint(text, columns, render, probes) is Some(fixed) {
      let (repaired, actual) = render(fixed)
      if actual == columns {
        return Some({ value: repaired, substituted: true, })
      }
    }
  }
  let (fallback, actual) = render("?".repeat(columns))
  if actual == columns {
    Some({ value: fallback, substituted: true, })
  } else {
    None
  }
}

///|
/// Pairs of exclusive source offset and cumulative width. A wide span
/// needs at most eight blocks per level. Small spans use individual
/// clusters. No boundary array proportional to the whole line is built.
fn Viewport::paint_blocks(
  self : Viewport,
  text : String,
) -> Array[(Int32, Int32)] {
  let len = text.length()
  let step = if len <= 32 { 1 } else { 1 + (len - 1) / 8 }
  let blocks = []
  let scanner = @cells.Scanner(ambiguous_wide=self.policy.wide)
  let mut start = 0
  let mut offset = 0
  let mut total = 0
  let mut last_break = (0, 0)
  for ch in text {
    let prior = scanner.width()
    if scanner.push(ch) {
      total += prior
      last_break = (offset, total)
      if offset - start >= step {
        blocks.push(last_break)
        start = offset
      }
    }
    offset += ch.utf16_len()
  }
  // A very long final cluster can hide every earlier boundary inside
  // the first block. Keep the prefix separate so recursion still shrinks.
  if blocks.is_empty() && last_break.0 > 0 {
    blocks.push(last_break)
  }
  blocks.push((len, total + scanner.width()))
  blocks
}

///|
/// Per invocation. A short repeated fragment can reuse its checked text
/// or its local repair. Never retain a renderer object, or share this cache
/// across calls. Equal text may have a different width in a different host.
priv struct PaintProbes {
  mut left : Int32
  saved : Map[String, (Int32, String)]
}

///|
/// The caller already measured this string and found a disagreement.
/// Discard the entire tentative result on an unexpected width or budget miss.
fn[T] Viewport::repair_paint(
  self : Viewport,
  text : String,
  columns : Int32,
  render : (String) -> (T, Int32),
  probes : PaintProbes,
) -> String? {
  let blocks = self.paint_blocks(text)
  if blocks[blocks.length() - 1].1 != columns {
    return None
  }
  if blocks.length() == 1 {
    return Some("?".repeat(columns))
  }
  let mut start = 0
  let mut used = 0
  let out = StringBuilder()
  for block in blocks {
    let (end, cumulative) = block
    let width = cumulative - used
    if width < 0 || width > columns - used {
      return None
    }
    let part = text[start:end].to_owned()
    // Bound retained text independently of the caller's probe limit.
    let short = part.length() <= 64
    let cached = if short { probes.saved.get(part) } else { None }
    if cached is Some((n, result)) && n == width {
      out.write_string(result)
    } else {
      if probes.left <= 0 {
        return None
      }
      let (_, actual) = render(part)
      probes.left -= 1
      let result = if actual == width {
        part
      } else if text.length() <= 32 {
        "?".repeat(width)
      } else {
        guard self.repair_paint(part, width, render, probes) is Some(fixed) else {
          return None
        }
        fixed
      }
      if short && probes.saved.length() < 64 {
        probes.saved[part] = (width, result)
      }
      out.write_string(result)
    }
    start = end
    used = cumulative
  }
  Some(out.to_string())
}
