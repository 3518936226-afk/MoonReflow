///|
test "bounded indexing includes a live tail and never charges more than the scan budget" {
  for term in ["", "\n"] {
    let v = @moonreflow.Viewport(width=80, height=1)
    v.append("中文ab🧩".repeat(100000) + term)
    let mut calls = 0
    while true {
      let before = v.work().0
      let done = v.measure_slice(budget=4093)
      calls += 1
      let after = v.work().0
      assert_true(after - before <= 4093L)
      if done {
        break
      }
      assert_true(v.total_rows() is None)
      assert_false(v.seek_row(0L))
      @debug.assert_eq(v.work().0, after)
      assert_true(calls < 155)
    }
    assert_true(calls >= 147)
    let expected = if term == "" { 10000L } else { 10001L }
    @debug.assert_eq(v.total_rows(), Some(expected))
    @debug.assert_eq(v.work().0, 600000L)
    assert_true(v.seek_row(expected - 1L))
  }
}

///|
test "slices survive ring eviction, appends, edits, width changes and partial legacy measurements" {
  let v = @moonreflow.Viewport(width=3, height=8, keep_lines=4, cache_lines=1)
  v.append("a\n🇨🇳x\n12")
  assert_false(v.measure_slice(budget=2))
  assert_false(v.measure_slice(budget=1))
  assert_true(v.edit(line=1, start=0, end=5, insert="a🧩"))
  v.resize(width=2, height=8)
  assert_false(v.measure_slice(budget=1))
  v.append("\ne\u{301}")
  assert_false(v.measure(budget=1))
  v.append("\n🤖")
  let mut i = 0
  while !v.measure_slice(budget=1) {
    i += 1
    assert_true(i < 20)
  }
  @debug.assert_eq(v.total_rows(), Some(5L))
  @debug.assert_eq(v.rows().map(r => r.text), [
    "a", "🧩", "12", "e\u{301}", "🤖",
  ])
  // A one-slot frame walk displaced the tail. Rebuild its three units in slices.
  v.append("x")
  assert_false(v.measure_slice(budget=2))
  assert_true(v.measure_slice(budget=2))
  @debug.assert_eq(v.total_rows(), Some(6L))
}

///|
test "empty lines cost budget and a partial live grapheme can still grow" {
  let v = @moonreflow.Viewport(width=2, height=5)
  v.append("\n\na✈")
  assert_false(v.measure_slice(budget=0))
  assert_false(v.measure_slice(budget=1))
  @debug.assert_eq(v.measured_lines(), 1)
  assert_false(v.measure_slice(budget=2))
  assert_true(v.total_rows() is None)
  v.append("\u{fe0f}\nz")
  while !v.measure_slice(budget=1) {

  }
  @debug.assert_eq(v.total_rows(), Some(5L))
  @debug.assert_eq(v.rows().map(r => r.text), ["", "", "a", "✈️", "z"])
}
