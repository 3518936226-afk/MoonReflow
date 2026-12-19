///|
test "all 0/1/2-cut splits match an independent source and span oracle" {
  // Independent oracle:
  // line 0: "e\u{301}" (514, [0,2), col 0..1), "📎" (515, [2,4), col 1..3),
  //         "中" (721, [4,5), col 3..5); bold stays set across fg-only SGR.
  // CRLF carries color-only ESC[22;39m between CR and LF (no blank line).
  // line 1: "✈️" (0, [0,2), col 0..2), "A\u{1b}[" (5, [2,5), col 2..5, "?[").
  let sample = b"\x1b[1;31me\x1b[32m\xcc\x81\xf0\x9f\x93\x8e\x1b[38;5;208m\xe4\xb8\xad\r\x1b[22;39m\n\xe2\x9c\x88\x1b[34m\xef\xb8\x8fA\x1b["
  let n = sample.length()
  @debug.assert_eq(n, 57)
  for a in 0..<=n {
    for b in a..<=n {
      let r = @ansi.Reader()
      let v = @flow.Viewport(width=12, height=4)
      let rev0 = v.revision()
      @debug.assert_eq(r.push_to(v, sample[0:a]), Ok(()))
      if a == 0 {
        @debug.assert_eq(v.revision(), rev0)
      }
      @debug.assert_eq(r.push_to(v, sample[a:b]), Ok(()))
      @debug.assert_eq(r.push_to(v, sample[b:n]), Ok(()))
      @debug.assert_eq(r.finish_to(v), Ok(()))
      let rev_done = v.revision()
      @debug.assert_eq(r.finish_to(v), Ok(()))
      @debug.assert_eq(v.revision(), rev_done)
      @debug.assert_eq(r.position(), 57L)
      @debug.assert_eq(v.first_line(), 0)
      @debug.assert_eq(v.last_line(), 1)
      @debug.assert_eq(v.source(0), Some("e\u{301}📎中"))
      @debug.assert_eq(v.source(1), Some("✈️A\u{1b}["))
      @debug.assert_eq(v.source(2), None)
      let rows = v.styled_rows()
      @debug.assert_eq(
        rows.map(sr => {
          (sr.row.line, sr.row.text, sr.row.columns, sr.row.substituted)
        }),
        [(0, "e\u{301}📎中", 5, false), (1, "✈️A?[", 5, true)],
      )
      @debug.assert_eq(
        rows.map(sr => {
          sr.spans.map(s => {
            (
              (s.style, s.start, s.end),
              (s.text_start, s.text_end, s.column, s.columns),
            )
          })
        }),
        [
          [
            ((514, 0, 2), (0, 2, 0, 1)),
            ((515, 2, 4), (2, 4, 1, 2)),
            ((721, 4, 5), (4, 5, 3, 2)),
          ],
          [((0, 0, 2), (0, 2, 0, 2)), ((5, 2, 5), (2, 5, 2, 3))],
        ],
      )
    }
  }
}

///|
test "reject keeps partial UTF-8, partial SGR, pin, and revision intact for retry" {
  let r = @ansi.Reader()
  let v = @flow.Viewport(width=8, height=3, keep_lines=2)
  // Color-only SGR splits CRLF; then both CSI "\x1b[3" and UTF-8 "\xf0\x9f" stay open.
  @debug.assert_eq(r.push_to(v, b"\x1b[33ma\r\x1b[35m\n\x1b[3\xf0\x9f"), Ok(()))
  @debug.assert_eq(r.position(), 18L)
  @debug.assert_eq(r.check_utf8(), Err(@stream.Incomplete(16L, 2)))
  assert_true(v.pin(line=0))
  let old_rows = v.styled_rows()
  let old_rev = v.revision()
  // "\x1b[3📎" fits limit 5 and "\n" would evict line 0, then "abcdef" overflows.
  @debug.assert_eq(
    r.push_to(v, b"\x93\x8e\n\x1b[32mabcdef", max_line_units=5),
    Err(@stream.Rejected(18L)),
  )
  @debug.assert_eq(r.append_to(v, "1m"), Err(@stream.Incomplete(16L, 2)))
  @debug.assert_eq(r.finish_to(v), Err(@stream.Incomplete(16L, 2)))
  @debug.assert_eq(r.position(), 18L)
  @debug.assert_eq(r.check_utf8(), Err(@stream.Incomplete(16L, 2)))
  @debug.assert_eq(v.revision(), old_rev)
  @debug.assert_eq(v.styled_rows(), old_rows)
  assert_false(v.was_evicted())
  @debug.assert_eq(v.source(0), Some("a"))
  // Retry completes "📎", flushes "\x1b[3" in fg=5 (id 6), then writes "ok" in fg=2 (id 3).
  @debug.assert_eq(
    r.push_to(v, b"\x93\x8e\n\x1b[32mok", max_line_units=5),
    Ok(()),
  )
  @debug.assert_eq(r.position(), 28L)
  assert_true(v.was_evicted())
  assert_true(v.revision() != old_rev)
  @debug.assert_eq(v.source(0), None)
  @debug.assert_eq(v.source(1), Some("\u{1b}[3📎"))
  @debug.assert_eq(v.source(2), Some("ok"))
  @debug.assert_eq(
    v
    .styled_rows()
    .map(sr => (sr.row.text, sr.spans.map(s => (s.style, s.start, s.end)))),
    [("?[3📎", [(6, 0, 5)]), ("ok", [(3, 0, 2)])],
  )
}

