///|
test "style projects through wrap, tab expansion, replacement and in-cluster changes" {
  let v = @moonreflow.Viewport(width=5, height=6, tab_stop=4)
  assert_true(v.try_append("ab\t", style=11))
  assert_true(v.try_append("🏻z", style=12))
  v.append("e")
  assert_true(v.try_append("\u{301}x", style=17))
  let rows = v.styled_rows()
  @debug.assert_eq(rows.map(r => r.row), v.rows())
  @debug.assert_eq(rows[0].row.text, "ab  ")
  @debug.assert_eq(
    rows[1].spans.map(s => (s.style, s.start, s.end, s.columns)),
    [(12, 3, 6, 3), (0, 6, 8, 1), (17, 8, 9, 1)],
  )
  v.resize(width=16, height=2)
  let r = v.styled_rows()[0]
  @debug.assert_eq(r.row.text, "ab  \u{200b}🏻ze\u{301}x")
  @debug.assert_eq(
    r.spans.map(s => (s.text_start, s.text_end, s.column, s.columns)),
    [(0, 4, 0, 4), (4, 8, 4, 3), (8, 10, 7, 1), (10, 11, 8, 1)],
  )
  assert_false(v.restyle(line=0, start=7, end=8, style=9))
  assert_false(v.try_append("abc", max_line_units=9, style=12))
  @debug.assert_eq(v.styled_rows()[0], r)
}

///|
test "style changes invalidate a frame without relayout, edits translate suffix runs" {
  let v = @moonreflow.Viewport(width=3, height=4)
  assert_true(v.try_append("abcdef", style=3))
  let a = v.styled_rows()
  let before = v.work()
  assert_true(v.restyle(line=0, start=1, end=3, style=7))
  let b = v.styled_rows()
  @debug.assert_eq(v.work(), before)
  @debug.assert_eq(@moonreflow.diff_styled(a, b).updates.map(p => p.0), [0])
  @debug.assert_eq(a[0].spans.length(), 1)
  assert_true(v.edit(line=0, start=2, end=5, insert="你", style=6))
  v.resize(width=12, height=4)
  let row = v.styled_rows()[0]
  @debug.assert_eq(row.row.text, "ab你f")
  @debug.assert_eq(row.spans.map(s => (s.style, s.start, s.end)), [
    (3, 0, 1),
    (7, 1, 2),
    (6, 2, 3),
    (3, 3, 4),
  ])
  assert_true(v.restyle(line=0, start=0, end=4, style=0))
  @debug.assert_eq(v.styled_rows()[0].spans.map(s => s.style), [0])
}

///|
test "colors survive split CRLF and ring reuse without leaking" {
  let v = @moonreflow.Viewport(width=5, height=8, keep_lines=3)
  assert_true(v.try_append("a\r", style=1))
  assert_true(v.try_append("\nb\nc", style=2))
  let prior = v.styled_rows()
  v.append("\nd")
  let next = v.styled_rows()
  let p = @moonreflow.diff_styled(prior, next)
  @debug.assert_eq(p.shift, 1)
  @debug.assert_eq(p.updates.map(u => u.0), [2])
  @debug.assert_eq(next.map(r => r.spans[0].style), [2, 2, 0])
  assert_false(v.restyle(line=0, start=0, end=1, style=3))
  assert_true(v.try_append("\n\n", style=5))
  @debug.assert_eq(v.styled_rows().map(r => r.spans.length()), [1, 0, 0])
}
