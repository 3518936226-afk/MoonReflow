///|
test "an anchor remembers a phrase, not the start of its current row" {
  let v = @moonreflow.Viewport(width=4, height=3)
  v.append("first\n0123456789\nlast")
  assert_true(v.pin(line=1, offset=6, at=1))
  @debug.assert_eq(v.rows().map(r => r.text), ["0123", "4567", "89"])
  v.resize(width=6, height=3)
  v.append("\nnever steal focus")
  @debug.assert_eq(v.rows().map(r => r.text), ["012345", "6789", "last"])
  v.resize(width=3, height=4)
  @debug.assert_eq(v.rows().map(r => r.text), ["345", "678", "9", "las"])
  assert_false(v.is_following())
  v.follow()
  assert_true(v.is_following())
  @debug.assert_eq(v.rows().map(r => r.text), ["ste", "al ", "foc", "us"])
}
