///|
test "forked decoders keep both limits of the first continuation byte" {
  // The first byte was committed in a previous packet. A speculative
  // branch must neither loosen its range nor consume the original.
  for
    (prefix, bad, low, high, a, b) in [
      (b"\xe0", b"\x9f", b"\xa0\x80", b"\xbf\xbf", "\u{800}", "\u{fff}"),
      (b"\xed", b"\xa0", b"\x80\x80", b"\x9f\xbf", "\u{d000}", "\u{d7ff}"),
      (
        b"\xf0", b"\x8f", b"\x90\x80\x80", b"\xbf\xbf\xbf", "\u{10000}", "\u{3ffff}",
      ),
      (
        b"\xf4", b"\x90", b"\x80\x80\x80", b"\x8f\xbf\xbf", "\u{100000}", "\u{10ffff}",
      ),
    ] {
    let source = @stream.Decoder()
    @debug.assert_eq(source.push(b"abcd"), Ok("abcd"))
    @debug.assert_eq(source.push(prefix), Ok(""))
    let branch = source.copy()
    @debug.assert_eq(branch.push(bad), Err(@stream.Invalid(5L)))
    @debug.assert_eq(branch.position(), 5L)
    @debug.assert_eq(branch.finish(), source.finish())
    @debug.assert_eq(branch.push(low), Ok(a))
    @debug.assert_eq(branch.finish(), Ok(()))
    @debug.assert_eq(source.position(), 5L)
    @debug.assert_eq(source.push(high), Ok(b))
    @debug.assert_eq(source.finish(), Ok(()))
  }
}
