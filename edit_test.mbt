///|
test "an insertion before a pinned word tracks that word and invalidates one line" {
  let v = @moonreflow.Viewport(width=6, height=3)
  v.append("a\n123▶前文\nb")
  assert_true(v.pin(line=1, offset=3, at=1))
  ignore(v.rows())
  let (_, initial) = v.work()
  assert_true(v.edit(line=1, start=0, end=0, insert="abcdef"))
  @debug.assert_eq(v.anchor().map(a => a.offset), Some(9))
  @debug.assert_eq(v.rows().map(r => r.text), ["abcdef", "123▶前", "文"])
  @debug.assert_eq(v.work().1 - initial, 1L)
  assert_true(v.edit(line=1, start=8, end=11, insert="Z"))
  @debug.assert_eq(v.anchor().map(a => a.offset), Some(8))
  @debug.assert_eq(v.source(1), Some("abcdef12Z文"))
}

///|
test "an invalid edit is atomic, including one inside an emoji" {
  let v = @moonreflow.Viewport(width=12, height=2)
  v.append("a👩🏽‍💻b")
  let before = v.rows()
  assert_false(v.edit(line=0, start=2, end=3, insert="c"))
  assert_false(v.edit(line=0, start=3, end=8, insert="c"))
  assert_false(v.edit(line=0, start=0, end=1, insert="\r"))
  assert_false(v.edit(line=8, start=0, end=1, insert="z"))
  @debug.assert_eq(before, v.rows())
  assert_true(v.edit(line=0, start=1, end=8, insert="✨"))
  v.append("xyz")
  @debug.assert_eq(v.source(0), Some("a✨bxyz"))
}
