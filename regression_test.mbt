///|
test "VS16 moving a provisional glyph must return its cells to the previous row" {
  let v = @moonreflow.Viewport(width=2, height=3)
  v.append("a✈")
  @debug.assert_eq(v.rows().map(r => (r.text, r.columns)), [("a✈", 2)])
  v.append("\u{fe0f}")
  @debug.assert_eq(v.rows().map(r => (r.text, r.columns)), [
    ("a", 1),
    ("✈️", 2),
  ])
}

///|
test "a flag crossing a soft wrap leaves the preceding row at its real width" {
  @debug.assert_eq(
    @moonreflow.wrap("ab🇨🇳", width=3).map(r => (r.text, r.columns)),
    [("ab", 2), ("🇨🇳", 2)],
  )
}
