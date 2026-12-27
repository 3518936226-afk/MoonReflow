///|
fn make_anchor(
  line : Int32,
  offset : Int32,
  at~ : Int32 = 0,
) -> @moonreflow.Anchor {
  @moonreflow.Anchor(line~, offset~, at~)
}

///|
test "real hit selection omits soft wraps, includes wide/ZWJ/combining/surrogate clusters and supports reverse drag" {
  let v = @moonreflow.Viewport(width=6, height=6)
  v.append("a中文b👩🏽‍💻e\u{301}🚀z\n尾行")
  @debug.assert_eq(v.rows().map(r => r.text), [
    "a中文b", "👩🏽‍💻e\u{301}🚀z", "尾行",
  ])
  let h_zh = v.hit(row=0, column=2).unwrap()
  let h_zwj = v.hit(row=1, column=1).unwrap()
  let h_comb = v.hit(row=1, column=2).unwrap()
  let h_surr = v.hit(row=1, column=4).unwrap()
  let h_tail = v.hit(row=2, column=1).unwrap()
  @debug.assert_eq(v.selected_text(h_zh, h_zwj), Some("中文b👩🏽‍💻"))
  @debug.assert_eq(v.selected_text(h_zwj, h_zh), Some("中文b👩🏽‍💻"))
  @debug.assert_eq(v.selected_text(h_zwj, h_zwj), Some("👩🏽‍💻"))
  @debug.assert_eq(v.selected_text(h_comb, h_surr), Some("e\u{301}🚀"))
  @debug.assert_eq(v.selected_text(h_surr, h_comb), Some("e\u{301}🚀"))
  @debug.assert_eq(
    v.selected_text(h_zh, h_tail),
    Some("中文b👩🏽‍💻e\u{301}🚀z\n尾"),
  )
  @debug.assert_eq(
    v.selected_text(h_tail, h_zh),
    Some("中文b👩🏽‍💻e\u{301}🚀z\n尾"),
  )
}

///|
test "any UTF-16 unit inside an extended grapheme selects the whole cluster and ignores at" {
  let v = @moonreflow.Viewport(width=20, height=4)
  v.append("x👩🏽‍💻e\u{301}🚀🇨🇳y")
  for off in 1..<=7 {
    @debug.assert_eq(
      v.selected_text(make_anchor(0, off, at=9), make_anchor(0, off, at=0)),
      Some("👩🏽‍💻"),
    )
  }
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 6, at=5), make_anchor(0, 2, at=1)),
    Some("👩🏽‍💻"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 9), make_anchor(0, 9)),
    Some("e\u{301}"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 9), make_anchor(0, 8)),
    Some("e\u{301}"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 11), make_anchor(0, 11)),
    Some("🚀"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 11), make_anchor(0, 10)),
    Some("🚀"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 15), make_anchor(0, 13)),
    Some("🇨🇳"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 5, at=40), make_anchor(0, 14, at=2)),
    Some("👩🏽‍💻e\u{301}🚀🇨🇳"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 14, at=2), make_anchor(0, 5, at=40)),
    Some("👩🏽‍💻e\u{301}🚀🇨🇳"),
  )
  assert_true(v.pin(line=0, offset=9, at=3))
  let a_comb = v.anchor().unwrap()
  assert_true(v.pin(line=0, offset=11, at=0))
  let a_surr = v.anchor().unwrap()
  @debug.assert_eq(v.selected_text(a_surr, a_comb), Some("e\u{301}🚀"))
  @debug.assert_eq(v.work(), (0L, 0L))
}

///|
test "empty lines and end-of-line insertion points behave consistently" {
  let empty = @moonreflow.Viewport(width=4, height=2)
  assert_true(empty.pin(line=0, offset=0))
  let e0 = empty.anchor().unwrap()
  @debug.assert_eq(empty.selected_text(e0, e0), Some(""))
  let v = @moonreflow.Viewport(width=8, height=6)
  v.append("\nabc\n\n\ndef")
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 0), make_anchor(0, 0)),
    Some(""),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(2, 0, at=3), make_anchor(2, 0, at=0)),
    Some(""),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 3), make_anchor(1, 3)),
    Some(""),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 1), make_anchor(1, 3)),
    Some("bc"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 3), make_anchor(1, 0)),
    Some("abc"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(2, 0), make_anchor(3, 0)),
    Some("\n"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(3, 0), make_anchor(2, 0)),
    Some("\n"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 1), make_anchor(2, 0)),
    Some("bc\n"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 0), make_anchor(1, 0)),
    Some("\na"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(0, 0), make_anchor(1, 3)),
    Some("\nabc"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 3), make_anchor(4, 0)),
    Some("\n\n\nd"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 3), make_anchor(4, 3)),
    Some("\n\n\ndef"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(4, 3), make_anchor(1, 3)),
    Some("\n\n\ndef"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(1, 0), make_anchor(4, 2)),
    Some("abc\n\n\ndef"),
  )
}

