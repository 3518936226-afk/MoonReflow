///|
test "bounded retention never assigns an evicted reader to another message silently" {
  let v = @moonreflow.Viewport(width=5, height=2, keep_lines=3, cache_lines=1)
  v.append("123\n456\n789")
  assert_true(v.pin(line=0, offset=1))
  v.append("\nABC")
  assert_true(v.was_evicted())
  assert_false(v.is_following())
  @debug.assert_eq(v.first_line(), 1)
  @debug.assert_eq(v.rows().map(r => r.text), ["456", "789"])
  assert_false(v.pin(line=0))
  assert_false(v.pin(line=2, offset=4))
  assert_false(v.pin(line=2, offset=-1))
  assert_false(v.pin(line=1, at=-1))
  v.append("\nD\nE\nF\nG")
  @debug.assert_eq(v.rows().map(r => r.text), ["E", "F"])
  @debug.assert_eq(v.source(4), None)
  v.follow()
  assert_false(v.was_evicted())
  @debug.assert_eq(v.rows().map(r => r.text), ["F", "G"])
}

///|
test "resize only touches visible hard lines and repeated frames do no new layout" {
  let v = @moonreflow.Viewport(width=90, height=2)
  v.append("never measure\n".repeat(10000) + "ab\ncd")
  @debug.assert_eq(v.work(), (0L, 0L))
  ignore(v.rows())
  ignore(v.rows())
  @debug.assert_eq(v.work(), (4L, 2L))
  v.append("中")
  ignore(v.rows())
  @debug.assert_eq(v.work(), (5L, 2L))
  v.resize(width=10, height=2)
  ignore(v.rows())
  @debug.assert_eq(v.work(), (10L, 4L))
  v.resize(width=10, height=1)
  ignore(v.rows())
  @debug.assert_eq(v.work(), (10L, 4L))
}

///|
test "source survives visible control replacement and tabs do not split" {
  let v = @moonreflow.Viewport(width=4, height=6)
  v.append("ab\t中\u{1b}\u{9b}\n\u{202E}c")
  @debug.assert_eq(v.rows().map(r => r.text), ["ab  ", "中??", "?c"])
  @debug.assert_eq(v.source(0), Some("ab\t中\u{1b}\u{9b}"))
  v.resize(width=1, height=20)
  @debug.assert_eq(v.rows().map(r => r.text), [
    "a", "b", " ", "?", "?", "?", "?", "c",
  ])
}

///|
test "a grapheme crossing storage fragments is one source interval" {
  let v = @moonreflow.Viewport(width=4, height=2)
  v.append("x".repeat(510) + "👩")
  ignore(v.rows())
  for part in ["🏽", "\u{200d}", "💻", "y"] {
    v.append(part)
    ignore(v.rows())
  }
  @debug.assert_eq(v.rows().map(r => r.text), ["xx👩🏽‍💻", "y"])
  @debug.assert_eq(v.work(), (518L, 1L))
}

///|
test "an empty chunk between CR and LF preserves a single line break" {
  let v = @moonreflow.Viewport(width=2, height=10)
  for chunk in ["\r", "", "\n", "\r", "\r\n", "👏\n"] {
    v.append(chunk)
  }
  @debug.assert_eq(v.rows(), @moonreflow.wrap("\r\n\r\r\n👏\n", width=2))
}
