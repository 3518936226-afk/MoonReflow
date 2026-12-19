///|
/// Check the exported API in a downstream module. No text is emitted by
/// the rejected packet. Bytes, color and the existing tail must all survive.
test "lowering the line limit also rejects a pure SGR packet atomically" {
  let v = @flow.Viewport(width=6, height=2)
  let r = @ansi.Reader()
  assert_true(r.push_to(v, b"ab") == Ok(()))
  assert_true(
    r.push_to(v, b"\x1b[31m", max_line_units=1) == Err(@stream.Rejected(2L)),
  )
  assert_true(r.position() == 2L && v.source(0) == Some("ab"))
  assert_true(r.push_to(v, b"c", max_line_units=3) == Ok(()))
  let neutral = @ansi.default_style().id()
  assert_true(v.styled_rows()[0].spans[0].style == neutral)
  assert_true(v.styled_rows()[0].spans.length() == 1)
  assert_true(r.push_to(v, b"\x1b[31m", max_line_units=3) == Ok(()))
  assert_true(r.push_to(v, b"d", max_line_units=4) == Ok(()))
  assert_true(r.position() == 9L && v.source(0) == Some("abcd"))
  let spans = v.styled_rows()[0].spans
  assert_true(spans.length() == 2 && spans[1].start == 3)
  assert_true(@ansi.style_of(spans[1].style) == @ansi.palette(fg=1))
}