///|
test "CRLF, tabs, trailing spaces, invisibles and display substitutions preserve original source" {
  let v = @moonreflow.Viewport(width=8, height=8)
  v.append("one\r")
  v.append("\ntwo\rthree\n\r\nfour")
  let a = v.hit(row=0, column=0).unwrap()
  let b = v.hit(row=4, column=3).unwrap()
  @debug.assert_eq(v.selected_text(a, b), Some("one\ntwo\nthree\n\nfour"))
  let v2 = @moonreflow.Viewport(width=16, height=4, tab_stop=4)
  let raw = "ab\t🏻\u{0007}\u{0301}\u{200b}\u{202e}z  "
  v2.append(raw)
  let r = v2.rows()[0]
  assert_true(r.substituted)
  @debug.assert_eq(r.text, "ab  \u{200b}🏻?\u{200b}\u{0301}\u{200b}?z  ")
  let h_start = v2.hit(row=0, column=0).unwrap()
  let h_tab = v2.hit(row=0, column=3).unwrap()
  let h_end = v2.hit(row=0, column=10).unwrap()
  @debug.assert_eq(v2.selected_text(h_start, h_end), Some(raw))
  @debug.assert_eq(
    v2.selected_text(h_tab, h_end),
    Some("\t🏻\u{0007}\u{0301}\u{200b}\u{202e}z  "),
  )
  let v3 = @moonreflow.Viewport(width=1, height=4)
  v3.append("你a")
  @debug.assert_eq(v3.rows().map(row => (row.text, row.substituted)), [
    ("?", true),
    ("a", false),
  ])
  let h0 = v3.hit(row=0, column=0).unwrap()
  let h1 = v3.hit(row=1, column=0).unwrap()
  @debug.assert_eq(v3.selected_text(h0, h1), Some("你a"))
}

///|
test "selection remains valid after width resize and append" {
  let v = @moonreflow.Viewport(width=10, height=5)
  v.append("alpha beta\n中文测试12\nend")
  let a = v.hit(row=0, column=6).unwrap()
  let b = v.hit(row=1, column=5).unwrap()
  @debug.assert_eq(v.selected_text(a, b), Some("beta\n中文测"))
  v.resize(width=4, height=6)
  v.append("ing!\nnext")
  @debug.assert_eq(v.rows().map(r => r.text), [
    "中文", "测试", "12", "endi", "ng!", "next",
  ])
  @debug.assert_eq(v.selected_text(a, b), Some("beta\n中文测"))
  let c = v.hit(row=1, column=2).unwrap()
  let d = v.hit(row=4, column=2).unwrap()
  @debug.assert_eq(v.selected_text(c, d), Some("试12\nending!"))
  @debug.assert_eq(v.selected_text(d, c), Some("试12\nending!"))
}

///|
test "evicted, out-of-bounds, edited and duplicate records never clamp or jump" {
  let v = @moonreflow.Viewport(width=8, height=5, keep_lines=3)
  v.append("same\nsame\nsame")
  let h0 = v.hit(row=0, column=1).unwrap()
  let h1 = v.hit(row=1, column=0).unwrap()
  let h2 = v.hit(row=2, column=2).unwrap()
  @debug.assert_eq(v.selected_text(h0, h1), Some("ame\ns"))
  @debug.assert_eq(v.selected_text(h1, h2), Some("same\nsam"))
  assert_true(v.pin(line=0, offset=0))
  v.append("\nsame")
  assert_true(v.was_evicted())
  let rev = v.revision()
  let anc = v.anchor()
  let work = v.work()
  @debug.assert_eq(v.selected_text(h0, h1), None)
  @debug.assert_eq(v.selected_text(h1, h0), None)
  @debug.assert_eq(v.selected_text(h0, h0), None)
  @debug.assert_eq(v.selected_text(h1, make_anchor(4, 0)), None)
  @debug.assert_eq(v.selected_text(make_anchor(4, 0), h1), None)
  @debug.assert_eq(v.selected_text(h1, make_anchor(1, 5)), None)
  @debug.assert_eq(v.selected_text(make_anchor(1, 5), h2), None)
  @debug.assert_eq(v.selected_text(h1, h2), Some("same\nsam"))
  assert_true(v.was_evicted())
  @debug.assert_eq(v.revision(), rev)
  @debug.assert_eq(v.anchor(), anc)
  @debug.assert_eq(v.work(), work)
  let v2 = @moonreflow.Viewport(width=12, height=3)
  v2.append("ab ab ab")
  let p1 = v2.hit(row=0, column=3).unwrap()
  let p2 = v2.hit(row=0, column=7).unwrap()
  @debug.assert_eq(v2.selected_text(p1, p2), Some("ab ab"))
  assert_true(v2.edit(line=0, start=3, end=8, insert="XY"))
  @debug.assert_eq(v2.selected_text(p1, p2), None)
  @debug.assert_eq(v2.selected_text(p1, make_anchor(0, 4)), Some("XY"))
  @debug.assert_eq(v2.selected_text(p1, make_anchor(0, 5)), Some("XY"))
}