///|
test "64-param SGR boundary, overflow, color-only reject, and repeated finish" {
  let r = @ansi.Reader()
  let v = @flow.Viewport(width=80, height=2)
  let p64 = "1;".repeat(31) + "31"
  @debug.assert_eq(p64.length(), 64)
  let rev0 = v.revision()
  // Exactly 64 param code units fill the pending CSI buffer; reject preserves all 66 slots.
  @debug.assert_eq(r.append_to(v, "\u{1b}[" + p64), Ok(()))
  @debug.assert_eq(v.revision(), rev0)
  @debug.assert_eq(
    r.append_to(v, "mA", max_line_units=0),
    Err(@stream.Rejected(0L)),
  )
  @debug.assert_eq(v.revision(), rev0)
  @debug.assert_eq(r.append_to(v, "mA", max_line_units=1), Ok(()))
  let rev1 = v.revision()
  assert_true(rev1 != rev0)
  // Color-only SGR and finish are rejected when current line exceeds cap.
  @debug.assert_eq(
    r.append_to(v, "\u{1b}[32m", max_line_units=0),
    Err(@stream.Rejected(0L)),
  )
  @debug.assert_eq(r.finish_to(v, max_line_units=0), Err(@stream.Rejected(0L)))
  @debug.assert_eq(v.revision(), rev1)
  // Accepted color-only SGR must not advance revision; bold stays set after rejected finish.
  @debug.assert_eq(r.append_to(v, "\u{1b}[32m"), Ok(()))
  @debug.assert_eq(v.revision(), rev1)
  // 65th param byte flushes verbatim without changing style; 64 zeros reset to default.
  @debug.assert_eq(r.append_to(v, "B\u{1b}[" + p64 + ";mC"), Ok(()))
  @debug.assert_eq(
    r.append_to(v, "\u{1b}[" + String::make(64, '0') + "mD"),
    Ok(()),
  )
  let rev2 = v.revision()
  @debug.assert_eq(r.finish_to(v), Ok(()))
  @debug.assert_eq(r.finish_to(v), Ok(()))
  @debug.assert_eq(v.revision(), rev2)
  @debug.assert_eq(v.source(0), Some("AB\u{1b}[" + p64 + ";mCD"))
  @debug.assert_eq(
    v.styled_rows()[0].spans.map(s => (s.style, s.start, s.end)),
    [(514, 0, 1), (515, 1, 71), (0, 71, 72)],
  )
}

///|
test "eviction clears old styles when ring slots wrap with SGR" {
  let r = @ansi.Reader()
  let v = @flow.Viewport(width=8, height=3, keep_lines=2)
  @debug.assert_eq(r.push_to(v, b"\x1b[31mred\r\x1b[0m\n"), Ok(()))
  assert_true(v.pin(line=0))
  @debug.assert_eq(r.push_to(v, b"\x1b[32mgrn\np\x1b[0mlain\n"), Ok(()))
  assert_true(v.was_evicted())
  @debug.assert_eq(
    v.anchor().map(a => (a.line, a.offset, a.at)),
    Some((2, 0, 0)),
  )
  @debug.assert_eq(v.first_line(), 2)
  @debug.assert_eq(v.last_line(), 3)
  @debug.assert_eq(v.source(0), None)
  @debug.assert_eq(v.source(1), None)
  @debug.assert_eq(v.source(2), Some("plain"))
  @debug.assert_eq(v.source(3), Some(""))
  @debug.assert_eq(
    v.styled_rows().map(sr => sr.spans.map(s => (s.style, s.start, s.end))),
    // Green survives the newline. Only the explicit reset clears it.
    [[(3, 0, 1), (0, 1, 5)], []],
  )
}
