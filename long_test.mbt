///|
test "a million printable ASCII units can change width without a character rescan" {
  let s = "abcdefgh".repeat(125000)
  let v = @moonreflow.Viewport(width=83, height=3)
  v.append(s)
  ignore(v.rows())
  for w in [79, 131, 1, 130, 1024, 2] {
    v.resize(width=w, height=3)
    let visible = v.rows()
    @debug.assert_eq(visible[2].end, 1000000)
    @debug.assert_eq(visible[0].columns, w)
  }
  @debug.assert_eq(v.work(), (1000000L, 1L))
}

///|
test "a digit at an ASCII wrap boundary can become a keycap in a later fragment" {
  for n in [1, 2, 3, 4, 5, 6, 7, 8, 23, 64, 65, 511, 512, 1024] {
    let s = "Z".repeat(n) + "4"
    let v = @moonreflow.Viewport(width=6, height=2048)
    v.append(s)
    ignore(v.rows())
    for w in [1, 3, 7] {
      v.resize(width=w, height=2048)
      @debug.assert_eq(v.rows(), @moonreflow.wrap(s, width=w))
    }
    v.append("\u{fe0f}\u{20e3}!")
    @debug.assert_eq(
      v.rows(),
      @moonreflow.wrap(s + "\u{fe0f}\u{20e3}!", width=7),
    )
  }
}

///|
test "a second mixed-width resize uses the tape created on the first" {
  let s = "Hello 中🚀👩🏽‍💻0e\u{301}x\u{200b}".repeat(140) + "✈"
  let v = @moonreflow.Viewport(width=82, height=4000)
  v.append(s)
  ignore(v.rows())
  for w in [2, 3, 4, 7, 9, 50, 65, 73, 23, 6] {
    v.resize(width=w, height=4000)
    @debug.assert_eq(v.rows(), @moonreflow.wrap(s, width=w))
  }
  @debug.assert_eq(v.work(), (s.length().to_int64() * 2L, 2L))
  v.append("\u{fe0f}")
  @debug.assert_eq(v.rows(), @moonreflow.wrap(s + "\u{fe0f}", width=6))
}

///|
test "a cold mixed line uses no projection and the table is shared by only one hard line" {
  let a = "中a".repeat(700)
  let b = "📍b".repeat(650)
  let v = @moonreflow.Viewport(width=80, height=100)
  v.append(a + "\n" + b)
  ignore(v.rows())
  @debug.assert_eq(v.projected_cells(), 0)
  v.resize(width=40, height=200)
  ignore(v.rows())
  @debug.assert_eq(v.projected_cells(), 1950)
  v.append("\t")
  ignore(v.rows())
  @debug.assert_eq(v.projected_cells(), 0)
}

///|
test "multiple index pages preserve the open cluster across reflow and fallback" {
  let v = @moonreflow.Viewport(width=24, height=30000)
  let mut s = "a中\u{200b}🪐".repeat(1750) + "✈"
  v.append(s)
  ignore(v.rows())
  for
    pair in [
      (7, ""),
      (9, "\u{fe0f}"),
      (17, "\u{200b}"),
      (3, "🇨"),
      (5, "🇳"),
      (2, "👩"),
      (4, "🏽‍💻"),
      (1, ""),
      (67, "A\tZ"),
      (11, "☺"),
    ] {
    let (w, suffix) = pair
    v.resize(width=w, height=30000)
    @debug.assert_eq(v.rows(), @moonreflow.wrap(s, width=w))
    s += suffix
    v.append(suffix)
    @debug.assert_eq(v.rows(), @moonreflow.wrap(s, width=w))
  }
}
