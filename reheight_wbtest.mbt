///|
test "reheight validates equality, zero, overflow, width-1 and uncertified bounds" {
  // Zero and small widths: w == 1 is rejected by reheight so 2-cell glyphs fall back.
  @debug.assert_eq(reheight(0, 2), Some(0))
  @debug.assert_eq(reheight(0, 1), None)
  @debug.assert_eq(reheight(0, 0), None)
  @debug.assert_eq(lower(0), 0)
  @debug.assert_eq(upper(0), 1_048_576)
  @debug.assert_eq(lower(-(1 << 11)), 1)
  @debug.assert_eq(upper(-(1 << 11)), 1_048_576)
  @debug.assert_eq(reheight(-(2 << 11), 1), None)
  // w == 2: W == 3 is exact (3 + 1 == 4); W == 4 fails (4 + 1 > 4).
  @debug.assert_eq(reheight(-(2 << 11), 2), Some(-(2 << 11)))
  @debug.assert_eq(reheight(-(3 << 11), 2), Some(-((3 << 11) | 1)))
  @debug.assert_eq(reheight(-(4 << 11), 2), None)
  // w == 3: W == 5 is exact equality (5 + 1 == 6); W == 6 fails (6 + 1 > 6).
  @debug.assert_eq(reheight(-(5 << 11), 3), Some(-((5 << 11) | 1)))
  @debug.assert_eq(reheight(-(6 << 11), 3), None)
  // w == 4: W == 10 is exact equality (10 + 2 == 12); W == 11 fails.
  @debug.assert_eq(reheight(-(10 << 11), 4), Some(-((10 << 11) | 2)))
  @debug.assert_eq(reheight(-(11 << 11), 4), None)
  // Uncertified positive heights must never be re-encoded.
  @debug.assert_eq(reheight(1, 10), None)
  @debug.assert_eq(reheight(2, 10), None)
  @debug.assert_eq(reheight(2049, 10), None)
  // 20-bit max cells and 11-bit height cap boundaries (no Int32 overflow).
  let max_cells = 1_048_575
  @debug.assert_eq(
    reheight(-(max_cells << 11), 1_048_576),
    Some(-(max_cells << 11)),
  )
  @debug.assert_eq(
    reheight(-(max_cells << 11), 2049),
    Some(-((max_cells << 11) | 511)),
  )
  @debug.assert_eq(reheight(-(max_cells << 11), 2048), None)
  @debug.assert_eq(reheight(-(max_cells << 11), 2), None)
  @debug.assert_eq(
    reheight(-(1_047_553 << 11), 1024),
    Some(-((1_047_553 << 11) | 1023)),
  )
  @debug.assert_eq(reheight(-(1_047_554 << 11), 1024), None)
  // Returned certificates must contain the target width in [lower, upper].
  let code = reheight(-(10 << 11), 4).unwrap()
  @debug.assert_eq(saved_height(code), 3)
  assert_true(lower(code) <= 4 && 4 <= upper(code))
}

///|
test "reheight changes row heights without re-clustering" {
  let v = Viewport(width=10, height=2, cache_lines=1)
  v.append("a中中\n".repeat(256))
  assert_true(v.measure(budget=300))
  @debug.assert_eq(v.total_rows(), Some(257L))
  // Reading the total may index the empty live line. Measure only committed work.
  let work = v.work()
  // Each line has W = 5; at width 3, k = 2 satisfies 5 + 1 <= 2 * 3.
  v.resize(width=3, height=2)
  assert_true(v.measure(budget=300))
  @debug.assert_eq(v.work(), work)
  @debug.assert_eq(v.total_rows(), Some(513L))
  @debug.assert_eq(v.row_number(line=255, offset=0), Some(510L))
  assert_true(v.seek_row(511L))
  @debug.assert_eq(v.rows()[0].text, "中")
  // Resizing back to width 5 restores height 1 without scanning.
  let after_seek = v.work()
  v.resize(width=5, height=2)
  assert_true(v.measure(budget=300))
  @debug.assert_eq(v.work(), after_seek)
  @debug.assert_eq(v.total_rows(), Some(257L))
}

