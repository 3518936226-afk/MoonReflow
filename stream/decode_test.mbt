///|
test "every partition of a multibyte prefix and CRLF pair reaches the same frame" {
  let raw = b"\xe4\xb8\xad\xf0\x9f\x93\x8e\x0d\x0aZ"
  for mask in 0..<512 {
    let v = @flow.Viewport(width=3, height=5)
    let d = @stream.Decoder()
    let mut from = 0
    for end in 1..<=10 {
      if end == 10 || (mask & (1 << (end - 1))) != 0 {
        @debug.assert_eq(d.append_to(v, raw[from:end]), Ok(()))
        from = end
      }
    }
    @debug.assert_eq(d.finish(), Ok(()))
    @debug.assert_eq(d.position(), 10L)
    @debug.assert_eq(v.rows(), @flow.wrap("中📎\r\nZ", width=3))
  }
}

///|
test "malformed input reports the first impossible byte and discards the whole chunk" {
  let d = @stream.Decoder()
  @debug.assert_eq(d.push(b"x\xf0"), Ok("x"))
  @debug.assert_eq(d.finish(), Err(@stream.Incomplete(1L, 3)))
  @debug.assert_eq(d.push(b"\x8f\x80\x80"), Err(@stream.Invalid(2L)))
  @debug.assert_eq(d.push(b"\x9f\x93\x8eok\xff"), Err(@stream.Invalid(7L)))
  @debug.assert_eq(d.position(), 2L)
  @debug.assert_eq(d.push(b""), Ok(""))
  @debug.assert_eq(d.push(b"\x9f\x93\x8eok"), Ok("📎ok"))
  @debug.assert_eq(d.finish(), Ok(()))
}

///|
test "reject surrogate, overlong, out of range and unexpected continuations" {
  for
    invalid in [
      b"\xed\xa0\x80", b"\xed\xbf\xbf", b"\xe0\x9f\x80", b"\xf4\x90\x80\x80", b"\xdf\x7f",
      b"\xc2\xc0",
    ] {
    let d = @stream.Decoder()
    @debug.assert_eq(d.push(invalid), Err(@stream.Invalid(1L)))
    @debug.assert_eq(d.position(), 0L)
  }
  for invalid in [b"\x80", b"\xc0\x80", b"\xc1\x81", b"\xf5", b"\xff"] {
    @debug.assert_eq(@stream.Decoder().push(invalid), Err(@stream.Invalid(0L)))
  }
  let d = @stream.Decoder()
  @debug.assert_eq(
    d.push(
      b"\xef\xbb\xbf\x00\xc2\x80\xe0\xa0\x80\xed\x9f\xbf\xf0\x90\x80\x80\xf4\x8f\xbf\xbf",
    ),
    Ok("\u{feff}\u{0}\u{80}\u{800}\u{d7ff}\u{10000}\u{10ffff}"),
  )
}

///|
test "a denied line can be retried without splitting the preceding scalar or moving the user" {
  let v = @flow.Viewport(width=3, height=8, keep_lines=2)
  let d = @stream.Decoder()
  @debug.assert_eq(d.append_to(v, b"abc\r\nm\xe4"), Ok(()))
  ignore(v.pin(line=0))
  let before = v.rows()
  @debug.assert_eq(
    d.append_to(v, b"\xb8\xad\nzzzz", max_line_units=3),
    Err(@stream.Rejected(7L)),
  )
  @debug.assert_eq(d.finish(), Err(@stream.Incomplete(6L, 2)))
  @debug.assert_eq(v.rows(), before)
  @debug.assert_eq(v.was_evicted(), false)
  @debug.assert_eq(d.append_to(v, b"\xb8\xad\nzzzz", max_line_units=4), Ok(()))
  @debug.assert_eq(v.source(1), Some("m中"))
  @debug.assert_eq(v.was_evicted(), true)
  @debug.assert_eq(d.position(), 14L)
  @debug.assert_eq(d.finish(), Ok(()))
}
