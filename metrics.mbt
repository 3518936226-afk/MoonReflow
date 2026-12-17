///|
/// Number of physical rows covered across cache slots, including
/// entries for inactive widths. This diagnostic walks the fixed-size cache.
pub fn Viewport::cached_rows(self : Viewport) -> Int64 {
  let mut total = 0L
  for entry in self.cache {
    if entry is Some(slot) {
      total += slot.index.count().to_int64()
    }
  }
  total
}

///|
/// Width in display cells of the optional long-line resize index. Zero
/// if absent or empty. This excludes padding in the last 4096-cell page.
pub fn Viewport::projected_cells(self : Viewport) -> Int32 {
  if self.hot_id >= 0 &&
    self.cache[self.hot_id % self.cache.length()] is Some(slot) &&
    slot.id == self.hot_id &&
    slot.index.projection is Some(p) {
    return p.total
  }
  0
}
