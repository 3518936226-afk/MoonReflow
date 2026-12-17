///|
test "display rows preserve grapheme boundaries and source coordinates" {
  let rows = @moonreflow.wrap("a中e\u{301}👩🏽‍💻", width=3)
  @debug.assert_eq(rows.map(r => r.text), ["a中", "e\u{301}👩🏽‍💻"])
  @debug.assert_eq(rows.map(r => (r.line, r.start, r.end, r.columns)), [
    (0, 0, 2, 3),
    (0, 2, 11, 3),
  ])
}
