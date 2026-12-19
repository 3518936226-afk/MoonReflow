///|
test "a rejected SGR packet cannot spend a partial escape or evict the pin" {
  let r = @ansi.Reader()
  let v = @flow.Viewport(width=8, height=3, keep_lines=2)
  @debug.assert_eq(r.push_to(v, b"x\r\x1b[3"), Ok(()))
  assert_true(v.pin(line=0))
  let old = v.styled_rows()
  @debug.assert_eq(
    r.push_to(v, b"1m\nok\n\x1b[0mxyz", max_line_units=2),
    Err(@stream.Rejected(5L)),
  )
  @debug.assert_eq(r.position(), 5L)
  @debug.assert_eq(v.styled_rows(), old)
  assert_false(v.was_evicted())
  @debug.assert_eq(r.push_to(v, b"2m\nok", max_line_units=2), Ok(()))
  @debug.assert_eq(v.source(1), Some("ok"))
  @debug.assert_eq(v.styled_rows()[1].spans[0].style, 3)
  @debug.assert_eq(r.position(), 10L)
}

///|
test "malformed and incomplete UTF-8 cannot advance the parser or flush pending bytes" {
  let r = @ansi.Reader()
  let v = @flow.Viewport(width=5, height=2)
  @debug.assert_eq(r.push_to(v, b"\x1b[1m\xf0"), Ok(()))
  @debug.assert_eq(r.append_to(v, "x"), Err(@stream.Incomplete(4L, 3)))
  @debug.assert_eq(r.finish_to(v), Err(@stream.Incomplete(4L, 3)))
  @debug.assert_eq(
    r.push_to(v, b"\x90\x80\x80\x1b[m\xff"),
    Err(@stream.Invalid(11L)),
  )
  @debug.assert_eq(
    r.push_to(v, b"\x9f\x93\x8e", max_line_units=1),
    Err(@stream.Rejected(5L)),
  )
  @debug.assert_eq(r.check_utf8(), Err(@stream.Incomplete(4L, 3)))
  @debug.assert_eq(r.push_to(v, b"\x9f\x93\x8e"), Ok(()))
  @debug.assert_eq(r.append_to(v, "\u{1b}[3"), Ok(()))
  @debug.assert_eq(r.finish_to(v, max_line_units=4), Err(@stream.Rejected(8L)))
  @debug.assert_eq(v.source(0), Some("📎"))
  @debug.assert_eq(r.append_to(v, "1mA"), Ok(()))
  @debug.assert_eq(r.finish_to(v), Ok(()))
  @debug.assert_eq(r.finish_to(v), Ok(()))
  @debug.assert_eq(r.append_to(v, "B"), Ok(()))
  @debug.assert_eq(v.source(0), Some("📎AB"))
  @debug.assert_eq(v.styled_rows()[0].spans.map(s => s.style), [512, 514, 0])
  @debug.assert_eq(r.position(), 8L)
}

///|
test "finish preserves unsupported and truncated controls, resetting only on success" {
  let r = @ansi.Reader()
  let v = @flow.Viewport(width=30, height=2)
  @debug.assert_eq(r.append_to(v, "\u{1b}[38;5;255mA\u{1b}[2J\u{1b}["), Ok(()))
  @debug.assert_eq(r.finish_to(v, max_line_units=6), Err(@stream.Rejected(0L)))
  @debug.assert_eq(r.finish_to(v, max_line_units=7), Ok(()))
  @debug.assert_eq(v.source(0), Some("A\u{1b}[2J\u{1b}["))
  @debug.assert_eq(v.rows()[0].text, "A?[2J?[")
  @debug.assert_eq(v.styled_rows()[0].spans.map(s => s.style), [256])
}

///|
test "palette construction checks every legal entry and rejects neighboring IDs" {
  for fg in -1..<=255 {
    for bold in [false, true] {
      let s = @ansi.palette(fg~, bold~).unwrap()
      @debug.assert_eq(@ansi.style_of(s.id()), Some(s))
      @debug.assert_eq(s.fg, fg)
      @debug.assert_eq(s.bold, bold)
    }
  }
  for fg in [-2147483648, -2, 256, 511, 2147483647] {
    @debug.assert_eq(@ansi.palette(fg~), None)
  }
}
