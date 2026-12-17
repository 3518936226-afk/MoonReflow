///|
test "exact global scroll coordinates are opt-in and budgeted" {
  let v = @moonreflow.Viewport(width=3, height=2)
  v.append("012345\n你a\n\nabcdefg")
  @debug.assert_eq(v.total_rows(), None)
  assert_false(v.measure(budget=1))
  assert_false(v.seek_row(1L))
  assert_true(v.measure(budget=2))
  @debug.assert_eq(v.total_rows(), Some(7L))
  assert_true(v.seek_row(4L))
  @debug.assert_eq(v.rows().map(r => r.text), ["abc", "def"])
  @debug.assert_eq(v.row_number(line=3, offset=4), Some(5L))
  v.append("hi")
  @debug.assert_eq(v.total_rows(), Some(7L))
  assert_true(v.edit(line=1, start=0, end=2, insert="xxxxxxxxxx"))
  @debug.assert_eq(v.total_rows(), Some(10L))
  @debug.assert_eq(v.row_number(line=3, offset=4), Some(8L))
  @debug.assert_eq(v.rows().map(r => r.text), ["abc", "def"])
  v.resize(width=2, height=5)
  assert_false(v.measure(budget=0))
  @debug.assert_eq(v.total_rows(), None)
  assert_true(v.measure(budget=3))
  @debug.assert_eq(v.total_rows(), Some(14L))
  assert_false(v.seek_row(-1L))
  assert_false(v.seek_row(14L))
}

///|
test "rank and selection follow many retention turns, including an index skipped for a full turn" {
  let v = @moonreflow.Viewport(width=2, height=3, keep_lines=5)
  for i in 0..<100 {
    let k = i % 5 + 1
    v.append("X".repeat(k) + "\n")
    if i < 55 || i > 65 {
      assert_true(v.measure(budget=5))
      let text = Array::makei(v.last_line() - v.first_line() + 1, j => {
        v.source(v.first_line() + j).unwrap()
      }).join("\n")
      let expected = @moonreflow.wrap(text, width=2)
      @debug.assert_eq(v.total_rows(), Some(expected.length().to_int64()))
      for n, r in expected {
        let id = v.first_line() + r.line
        @debug.assert_eq(
          v.row_number(line=id, offset=r.start),
          Some(n.to_int64()),
        )
        assert_true(v.seek_row(n.to_int64()))
        let top = v.rows()[0]
        @debug.assert_eq((top.line, top.start, top.text), (id, r.start, r.text))
      }
    }
  }
}
