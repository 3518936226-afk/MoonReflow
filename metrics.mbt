///|
/// Number of physical row entries held across cache slots, including
/// entries for inactive widths. This diagnostic walks the fixed-size cache.
pub fn Viewport::cached_rows(self : Viewport) -> Int64 {
  let mut total = 0L
  for entry in self.cache {
    if entry is Some(slot) {
      total += slot.index.starts.length().to_int64()
    }
  }
  total
}
