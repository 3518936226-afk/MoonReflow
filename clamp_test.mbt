///|
test "temporarily shrinking below the preferred row keeps the reader visible and restores the preference" {
  let v = @moonreflow.Viewport(width=8, height=5)
  v.append("a\nb\nc\nd\ne\n读者📍\nf\ng")
  assert_true(v.pin(line=5, offset=2, at=4))
  for h in [5, 2, 1, 3, 6] {
    v.resize(width=8, height=h)
    let screen = v.rows()
    let expected = (h - 1).min(4)
    @debug.assert_eq(screen[expected].text, "读者📍")
    @debug.assert_eq(v.locate(line=5, offset=2).unwrap().row, expected)
    @debug.assert_eq(v.anchor().unwrap().at, 4)
  }
}
