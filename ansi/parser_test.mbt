///|
fn raw(frags : Array[@ansi.Fragment]) -> Array[(String, Int32, Bool)] {
  frags.map(f => (f.text, f.style.fg, f.style.bold))
}

///|
fn merge_push(
  out : Array[(String, Int32, Bool)],
  frags : Array[@ansi.Fragment],
) -> Unit {
  for f in frags {
    let fg = f.style.fg
    let bold = f.style.bold
    let last = out.length() - 1
    if last >= 0 {
      let (pt, pf, pb) = out[last]
      if pf == fg && pb == bold {
        out[last] = (pt + f.text, pf, pb)
      } else {
        out.push((f.text, fg, bold))
      }
    } else {
      out.push((f.text, fg, bold))
    }
  }
}

///|
fn parse_all(input : String) -> Array[(String, Int32, Bool)] {
  let p = @ansi.Parser()
  let out : Array[(String, Int32, Bool)] = []
  merge_push(out, p.feed(input))
  merge_push(out, p.finish())
  out
}

///|
test "default style, empty input, and clean finish" {
  let s = @ansi.default_style()
  @debug.assert_eq((s.fg, s.bold), (-1, false))
  let p = @ansi.Parser()
  @debug.assert_eq(raw(p.feed("")), [])
  @debug.assert_eq(raw(p.feed("plain text")), [("plain text", -1, false)])
  @debug.assert_eq(raw(p.finish()), [])
  @debug.assert_eq(raw(p.finish()), [])
}

///|
test "foreground colors, bold, 256-color, and style preservation" {
  let p = @ansi.Parser()
  @debug.assert_eq(
    raw(
      p.feed(
        "\u{1b}[30ma\u{1b}[37mb\u{1b}[90mc\u{1b}[97md\u{1b}[1me\u{1b}[39mf\u{1b}[38;5;0mg\u{1b}[38;5;208mh\u{1b}[22mi\u{1b}[38;5;255mj\u{1b}[38;05;012mk",
      ),
    ),
    [
      ("a", 0, false),
      ("b", 7, false),
      ("c", 8, false),
      ("d", 15, false),
      ("e", 15, true),
      ("f", -1, true),
      ("g", 0, true),
      ("h", 208, true),
      ("i", 208, false),
      ("j", 255, false),
      ("k", 12, false),
    ],
  )
  @debug.assert_eq(raw(p.finish()), [])
}

///|
test "empty parameters reset and adjacent same-style fragments merge" {
  let p = @ansi.Parser()
  @debug.assert_eq(
    raw(
      p.feed(
        "\u{1b}[1;31mA\u{1b}[1;31mB\u{1b}[mC\u{1b}[31;mD\u{1b}[;32mE\u{1b}[1;;33mF\u{1b}[;mG\u{1b}[00mH\u{1b}[34m\u{1b}[35mI",
      ),
    ),
    [
      ("AB", 1, true),
      ("CD", -1, false),
      ("E", 2, false),
      ("F", 3, false),
      ("GH", -1, false),
      ("I", 5, false),
    ],
  )
  // No-op SGR keeps merging within the same call.
  @debug.assert_eq(raw(p.feed("J\u{1b}[35mK")), [("JK", 5, false)])
  // Literal unknown sequence with the same style also merges with neighbors.
  @debug.assert_eq(raw(p.feed("L\u{1b}[4mM")), [("L\u{1b}[4mM", 5, false)])
}

///|
test "unknown, malformed, and non-SGR sequences pass through without polluting style" {
  let input = "\u{1b}[31mR" +
    "\u{1b}[1;4m" +
    "\u{1b}[1;32;999m" +
    "\u{1b}[38m" +
    "\u{1b}[38;5m" +
    "\u{1b}[38;5;m" +
    "\u{1b}[38;5;;1m" +
    "\u{1b}[38;5;256m" +
    "\u{1b}[38;2;255;0;0m" +
    "\u{1b}[38:5:2m" +
    "\u{1b}[?25l" +
    "\u{1b}[2J" +
    "\u{1b}[10A" +
    "\u{1b}c" +
    "\u{1b}]0;title\u{7}" +
    "S\u{1b}[32mG"
  let expected_verbatim = "R" +
    "\u{1b}[1;4m" +
    "\u{1b}[1;32;999m" +
    "\u{1b}[38m" +
    "\u{1b}[38;5m" +
    "\u{1b}[38;5;m" +
    "\u{1b}[38;5;;1m" +
    "\u{1b}[38;5;256m" +
    "\u{1b}[38;2;255;0;0m" +
    "\u{1b}[38:5:2m" +
    "\u{1b}[?25l" +
    "\u{1b}[2J" +
    "\u{1b}[10A" +
    "\u{1b}c" +
    "\u{1b}]0;title\u{7}" +
    "S"
  let p = @ansi.Parser()
  @debug.assert_eq(raw(p.feed(input)), [
    (expected_verbatim, 1, false),
    ("G", 2, false),
  ])
}

///|
test "truncated escape sequences flush on finish and reset parser state" {
  let p = @ansi.Parser()
  @debug.assert_eq(raw(p.feed("\u{1b}[1;34mhi\u{1b}")), [("hi", 4, true)])
  @debug.assert_eq(raw(p.finish()), [("\u{1b}", 4, true)])
  @debug.assert_eq(raw(p.finish()), [])
  @debug.assert_eq(raw(p.feed("after")), [("after", -1, false)])

  @debug.assert_eq(raw(p.feed("\u{1b}[33mx\u{1b}[")), [("x", 3, false)])
  @debug.assert_eq(raw(p.finish()), [("\u{1b}[", 3, false)])
  @debug.assert_eq(raw(p.feed("y")), [("y", -1, false)])

  @debug.assert_eq(raw(p.feed("\u{1b}[35mz\u{1b}[38;5;")), [("z", 5, false)])
  @debug.assert_eq(raw(p.finish()), [("\u{1b}[38;5;", 5, false)])
  @debug.assert_eq(raw(p.feed("w")), [("w", -1, false)])
}

