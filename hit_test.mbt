///|
test "a screen column maps to a source cluster and remains stable after arbitrary reflow" {
  let v = @moonreflow.Viewport(width=6, height=3)
  v.append("X\nb👩🏽‍💻e\u{301}\tZ\nlast")
  @debug.assert_eq(v.rows().map(r => r.text), [
    "b👩🏽‍💻e\u{301}  ", "Z", "last",
  ])
  @debug.assert_eq(
    v.hit(row=0, column=2).map(p => (p.line, p.offset, p.at)),
    Some((1, 1, 0)),
  )
  @debug.assert_eq(v.hit(row=0, column=3).map(p => p.offset), Some(8))
  @debug.assert_eq(v.hit(row=0, column=5).map(p => p.offset), Some(10))
  assert_true(v.hit(row=0, column=6) is None)
  assert_true(v.hit(row=1, column=1) is None)
  assert_true(v.hit(row=-1, column=0) is None)
  assert_true(v.hit(row=100, column=1) is None)
  assert_true(v.pin_at(row=0, column=2))
  v.resize(width=2, height=2)
  @debug.assert_eq(v.rows().map(r => r.text), ["👩🏽‍💻", "e\u{301} "])
}