///|
test "reheight falls back on tight double-width counterexample and width-1 replacement" {
  let v = Viewport(width=10, height=2, cache_lines=1)
  v.append("中中中\na中中a\n")
  assert_true(v.measure(budget=10))
  let (units, builds) = v.work()
  // Both lines have W = 6; at width 3, 6 + 1 > 6 so heights diverge (3 vs 2).
  v.resize(width=3, height=2)
  assert_true(v.measure(budget=10))
  @debug.assert_eq(v.work(), (units + 7L, builds + 2L))
  @debug.assert_eq(v.total_rows(), Some(6L))
  // At width 1, a 2-cell glyph becomes '?' (1 row) while "aa" becomes 2 rows.
  let v2 = Viewport(width=2, height=2, cache_lines=1)
  v2.append("中\naa\n")
  assert_true(v2.measure(budget=10))
  let (u2, b2) = v2.work()
  v2.resize(width=1, height=2)
  assert_true(v2.measure(budget=10))
  @debug.assert_eq(v2.work(), (u2 + 3L, b2 + 2L))
  @debug.assert_eq(v2.total_rows(), Some(4L))
}

///|
test "deferred page rebuild stays valid across repeated overwrites, positive entries, ring and edits" {
  let v = Viewport(width=20, height=2, cache_lines=1, keep_lines=200)
  v.append("abcdefghij\n".repeat(128))
  assert_true(v.measure(budget=200))
  let work = v.work()
  // Reheighting all 128 lines (W = 10, k = 1 -> 2 at width 6) defers rebuild.
  v.resize(width=6, height=2)
  assert_true(v.measure(budget=200))
  @debug.assert_eq(v.work(), work)
  @debug.assert_eq(v.total_rows(), Some(257L))
  let d = v.directory.unwrap()
  assert_true(d.limits[0].dirty)
  @debug.assert_eq(d.limits[0].lo, 1_048_577)
  @debug.assert_eq(d.limits[0].hi, 0)
  // Next pass at slot 0 rebuilds page bounds once to [6, 9] and skips the page.
  let before_skip = v.work()
  v.resize(width=8, height=2)
  assert_true(v.measure(budget=200))
  @debug.assert_eq(v.work(), before_skip)
  assert_false(d.limits[0].dirty)
  @debug.assert_eq(d.limits[0].lo, 6)
  @debug.assert_eq(d.limits[0].hi, 9)
  // Mix an uncertified tab line into the page, then overwrite another line and
  // verify the page bounds stay invalid so the tab line is never skipped.
  assert_true(v.edit(line=64, start=0, end=10, insert="a\tb"))
  assert_true(v.edit(line=0, start=0, end=10, insert="abcde"))
  v.resize(width=12, height=2)
  assert_true(v.measure(budget=200))
  @debug.assert_eq(v.total_rows(), Some(129L))
  v.resize(width=11, height=2)
  assert_true(v.measure(budget=200))
  @debug.assert_eq(v.total_rows(), Some(129L))
  assert_false(d.limits[0].dirty)
  @debug.assert_eq(d.limits[0].lo, 1_048_577)
  @debug.assert_eq(d.limits[0].hi, 0)
  // Turn the ring past keep_lines = 200, partially measure, invalidate via edit.
  v.append("a中中\n".repeat(120))
  assert_true(v.measure(budget=300))
  v.resize(width=3, height=2)
  assert_false(v.measure(budget=60))
  assert_true(
    v.edit(line=v.first_line() + 100, start=0, end=3, insert="0123456789"),
  )
  assert_true(v.measure(budget=300))
  let joined = Array::makei(v.last_line() - v.first_line() + 1, j => {
    v.source(v.first_line() + j).unwrap()
  }).join("\n")
  let expected = wrap(joined, width=3)
  @debug.assert_eq(v.total_rows(), Some(expected.length().to_int64()))
  @debug.assert_eq(
    v.row_number(line=v.last_line(), offset=0),
    Some((expected.length() - 1).to_int64()),
  )
}

///|
test "measure_slice reheights committed lines without scanning" {
  let v = Viewport(width=10, height=2, cache_lines=1)
  v.append("a中中\n".repeat(130))
  while !v.measure_slice(budget=7) {

  }
  let work = v.work()
  @debug.assert_eq(v.total_rows(), Some(131L))
  v.resize(width=3, height=2)
  let mut steps = 0
  while !v.measure_slice(budget=5) {
    steps += 1
    assert_true(steps < 200)
  }
  // The live tail has no certificate. Rebuild that one empty entry.
  @debug.assert_eq(v.work(), (work.0, work.1 + 1L))
  @debug.assert_eq(v.total_rows(), Some(261L))
  @debug.assert_eq(v.row_number(line=129, offset=0), Some(258L))
  assert_true(v.seek_row(259L))
}