///|
test "overlong parameters and numeric overflow stay bounded and verbatim" {
  let many_ones = String::make(100, '1')
  let many_zeros = String::make(100, '0')
  let sb = StringBuilder()
  for _ in 0..<40 {
    sb.write_string("1;")
  }
  let many_params = sb.to_string()
  let overflow_num = "\u{1b}[9999999999999999999999m"
  let long_ones = "\u{1b}[" + many_ones + "m"
  let long_zeros = "\u{1b}[" + many_zeros + "m"
  let long_semi = "\u{1b}[" + many_params + "m"
  let input = "\u{1b}[36mstart" +
    overflow_num +
    long_ones +
    long_zeros +
    long_semi +
    "mid\u{1b}[32mend"
  let expected_first = "start" +
    overflow_num +
    long_ones +
    long_zeros +
    long_semi +
    "mid"
  let expected = [(expected_first, 6, false), ("end", 2, false)]
  @debug.assert_eq(parse_all(input), expected)

  // Verify chunk-by-chunk streaming produces the same merged output.
  let p = @ansi.Parser()
  let streamed : Array[(String, Int32, Bool)] = []
  let mut i = 0
  while i < input.length() {
    let next = (i + 7).min(input.length())
    merge_push(streamed, p.feed(input[i:next].to_owned()))
    i = next
  }
  merge_push(streamed, p.finish())
  @debug.assert_eq(streamed, expected)
}

///|
test "repeated ESC resynchronizes without buffering unbounded escapes" {
  let input = "\u{1b}\u{1b}\u{1b}[31mR\u{1b}[38;5;\u{1b}[1mB\u{1b}中\u{1b}😀"
  @debug.assert_eq(parse_all(input), [
    ("\u{1b}\u{1b}", -1, false),
    ("R\u{1b}[38;5;", 1, false),
    ("B\u{1b}中\u{1b}😀", 1, true),
  ])
}

///|
test "every partition of a mixed escape sequence matches single-shot parsing" {
  let sample = "\u{1b}\u{1b}[31mA\u{1b}[1m\u{1b}["
  let n = sample.length()
  let expected = parse_all(sample)
  let limit = 1 << (n - 1)
  for mask in 0..<limit {
    let p = @ansi.Parser()
    let got : Array[(String, Int32, Bool)] = []
    let mut from = 0
    for end in 1..<=n {
      if end == n || (mask & (1 << (end - 1))) != 0 {
        merge_push(got, p.feed(sample[from:end].to_owned()))
        from = end
      }
    }
    merge_push(got, p.finish())
    @debug.assert_eq(got, expected)
  }
}

///|
test "cross-packet newlines, controls, and Unicode match single-shot parsing" {
  let input = "中文\r\n\u{1b}[1;38;5;45m📎e\u{301}✈️\t\u{1b}[?1049h\n\u{1b}[22;39m尾\r\u{1b}[92mOK\u{1b}[0m!"
  let expected = [
    ("中文\r\n", -1, false),
    ("📎e\u{301}✈️\t\u{1b}[?1049h\n", 45, true),
    ("尾\r", -1, false),
    ("OK", 10, false),
    ("!", -1, false),
  ]
  @debug.assert_eq(parse_all(input), expected)

  // String input consists of complete scalars. Test arbitrary byte splits
  // separately through the streaming UTF-8 decoder below.
  let p1 = @ansi.Parser()
  let one_by_one : Array[(String, Int32, Bool)] = []
  let cuts = [0]
  let mut at = 0
  for ch in input {
    let end = at + ch.utf16_len()
    merge_push(one_by_one, p1.feed(input[at:end].to_owned()))
    at = end
    cuts.push(at)
  }
  merge_push(one_by_one, p1.finish())
  @debug.assert_eq(one_by_one, expected)
  for cut in cuts {
    let p2 = @ansi.Parser()
    let got : Array[(String, Int32, Bool)] = []
    merge_push(got, p2.feed(input[:cut].to_owned()))
    merge_push(got, p2.feed(input[cut:].to_owned()))
    merge_push(got, p2.finish())
    @debug.assert_eq(got, expected)
  }
}

///|
test "byte cuts across a four-byte scalar and an SGR selector keep text and style" {
  let data = b"a\x1b[38;5;207m\xf0\x9f\x93\x8e\x1b[0m!"
  for step in 1..<=data.length() {
    let parser = @ansi.Parser()
    let decoder = @stream.Decoder()
    let got : Array[(String, Int32, Bool)] = []
    let mut pos = 0
    while pos < data.length() {
      let end = (pos + step).min(data.length())
      let s = decoder.push(data[pos:end]).unwrap()
      merge_push(got, parser.feed(s))
      pos = end
    }
    assert_true(decoder.finish() is Ok(_))
    merge_push(got, parser.finish())
    @debug.assert_eq(got, [
      ("a", -1, false),
      ("📎", 207, false),
      ("!", -1, false),
    ])
  }
}

///|
test "palette ids are reversible and reserve zero for the default" {
  @debug.assert_eq(@ansi.default_style().id(), 0)
  for bold in [true, false] {
    for n in 0..<=256 {
      let id = n + (if bold { 512 } else { 0 })
      let style = @ansi.style_of(id).unwrap()
      @debug.assert_eq((style.fg, style.bold, style.id()), (n - 1, bold, id))
    }
  }
  for bad in [-1, 257, 511, 769, 2147483647] {
    assert_true(@ansi.style_of(bad) is None)
  }
}
