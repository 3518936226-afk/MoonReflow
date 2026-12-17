///|
test "scroll one display row, pause at history, and resume at the tail" {
  let v = @moonreflow.Viewport(width=3, height=2)
  v.append("012345\nabc\nuvw")
  v.scroll(-1)
  @debug.assert_eq(v.rows().map(r => r.text), ["345", "abc"])
  v.append("\nX")
  @debug.assert_eq(v.rows().map(r => r.text), ["345", "abc"])
  v.scroll(1)
  assert_false(v.is_following())
  v.scroll(1)
  assert_true(v.is_following())
  @debug.assert_eq(v.rows().map(r => r.text), ["uvw", "X"])
}
