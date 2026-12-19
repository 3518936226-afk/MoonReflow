///|
test "visible output preserves width and boxes across synthetic cell boundaries" {
  for
    s in [
      "\u{1b}🏻", "\t🏻", "\u{1b}ﾞ", "\u{600}\t\u{930}", "\u{1b}\u{301}", "\t\u{093e}",
    ] {
    let v = @moonreflow.Viewport(width=8, height=1, tab_stop=4)
    v.append(s)
    let r = v.rows()[0]
    @debug.assert_eq(@cells.columns(r.text), r.columns)
    let cuts = @cells.boundaries(r.text)
    for i in 0..<s.length() {
      let b = v.locate(line=0, offset=i).unwrap()
      assert_true(cuts.contains(b.text_start))
      assert_true(cuts.contains(b.text_end))
      @debug.assert_eq(
        @cells.columns(r.text[b.text_start:b.text_end].to_owned()),
        b.columns,
      )
      for x in b.column..<(b.column + b.columns) {
        @debug.assert_eq(v.hit(row=0, column=x).unwrap().offset, b.start)
      }
    }
    @debug.assert_eq(v.source(0), Some(s))
  }
}

///|
test "deleting through EOL cannot pin newly appended text" {
  let v = @moonreflow.Viewport(width=2, height=1)
  v.append("abcd")
  assert_true(v.pin(line=0, offset=4))
  assert_true(v.edit(line=0, start=2, end=4, insert=""))
  v.append("ef")
  @debug.assert_eq(v.rows()[0].text, "ab")
  @debug.assert_eq(v.anchor().unwrap().offset, 1)
}

///|
test "indexed long negative scroll visits endpoints only" {
  let v = @moonreflow.Viewport(width=8, height=3)
  v.append("a\n".repeat(500_000))
  assert_true(v.measure(budget=500_000))
  let before = v.work().1
  v.scroll(-200_000)
  @debug.assert_eq(v.anchor().unwrap().line, 299_998)
  let builds = v.work().1 - before
  @debug.assert_eq(builds.min(4L), builds)
}

///|
test "a remapped pin lands at the start of its new regional pair" {
  let v = @moonreflow.Viewport(width=2, height=1)
  v.append("a🇺🇸")
  assert_true(v.pin(line=0, offset=1))
  assert_true(v.edit(line=0, start=1, end=1, insert="🇦"))
  @debug.assert_eq(v.anchor().unwrap().offset, 1)
  @debug.assert_eq(v.rows()[0].text, "🇦🇺")
}

///|
test "width profile gives isolated spacing marks a hit and treats Jamo V/T uniformly" {
  for
    c in [
      "\u{1160}", "\u{11a8}", "\u{d7b0}", "\u{d7c6}", "\u{d7cb}", "\u{d7fb}",
    ] {
    @debug.assert_eq(@cells.columns(c), 0)
  }
  let v = @moonreflow.Viewport(width=4, height=1)
  v.append("\u{093e}")
  @debug.assert_eq(v.hit(row=0, column=0).unwrap().offset, 0)
}

///|
test "indexed pointer queries have bounded work in a tall window" {
  let v = @moonreflow.Viewport(width=8, height=5000, cache_lines=2)
  v.append("xy你\n".repeat(12_000))
  assert_true(v.measure(budget=12_000))
  let before = v.work().1
  @debug.assert_eq(v.hit(row=4321, column=3).unwrap().line, 11322)
  @debug.assert_eq(v.locate(line=7210, offset=1).unwrap().row, 209)
  assert_true(v.locate(line=6999, offset=0) is None)
  assert_true(v.work().1 - before <= 7L)
}
