///|
test "literal search crosses soft wraps and fragment boundaries without moving the pin" {
  let v = @moonreflow.Viewport(width=2, height=2, keep_lines=5)
  v.append("🚀abc\nshort\n" + "a".repeat(510) + "查")
  v.append("找📍")
  ignore(v.pin(line=1))
  let anchor = v.anchor()
  @debug.assert_eq(v.find("bc").unwrap().start, 3)
  @debug.assert_eq(v.find("查找📍", line=1, max_lines=1), None)
  let m = v.find("查找📍", line=1, max_lines=2).unwrap()
  @debug.assert_eq((m.line, m.start, m.end), (2, 510, 514))
  @debug.assert_eq(v.work(), (0L, 0L))
  @debug.assert_eq(v.anchor(), anchor)
  @debug.assert_eq(v.find("abc", offset=1).unwrap().start, 2)
  @debug.assert_eq(v.find("🚀", offset=1), None)
}

///|
test "literal search bounds and retention are explicit" {
  let v = @moonreflow.Viewport(width=3, height=2, keep_lines=2)
  v.append("gone\nXxab\nab\u{301}ab")
  @debug.assert_eq(v.find("ab", line=0), None)
  @debug.assert_eq(v.find("ab").unwrap().line, 1)
  @debug.assert_eq(v.find("ab", line=2, offset=1).unwrap().start, 3)
  @debug.assert_eq(v.find("Xx", offset=7), None)
  @debug.assert_eq(v.find("", line=2), None)
  @debug.assert_eq(v.find("X", max_lines=0), None)
  @debug.assert_eq(v.find("b\na"), None)
}
