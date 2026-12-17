///|
test "a removed long line must not retain its layout in an unrelated slot" {
  let v = @moonreflow.Viewport(width=1, height=1, keep_lines=1, cache_lines=512)
  v.append("中".repeat(8192))
  ignore(v.rows())
  @debug.assert_eq(v.cached_rows(), 8192L)
  v.append("\nb")
  assert_true(v.source(0) is None)
  @debug.assert_eq(v.cached_rows(), 0L)
  ignore(v.rows())
  @debug.assert_eq(v.cached_rows(), 1L)
}
