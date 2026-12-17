///|
test "reuse a proven two-row height even when the actual soft break changes" {
  let s = "中".repeat(48) + "end"
  let v = @moonreflow.Viewport(width=60, height=3, cache_lines=1)
  v.append((s + "\n").repeat(300))
  assert_true(v.measure(budget=301))
  let old = v.work()
  for w in [72, 80, 66, 59, 51, 52] {
    v.resize(width=w, height=3)
    assert_true(v.measure(budget=301))
    @debug.assert_eq(v.work(), old)
  }
  @debug.assert_eq(v.total_rows(), Some(601L))
  assert_true(v.seek_row(201L))
  // 52 physical cells consume 26 single-unit CJK characters.
  @debug.assert_eq(v.rows()[0].start, 26)
  @debug.assert_eq(v.rows()[0].text, "中".repeat(22) + "end")
  @debug.assert_eq(v.rows()[0].line, 100)
}

///|
test "rounding by total width would undercount a wide cluster at the boundary" {
  let v = @moonreflow.Viewport(width=4, height=2, cache_lines=1)
  v.append("中中中\nabcabc\n")
  assert_true(v.measure(budget=2))
  @debug.assert_eq(v.total_rows(), Some(5L))
  v.resize(width=3, height=2)
  assert_true(v.measure(budget=2))
  @debug.assert_eq(v.total_rows(), Some(6L))
  @debug.assert_eq(v.row_number(line=1), Some(3L))
  v.resize(width=6, height=2)
  assert_true(v.measure(budget=2))
  @debug.assert_eq(v.total_rows(), Some(3L))
}

///|
test "compact height fields have an exact fallback outside the packed range" {
  let v = @moonreflow.Viewport(width=2, height=2, cache_lines=2)
  v.append(
    "x".repeat(4096) +
    "\n" +
    "x".repeat(4097) +
    "\n" +
    "x".repeat(1_048_576) +
    "\n",
  )
  assert_true(v.measure(budget=3))
  @debug.assert_eq(v.total_rows(), Some(528386L))
  v.resize(width=3, height=2)
  assert_true(v.measure(budget=3))
  @debug.assert_eq(v.total_rows(), Some(352259L))
}
