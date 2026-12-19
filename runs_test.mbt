///|
test "a rejected batch cannot evict a pin or spend the pending CR" {
  let v = @moonreflow.Viewport(width=4, height=3, keep_lines=3)
  v.append("a\nbc\r")
  assert_true(v.pin(line=0))
  assert_true(v.measure(budget=10))
  let before = v.styled_rows()
  let proof = v.total_rows()
  let work = v.work()
  let runs : Array[@moonreflow.Run] = [
    { text: "\nZ\n", style: 5, },
    { text: "👋", style: 6, },
    { text: "x", style: 7, },
  ]
  assert_false(v.try_append_runs(runs, max_line_units=2))
  @debug.assert_eq(v.styled_rows(), before)
  @debug.assert_eq(v.total_rows(), proof)
  @debug.assert_eq(v.work(), work)
  assert_false(v.was_evicted())
  assert_true(v.try_append_runs(runs, max_line_units=3))
  assert_true(v.was_evicted())
  @debug.assert_eq(v.first_line(), 1)
  @debug.assert_eq(v.last_line(), 3)
  @debug.assert_eq(v.source(2), Some("Z"))
  @debug.assert_eq(v.source(3), Some("👋x"))
  @debug.assert_eq(v.styled_rows()[2].spans.map(s => s.style), [6, 7])
}

///|
test "batches handle empty runs, CRLF between styles and a tail already near its cap" {
  let v = @moonreflow.Viewport(width=12, height=3)
  v.append("z")
  let runs : Array[@moonreflow.Run] = [
    { text: "z\r", style: -1, },
    { text: "", style: 3, },
    { text: "\n\nx", style: 4, },
    { text: "y", style: 4, },
  ]
  assert_false(v.try_append_runs(runs, max_line_units=1))
  assert_true(v.try_append_runs(runs, max_line_units=2))
  @debug.assert_eq(v.source(0), Some("zz"))
  @debug.assert_eq(v.source(1), Some(""))
  @debug.assert_eq(v.source(2), Some("xy"))
  @debug.assert_eq(v.styled_rows()[0].spans.map(s => s.style), [0, -1])
  @debug.assert_eq(v.styled_rows()[2].spans.map(s => s.style), [4])
  assert_false(v.try_append_runs([], max_line_units=1))
  assert_true(v.try_append_runs([], max_line_units=2))
}
