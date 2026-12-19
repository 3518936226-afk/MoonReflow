///|
test "bounded ingestion refuses a too-long line without partial append or stale pin" {
  let v = @moonreflow.Viewport(width=4, height=3)
  v.append("one\r")
  assert_true(v.pin(line=0))
  let state = v.rows()
  assert_false(v.try_append("\ntwo\nabcd👩", max_line_units=5))
  @debug.assert_eq(v.rows(), state)
  assert_true(v.try_append("\ntwo", max_line_units=3))
  @debug.assert_eq(v.last_line(), 1)
  @debug.assert_eq(v.source(1), Some("two"))
  assert_false(v.try_append("x", max_line_units=3))
  assert_true(v.try_append("\na", max_line_units=3))
  @debug.assert_eq(v.source(2), Some("a"))
}

///|
test "end-of-line pin remains with the last character as text continues" {
  let v = @moonreflow.Viewport(width=3, height=1)
  v.append("abc")
  assert_true(v.pin(line=0, offset=3))
  @debug.assert_eq(v.locate(line=0, offset=3), None)
  v.append("d")
  @debug.assert_eq(v.rows()[0].text, "abc")
}
