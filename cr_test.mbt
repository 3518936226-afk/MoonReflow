///|
test "inserting text between a pending CR and a later LF interrupts the pair" {
  let v = @moonreflow.Viewport(width=8, height=4)
  v.append("a\r")
  assert_true(v.edit(line=1, start=0, end=0, insert="b"))
  v.append("\nc")
  @debug.assert_eq(v.rows().map(r => r.text), ["a", "b", "c"])
}
