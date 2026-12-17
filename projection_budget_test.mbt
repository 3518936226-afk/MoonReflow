///|
test "equal-sized lines do not steal each other's projection on every resize" {
  let v = @moonreflow.Viewport(
    width=90,
    height=128,
    keep_lines=10,
    cache_lines=8,
  )
  v.append("中".repeat(1024) + "\n" + "文".repeat(1024))
  for w in [90, 89, 88, 87, 86] {
    v.resize(width=w, height=128)
    ignore(v.rows())
  }
  @debug.assert_eq(v.work(), (7168L, 7L))
}

///|
test "a larger ineligible line does not evict a useful projection" {
  let v = @moonreflow.Viewport(
    width=90,
    height=128,
    keep_lines=10,
    cache_lines=8,
  )
  v.append("中".repeat(1024) + "\n" + "文".repeat(1024) + "\t")
  for w in [90, 89, 88, 87, 86] {
    v.resize(width=w, height=128)
    ignore(v.rows())
  }
  @debug.assert_eq(v.work(), (7173L, 7L))
}
