///|
test "columns are a terminal policy for a complete cluster" {
  @debug.assert_eq(@cells.columns("x中👩🏽‍💻e\u{301}🇨🇳"), 8)
  @debug.assert_eq(@cells.columns("·", ambiguous_wide=true), 2)
  @debug.assert_eq(@cells.columns("✈️✈"), 3)
  @debug.assert_eq(@cells.columns("\u{200b}"), 0)
}