///|
test "ANSI style runs and restyling return decoded source without restoring parsed escapes" {
  let v = @moonreflow.Viewport(width=8, height=5)
  let runs : Array[@moonreflow.Run] = [
    { text: "CI ", style: 0, },
    { text: "错", style: 2, },
    { text: "e", style: 3, },
    { text: "\u{301}👩🏽", style: 4, },
    { text: "\u{200d}💻\r", style: 5, },
    { text: "\nA\u{1b}[2J", style: 6, },
  ]
  assert_true(v.try_append_runs(runs))
  let styled = v.styled_rows()
  @debug.assert_eq(styled.map(r => r.row.text), [
    "CI 错e\u{301}👩🏽‍💻", "A?[2J",
  ])
  @debug.assert_eq(styled[0].spans.map(s => s.style), [0, 2, 3, 4])
  @debug.assert_eq(styled[1].spans.map(s => s.style), [6])
  let a = v.hit(row=0, column=3).unwrap()
  let b = v.hit(row=0, column=7).unwrap()
  let c = v.hit(row=1, column=4).unwrap()
  @debug.assert_eq(v.selected_text(a, b), Some("错e\u{301}👩🏽‍💻"))
  @debug.assert_eq(
    v.selected_text(a, c),
    Some("错e\u{301}👩🏽‍💻\nA\u{1b}[2J"),
  )
  assert_true(v.restyle(line=0, start=0, end=6, style=9))
  @debug.assert_eq(
    v.selected_text(a, c),
    Some("错e\u{301}👩🏽‍💻\nA\u{1b}[2J"),
  )
}

///|
test "selected_text is read-only and avoids layout or scanning unrelated history" {
  let v = @moonreflow.Viewport(width=4, height=3)
  for i in 0..<200 {
    v.append("line-" + i.to_string() + "\n")
  }
  v.append("a".repeat(510) + "查")
  v.append("找📍")
  let rev0 = v.revision()
  @debug.assert_eq(
    v.selected_text(make_anchor(100, 5), make_anchor(102, 6)),
    Some("100\nline-101\nline-10"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(200, 510), make_anchor(200, 513)),
    Some("查找📍"),
  )
  @debug.assert_eq(v.work(), (0L, 0L))
  @debug.assert_eq(v.revision(), rev0)
  assert_true(v.is_following())
  @debug.assert_eq(v.anchor(), None)
  assert_false(v.was_evicted())
  @debug.assert_eq(v.measured_lines(), 0)
  @debug.assert_eq(v.total_rows(), None)
  assert_true(v.pin(line=50, offset=2, at=1))
  let pinned = v.anchor()
  let rev1 = v.revision()
  let work1 = v.work()
  @debug.assert_eq(
    v.selected_text(make_anchor(199, 5), make_anchor(200, 1)),
    Some("199\naa"),
  )
  @debug.assert_eq(
    v.selected_text(make_anchor(201, 0), make_anchor(200, 0)),
    None,
  )
  @debug.assert_eq(v.anchor(), pinned)
  @debug.assert_eq(v.revision(), rev1)
  assert_false(v.is_following())
  assert_false(v.was_evicted())
  @debug.assert_eq(v.work(), work1)
}

///|
test "raw source coordinates are validated without moving the reader" {
  let v = @moonreflow.Viewport(width=6, height=1)
  v.append("e")
  let a = make_anchor(0, 0)
  @debug.assert_eq(v.selected_text(a, a), Some("e"))
  v.append("\u{301}")
  @debug.assert_eq(v.selected_text(a, a), Some("e\u{301}"))
  for
    bad in [make_anchor(-1, 0), make_anchor(0, -1), make_anchor(0, 2147483647)] {
    @debug.assert_eq(v.selected_text(bad, a), None)
    @debug.assert_eq(v.selected_text(a, bad), None)
  }
  assert_true(v.is_following())
}
