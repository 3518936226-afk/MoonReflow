///|
test "streaming a partial final glyph cannot duplicate a row" {
  let v = @moonreflow.Viewport(width=3, height=3)
  v.append("ab✈")
  @debug.assert_eq(v.rows().map(r => r.text), ["ab✈"])
  v.append("️\r")
  v.append("\n你")
  @debug.assert_eq(v.rows().map(r => r.text), ["ab", "✈️", "你"])
  @debug.assert_eq(v.source(0), Some("ab✈️"))
  @debug.assert_eq(v.source(1), Some("你"))
  @debug.assert_eq(v.source(2), None)
}
