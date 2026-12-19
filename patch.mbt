///|
/// A replayable screen update. Set the new height to length. Before
/// writing updates, copy from the immutable PRIOR frame at y + shift
/// for every in-range y. A positive shift scrolls content upward. Then
/// apply each (y,row) pair. Rows at y >= length must be cleared.
#derive(Eq, Debug)
pub struct Patch {
  shift : Int32
  length : Int32
  updates : Array[(Int32, Row)]
}

///|
/// Find the single vertical translation that retains the most unchanged
/// rows, using the strict (line,start) order of viewport frames. Equal
/// text alone does not qualify because hit testing needs source identity.
/// Ties favor smaller movements. Disable shifting for a fixed-grid host.
/// Replay is exact even when the caller supplies unsorted arrays, though
/// maximum reuse is guaranteed only for normal, unmodified frames.
pub fn diff(
  previous : ArrayView[Row],
  current : ArrayView[Row],
  allow_shift~ : Bool = true,
) -> Patch {
  let (shift, updates) = frame_changes(previous, current, allow_shift, r => r)
  { shift, length: current.length(), updates, }
}

///|
fn[T : Eq] frame_changes(
  previous : ArrayView[T],
  current : ArrayView[T],
  allow_shift : Bool,
  row : (T) -> Row,
) -> (Int32, Array[(Int32, T)]) {
  let mut shift = 0
  if allow_shift && !previous.is_empty() && !current.is_empty() {
    let votes : Map[Int32, Int32] = Map([])
    let mut best = 0
    let mut i = 0
    let mut j = 0
    while i < previous.length() && j < current.length() {
      let a = row(previous[i])
      let b = row(current[j])
      if a.line < b.line || (a.line == b.line && a.start < b.start) {
        i += 1
      } else if a.line > b.line || a.start > b.start {
        j += 1
      } else {
        if previous[i] == current[j] {
          let delta = i - j
          let count = votes.get_or_default(delta, 0) + 1
          votes[delta] = count
          if count > best || (count == best && delta.abs() < shift.abs()) {
            best = count
            shift = delta
          }
        }
        i += 1
        j += 1
      }
    }
  }
  let updates = []
  for y in 0..<current.length() {
    let index = y + shift
    if index < 0 || index >= previous.length() || previous[index] != current[y] {
      updates.push((y, current[y]))
    }
  }
  (shift, updates)
}
