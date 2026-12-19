///|
test "a wider directory can skip entire validated pages without layout" {
  let v = @moonreflow.Viewport(width=64, height=2, cache_lines=1)
  v.append("🔎 记录 12345\n".repeat(4097))
  assert_true(v.measure(budget=5000))
  let work = v.work()
  v.resize(width=45, height=2)
  @debug.assert_eq(v.total_rows(), None)
  assert_false(v.measure(budget=300))
  @debug.assert_eq(v.row_number(line=303), None)
  assert_true(v.measure(budget=3797))
  @debug.assert_eq(v.work(), work)
  @debug.assert_eq(v.total_rows(), Some(4098L))
}

///|
test "a changed height needs no scan when only the tab remains uncertain" {
  let v = @moonreflow.Viewport(width=20, height=2, cache_lines=1)
  v.append("ab\n".repeat(192) + "abcdefghijk\na\tb\n" + "xyz\n".repeat(210))
  assert_true(v.measure(budget=500))
  let (units, builds) = v.work()
  v.resize(width=8, height=2)
  assert_true(v.measure(budget=500))
  @debug.assert_eq(v.work(), (units + 3L, builds + 1L))
  @debug.assert_eq(v.total_rows(), Some(407L))
  v.resize(width=21, height=2)
  assert_true(v.measure(budget=500))
  @debug.assert_eq(v.total_rows(), Some(405L))
}

///|
test "edits during a partial rebuild invalidate old fit proofs" {
  let v = @moonreflow.Viewport(width=6, height=2, cache_lines=1, keep_lines=257)
  v.append("ab\n".repeat(256))
  assert_true(v.measure(budget=500))
  v.resize(width=5, height=2)
  assert_false(v.measure(budget=90))
  assert_true(v.edit(line=110, start=0, end=2, insert="0123456789x"))
  assert_true(v.edit(line=80, start=0, end=2, insert="01234567"))
  v.resize(width=4, height=2)
  assert_true(v.measure(budget=500))
  @debug.assert_eq(v.total_rows(), Some(260L))
  assert_true(v.seek_row(113L))
  @debug.assert_eq(v.rows()[0].text, "89x")
  v.append("🇯🇵\n".repeat(132))
  assert_true(v.measure(budget=500))
  v.resize(width=1, height=2)
  assert_true(v.measure(budget=500))
  @debug.assert_eq(v.total_rows(), Some(381L))
  v.resize(width=6, height=2)
  assert_true(v.measure(budget=500))
  @debug.assert_eq(v.total_rows(), Some(257L))
  assert_true(v.seek_row(255L))
  @debug.assert_eq(v.rows()[0].line, 387)
}

///|
test "even a one-line directory is unavailable after a width change until measured" {
  let v = @moonreflow.Viewport(width=11, height=5, keep_lines=1)
  assert_true(v.measure(budget=0))
  v.resize(width=4, height=3)
  @debug.assert_eq(v.total_rows(), None)
  @debug.assert_eq(v.row_number(line=0), None)
  assert_false(v.seek_row(0L))
  @debug.assert_eq(v.anchor(), None)
  assert_true(v.measure(budget=0))
  assert_true(v.seek_row(0L))
}
