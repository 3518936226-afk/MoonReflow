///|
/// Project `MatchStatus` into plain comparable values because `@flow.Match`
/// is a read-only struct outside `3518936226-afk/moonreflow`.
fn match_status_parts(
  status : @logreader.MatchStatus,
) -> (String, Int32, Int32, Int32) {
  match status {
    NoQuery => ("none", -1, -1, -1)
    NotFound => ("not_found", -1, -1, -1)
    Matched(m) => ("matched", m.line, m.start, m.end)
    Evicted(m) => ("evicted", m.line, m.start, m.end)
  }
}

///|
/// Project `NextMatchResult` into plain comparable values without constructing
/// read-only `@flow.Match`.
fn next_match_parts(
  result : @logreader.NextMatchResult,
) -> (String, Int32, Int32, Int32) {
  match result {
    Moved(m) => ("moved", m.line, m.start, m.end)
    NoNext => ("no_next", -1, -1, -1)
    NoQuery => ("no_query", -1, -1, -1)
  }
}

///|
/// Helper: feed bytes one byte at a time to stress-test cross-chunk UTF-8,
/// CRLF, and SGR escape boundaries.
fn push_byte_by_byte(
  reader : @logreader.LogReader,
  data : Bytes,
) -> Result[Unit, String] {
  let len = data.length()
  for i in 0..<len {
    match reader.push_bytes(data[i:i + 1]) {
      Ok(_) => ()
      Err(e) => return Err(@logreader.format_stream_error(e))
    }
  }
  match reader.finish() {
    Ok(_) => Ok(())
    Err(e) => Err(@logreader.format_stream_error(e))
  }
}

///|
test "fragmented Chinese UTF-8 and CRLF across 1-byte chunks" {
  let r = @logreader.LogReader::new(
    width=10,
    height=3,
    keep_lines=100,
    find_query=Some("中文错误"),
  ).unwrap()
  // "日志头部\r\n构建中文错误#1\r\n尾部"
  let payload = b"\xe6\x97\xa5\xe5\xbf\x97\xe5\xa4\xb4\xe9\x83\xa8\r\n\xe6\x9e\x84\xe5\xbb\xba\xe4\xb8\xad\xe6\x96\x87\xe9\x94\x99\xe8\xaf\xaf#1\r\n\xe5\xb0\xbe\xe9\x83\xa8"
  @debug.assert_eq(push_byte_by_byte(r, payload), Ok(()))
  @debug.assert_eq(r.byte_position(), payload.length().to_int64())
  @debug.assert_eq(r.first_line(), 0)
  @debug.assert_eq(r.last_line(), 2)
  @debug.assert_eq(r.source(0), Some("日志头部"))
  @debug.assert_eq(r.source(1), Some("构建中文错误#1"))
  @debug.assert_eq(r.source(2), Some("尾部"))
  @debug.assert_eq(r.is_following(), false)
  @debug.assert_eq(r.evicted(), false)
  @debug.assert_eq(r.exit_code(), 0)
  // "构建" is 2 UTF-16 code units, "中文错误" is 4 UTF-16 code units.
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 1, 2, 6))
  let loc = r.locate_match().unwrap()
  @debug.assert_eq(loc.hit_line, Some(1))
  @debug.assert_eq(loc.hit_offset, Some(2))
  // "构建" occupies 4 cells, "中" occupies 2 cells at column 4.
  @debug.assert_eq(loc.row, 1)
  @debug.assert_eq(loc.column, 4)
  @debug.assert_eq(loc.columns, 2)
}

///|
test "split ANSI SGR across chunks preserves styles and strips from source coords" {
  let r = @logreader.LogReader::new(
    width=6,
    height=3,
    keep_lines=100,
    find_query=Some("错#4"),
    ansi=true,
  ).unwrap()
  // Split inside ESC[31m AND inside UTF-8 bytes of "错" (0xE9 0x94 0x99).
  let chunks : Array[Bytes] = [
    b"CI \x1b[1;", b"31m\xe9\x94", b"\x99#4\x1b[0", b"m:ok\nnext line",
  ]
  for c in chunks {
    @debug.assert_eq(r.push_bytes(c), Ok(()))
  }
  @debug.assert_eq(r.finish(), Ok(()))
  @debug.assert_eq(r.source(0), Some("CI 错#4:ok"))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 0, 3, 6))
  let snap = r.snapshot()
  @debug.assert_eq(snap.rows[0].text, "CI 错#")
  @debug.assert_eq(snap.rows[1].text, "4:ok")
  // First span on row 0 is plain "CI ", second span is bold red (fg=1) "错#".
  @debug.assert_eq(snap.rows[0].spans.length(), 2)
  @debug.assert_eq(snap.rows[0].spans[0].fg, -1)
  @debug.assert_eq(snap.rows[0].spans[0].bold, false)
  @debug.assert_eq(snap.rows[0].spans[1].fg, 1)
  @debug.assert_eq(snap.rows[0].spans[1].bold, true)
  // Color continues seamlessly onto wrapped row 1 ("4" is bold red, ":ok" plain).
  @debug.assert_eq(snap.rows[1].spans.length(), 2)
  @debug.assert_eq(snap.rows[1].spans[0].fg, 1)
  @debug.assert_eq(snap.rows[1].spans[0].bold, true)
  @debug.assert_eq(snap.rows[1].spans[1].fg, -1)
  @debug.assert_eq(snap.rows[1].spans[1].bold, false)
  let loc = snap.match_state.located.unwrap()
  @debug.assert_eq(loc.hit_line, Some(0))
  @debug.assert_eq(loc.hit_offset, Some(3))
}

///|
test "terminal control sequences (OSC, CSI clear, BEL) are neutralized in display rows" {
  let r = @logreader.LogReader::new(width=40, height=4, ansi=true).unwrap()
  let malicious = b"a\x1b]0;pwned\x07b\x1b[2Jc\x0d\x0a\x1b[38;5;208mok\x1b[0m"
  @debug.assert_eq(r.push_bytes(malicious), Ok(()))
  @debug.assert_eq(r.finish(), Ok(()))
  let snap = r.snapshot()
  @debug.assert_eq(snap.rows.length(), 2)
  // No raw ESC (27) or BEL (7) may survive into rendered Row.text.
  for row in snap.rows {
    for ch in row.text {
      let c = ch.to_int()
      assert_true(c >= 32 && c != 127)
    }
  }
  assert_true(snap.rows[0].substituted)
  @debug.assert_eq(snap.rows[0].text, "a?]0;pwned?b?[2Jc")
  @debug.assert_eq(snap.rows[1].text, "ok")
  @debug.assert_eq(snap.rows[1].spans[0].fg, 208)
  // TTY frame only emits ESC before '[' from our own renderer, never log BEL
  // or raw OSC/CSI controls from the log payload.
  let tty = r.render_tty()
  assert_true(!tty.contains("\u{07}"))
  assert_true(!tty.contains("\u{1b}]0;pwned"))
  assert_true(!tty.contains("\u{1b}[2J"))
  assert_true(tty.contains("?]0;pwned?"))
  assert_true(tty.contains("?[2J"))
  let tty_len = tty.length()
  for i in 0..<tty_len {
    if tty[i].to_int() == 27 {
      assert_true(i + 1 < tty_len && tty[i + 1].to_int() == 91)
    }
  }
}

///|
test "duplicate errors never swap the locked first match across appends and resize" {
  let r = @logreader.LogReader::new(
    width=20,
    height=3,
    keep_lines=50,
    find_query=Some("ERR-42"),
  ).unwrap()
  @debug.assert_eq(r.push_bytes(b"boot\nprefix ERR-42 first\nok\n"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 1, 7, 13))
  let before = r.anchor()
  // Append many duplicate errors; locked target MUST stay at line 1, start 7.
  @debug.assert_eq(
    r.push_bytes(b"ERR-42 second\nERR-42 third\nmore\nmore\n"),
    Ok(()),
  )
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 1, 7, 13))
  @debug.assert_eq(r.anchor(), before)
  @debug.assert_eq(r.is_following(), false)
  // Resize narrower so the match wraps inside line 1.
  r.resize(width=7, height=3)
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 1, 7, 13))
  let loc_narrow = r.locate_match().unwrap()
  @debug.assert_eq(loc_narrow.hit_line, Some(1))
  @debug.assert_eq(loc_narrow.hit_offset, Some(7))
  @debug.assert_eq(loc_narrow.row, 1)
  @debug.assert_eq(loc_narrow.column, 0)
  // Widen back; exact same source coordinate remains pinned.
  r.resize(width=40, height=4)
  let loc_wide = r.locate_match().unwrap()
  @debug.assert_eq(loc_wide.hit_line, Some(1))
  @debug.assert_eq(loc_wide.hit_offset, Some(7))
  @debug.assert_eq(loc_wide.column, 7)
  // Jump to next matches in order, then stay put when none remains.
  @debug.assert_eq(next_match_parts(r.next_match()), ("moved", 3, 0, 6))
  @debug.assert_eq(next_match_parts(r.next_match()), ("moved", 4, 0, 6))
  @debug.assert_eq(r.next_match(), @logreader.NoNext)
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 4, 0, 6))
}

///|
test "next_match advances past m.end for repeated adjacent tokens" {
  let r = @logreader.LogReader::new(width=20, height=3, find_query=Some("aa")).unwrap()
  @debug.assert_eq(r.push_bytes(b"aaaaa"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 0, 0, 2))
  @debug.assert_eq(next_match_parts(r.next_match()), ("moved", 0, 2, 4))
  @debug.assert_eq(r.next_match(), @logreader.NoNext)
}

///|
test "eviction flags locked match without jumping to a later duplicate" {
  let r = @logreader.LogReader::new(
    width=20,
    height=3,
    keep_lines=3,
    find_query=Some("FAIL"),
  ).unwrap()
  @debug.assert_eq(r.push_bytes(b"FAIL #1\nline1\n"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 0, 0, 4))
  @debug.assert_eq(r.evicted(), false)
  // Push line 0 past keep_lines=3 while adding another FAIL #2.
  @debug.assert_eq(r.push_bytes(b"line2\nFAIL #2\n"), Ok(()))
  @debug.assert_eq(r.first_line(), 2)
  @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 0, 0, 4))
  // evicted() must stay true across repeated reads.
  assert_true(r.evicted())
  assert_true(r.evicted())
  @debug.assert_eq(r.exit_code(), 1)
  @debug.assert_eq(r.locate_match(), None)
  // Explicitly jumping to next match moves to the retained duplicate and clears eviction.
  @debug.assert_eq(next_match_parts(r.next_match()), ("moved", 3, 0, 4))
  @debug.assert_eq(r.evicted(), false)
  @debug.assert_eq(r.exit_code(), 0)
}

///|
test "eviction notice persists even after manual scroll away and clears on follow" {
  let r = @logreader.LogReader::new(
    width=20,
    height=2,
    keep_lines=3,
    find_query=Some("BOOM"),
  ).unwrap()
  @debug.assert_eq(r.push_bytes(b"BOOM\na\nb"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 0, 0, 4))
  // Manually scroll down so viewport anchor is line 2, not line 0.
  r.scroll_lines(2)
  @debug.assert_eq(r.locate_match(), None)
  // Evict line 0 while viewport anchor remains retained.
  @debug.assert_eq(r.push_bytes(b"\nc\n"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 0, 0, 4))
  assert_true(r.evicted())
  // Returning to tail clears the eviction notice.
  r.follow()
  @debug.assert_eq(r.is_following(), true)
  @debug.assert_eq(r.evicted(), false)
}

///|
test "tail follow, manual paging, jump_to_target, and no match" {
  let r = @logreader.LogReader::new(
    width=12,
    height=2,
    keep_lines=100,
    find_query=Some("MISSING"),
  ).unwrap()
  @debug.assert_eq(r.push_bytes(b"l0\nl1\nl2\nl3\nl4"), Ok(()))
  @debug.assert_eq(r.finish(), Ok(()))
  @debug.assert_eq(r.is_following(), true)
  @debug.assert_eq(r.match_status(), @logreader.NotFound)
  @debug.assert_eq(r.exit_code(), 1)
  let tail_rows = r.snapshot().rows.map(row => row.text)
  @debug.assert_eq(tail_rows, ["l3", "l4"])
  // Manual page up leaves follow mode; paging down returns to tail.
  r.page_up()
  @debug.assert_eq(r.is_following(), false)
  r.page_down()
  @debug.assert_eq(r.is_following(), true)
  // Verify JSON contains required top-level and match fields.
  let json = r.snapshot_json()
  assert_true(json.contains("\"status\":\"not_found\""))
  assert_true(json.contains("\"visible\":false"))
  assert_true(json.contains("\"following\":true"))
  assert_true(json.contains("\"rows\":["))

  // Also test scrolling away from a locked match and jumping back.
  let r2 = @logreader.LogReader::new(
    width=12,
    height=2,
    keep_lines=100,
    find_query=Some("HERE"),
  ).unwrap()
  @debug.assert_eq(r2.push_bytes(b"l0\nHERE\nl2\nl3\nl4"), Ok(()))
  @debug.assert_eq(r2.locate_match() is Some(_), true)
  r2.follow()
  @debug.assert_eq(r2.is_following(), true)
  @debug.assert_eq(r2.locate_match(), None)
  assert_true(r2.jump_to_target())
  @debug.assert_eq(r2.is_following(), false)
  @debug.assert_eq(r2.locate_match().unwrap().hit_line, Some(1))
}

///|
test "invalid UTF-8, truncated EOF, and line limit rejection are atomic" {
  let r = @logreader.LogReader::new(width=16, height=3, max_line_units=5).unwrap()
  @debug.assert_eq(r.push_bytes(b"ab"), Ok(()))
  let pos = r.byte_position()
  // Line exceeds max_line_units=5; state must remain unchanged.
  assert_true(r.push_bytes(b"cdef") is Err(@stream.Rejected(_)))
  @debug.assert_eq(r.byte_position(), pos)
  @debug.assert_eq(r.source(0), Some("ab"))
  // Invalid UTF-8 byte is rejected atomically.
  assert_true(r.push_bytes(b"\xff") is Err(@stream.Invalid(_)))
  @debug.assert_eq(r.byte_position(), pos)
  // Incomplete multi-byte Chinese scalar rejected at finish().
  @debug.assert_eq(r.push_bytes(b"\xe4\xb8"), Ok(()))
  assert_true(r.finish() is Err(@stream.Incomplete(_, _)))
  @debug.assert_eq(r.is_finished(), false)
  // Supplying the missing byte completes cleanly.
  @debug.assert_eq(r.push_bytes(b"\xad"), Ok(()))
  @debug.assert_eq(r.finish(), Ok(()))
  @debug.assert_eq(r.source(0), Some("ab中"))
}

///|
test "argument parser and key decoder" {
  let opts = @logreader.parse_args(
    [
      "--width", "60", "-h", "12", "--keep-lines=500", "--max-line-units", "4096",
      "--find", "ERR", "--json", "--plain", "build.log",
    ][:],
  ).unwrap()
  @debug.assert_eq(opts.width, Some(60))
  @debug.assert_eq(opts.height, Some(12))
  @debug.assert_eq(opts.keep_lines, 500)
  @debug.assert_eq(opts.max_line_units, 4096)
  @debug.assert_eq(opts.find_query, Some("ERR"))
  @debug.assert_eq(opts.json, true)
  @debug.assert_eq(opts.ansi, false)
  @debug.assert_eq(opts.file, Some("build.log"))

  // Reject empty --find, newline --find, zero width, duplicate files.
  assert_true(@logreader.parse_args(["--find", ""][:]) is Err(_))
  assert_true(@logreader.parse_args(["--find", "a\nb"][:]) is Err(_))
  assert_true(@logreader.parse_args(["--width", "0"][:]) is Err(_))
  assert_true(@logreader.parse_args(["a.log", "b.log"][:]) is Err(_))
  assert_true(@logreader.parse_args(["--bogus"][:]) is Err(_))

  // Option terminator `--` allows dash-prefixed filenames.
  let dash = @logreader.parse_args(["--", "-weird.log"][:]).unwrap()
  @debug.assert_eq(dash.file, Some("-weird.log"))

  // Key decoding including coalesced keys and CSI/SS3 sequences.
  @debug.assert_eq(
    @logreader.decode_keys(b"n\x1b[A\x1b[B\x1b[5~\x1b[6~\x1b[H\x1b[Fmq"),
    [
      @logreader.NextMatch,
      @logreader.ScrollUp,
      @logreader.ScrollDown,
      @logreader.PageUp,
      @logreader.PageDown,
      @logreader.JumpOldest,
      @logreader.FollowTail,
      @logreader.JumpMatch,
      @logreader.Quit,
    ],
  )
  @debug.assert_eq(@logreader.decode_keys(b"\x1b"), [@logreader.Quit])
  @debug.assert_eq(@logreader.decode_keys(b"\x03"), [@logreader.Quit])
}

///|
test "invalid LogReader::new parameters are rejected" {
  assert_true(@logreader.LogReader::new(find_query=Some("")) is Err(_))
  assert_true(@logreader.LogReader::new(find_query=Some("a\rb")) is Err(_))
  assert_true(@logreader.LogReader::new(width=0) is Err(_))
  assert_true(@logreader.LogReader::new(height=0) is Err(_))
  assert_true(@logreader.LogReader::new(keep_lines=0) is Err(_))
  assert_true(@logreader.LogReader::new(max_line_units=0) is Err(_))
}

///|
test "plain mode preserves ESC literally as '?' without spans and enforces UTF-8 atomicity" {
  let r = @logreader.LogReader::new(
    width=20,
    height=3,
    keep_lines=10,
    find_query=Some("ERR"),
    ansi=false,
  ).unwrap()
  // 13 bytes before trailing incomplete 2-byte prefix of '中' (0xE4 0xB8 0xAD).
  @debug.assert_eq(r.push_bytes(b"\x1b[31mERR\x1b[0m\n\xe4\xb8"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 0, 5, 8))
  @debug.assert_eq(r.finish(), Err(@stream.Incomplete(13L, 1)))
  @debug.assert_eq(r.is_finished(), false)
  @debug.assert_eq(r.push_bytes(b"\xad"), Ok(()))
  @debug.assert_eq(r.finish(), Ok(()))
  @debug.assert_eq(r.is_finished(), true)
  let snap = r.snapshot()
  @debug.assert_eq(snap.ansi, false)
  @debug.assert_eq(snap.rows[0].text, "?[31mERR?[0m")
  @debug.assert_eq(snap.rows[0].substituted, true)
  @debug.assert_eq(snap.rows[0].spans.is_empty(), true)
  @debug.assert_eq(snap.rows[1].text, "中")
  let loc = r.locate_match().unwrap()
  @debug.assert_eq(loc.row, 0)
  @debug.assert_eq(loc.column, 5)
  @debug.assert_eq(loc.columns, 1)
  @debug.assert_eq(loc.hit_line, Some(0))
  @debug.assert_eq(loc.hit_offset, Some(5))
  let json = r.snapshot_json()
  assert_true(!json.contains("\"spans\":"))
  assert_true(json.contains("\"ansi\":false"))
  assert_true(json.contains("\"status\":\"matched\""))
  assert_true(json.contains("\"text\":\"?[31mERR?[0m\""))
}

///|
test "split Chinese query locks first match and survives narrow wrap resize round-trip" {
  let r = @logreader.LogReader::new(
    width=20,
    height=3,
    keep_lines=50,
    find_query=Some("中文错误"),
  ).unwrap()
  // Chunk 1 ends mid-character inside "文" (0xE6 0x96 0x87); no match yet.
  @debug.assert_eq(
    r.push_bytes(b"top\n\xe5\x89\x8d\xe4\xb8\xad\xe6\x96"),
    Ok(()),
  )
  @debug.assert_eq(r.match_status(), @logreader.NotFound)
  // Chunk 2 completes "前中文错误A" and appends a duplicate "中文错误B".
  @debug.assert_eq(
    r.push_bytes(
      b"\x87\xe9\x94\x99\xe8\xaf\xafA\n\xe4\xb8\xad\xe6\x96\x87\xe9\x94\x99\xe8\xaf\xafB\n",
    ),
    Ok(()),
  )
  @debug.assert_eq(r.finish(), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 1, 1, 5))
  let pinned = r.anchor().unwrap()
  @debug.assert_eq((pinned.line, pinned.offset, pinned.at), (1, 1, 1))
  // Narrow to 4 cells so "前中文错误A" wraps into "前中" / "文错" / "误A".
  r.resize(width=4, height=3)
  let loc4 = r.locate_match().unwrap()
  @debug.assert_eq(loc4.row, 1)
  @debug.assert_eq(loc4.column, 2)
  @debug.assert_eq(loc4.columns, 2)
  @debug.assert_eq(loc4.hit_line, Some(1))
  @debug.assert_eq(loc4.hit_offset, Some(1))
  // Narrow further to 2 cells so each wide glyph occupies its own display row.
  r.resize(width=2, height=3)
  let loc2 = r.locate_match().unwrap()
  @debug.assert_eq(loc2.row, 1)
  @debug.assert_eq(loc2.column, 0)
  @debug.assert_eq(loc2.columns, 2)
  @debug.assert_eq(loc2.hit_line, Some(1))
  @debug.assert_eq(loc2.hit_offset, Some(1))
  @debug.assert_eq(r.anchor(), Some(pinned))
}

///|
test "scroll to tail clears eviction notice, no-op scroll keeps it, and handle_key works" {
  // Scrolling down from pinned history back to tail clears the eviction flag.
  let r = @logreader.LogReader::new(
    width=20,
    height=2,
    keep_lines=3,
    find_query=Some("ERR"),
  ).unwrap()
  @debug.assert_eq(r.push_bytes(b"ERR0\nl1\nl2"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("matched", 0, 0, 3))
  @debug.assert_eq(r.push_bytes(b"\nl3\nl4"), Ok(()))
  @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 0, 0, 3))
  @debug.assert_eq(r.is_following(), false)
  assert_true(r.evicted())
  r.page_down()
  @debug.assert_eq(r.is_following(), true)
  @debug.assert_eq(r.evicted(), false)

  // A no-op scroll while already following must not falsely clear eviction.
  let r2 = @logreader.LogReader::new(
    width=20,
    height=2,
    keep_lines=3,
    find_query=Some("ERR"),
  ).unwrap()
  @debug.assert_eq(r2.push_bytes(b"ERR0\nl1\nl2"), Ok(()))
  r2.follow()
  @debug.assert_eq(r2.push_bytes(b"\nl3\nl4"), Ok(()))
  @debug.assert_eq(r2.is_following(), true)
  assert_true(r2.evicted())
  r2.scroll_lines(1)
  assert_true(r2.evicted())
  r2.follow()
  @debug.assert_eq(r2.evicted(), false)

  // Without --find: manual history anchor eviction and key event dispatch.
  let r3 = @logreader.LogReader::new(width=20, height=2, keep_lines=3).unwrap()
  @debug.assert_eq(r3.push_bytes(b"a\nb\nc"), Ok(()))
  assert_true(r3.handle_key(@logreader.ScrollUp))
  @debug.assert_eq(r3.is_following(), false)
  @debug.assert_eq(r3.push_bytes(b"\nd"), Ok(()))
  assert_true(r3.evicted())
  assert_true(r3.evicted())
  assert_true(r3.handle_key(@logreader.Ignore))
  assert_true(r3.evicted())
  assert_true(r3.handle_key(@logreader.JumpOldest))
  @debug.assert_eq(r3.evicted(), false)
  @debug.assert_eq(r3.is_following(), false)
  assert_true(r3.handle_key(@logreader.FollowTail))
  @debug.assert_eq(r3.is_following(), true)
  assert_true(!r3.handle_key(@logreader.Quit))
}

///|
test "snapshot_json escapes special characters, tracks eviction, and sanitize_inline blocks controls" {
  @debug.assert_eq(
    @logreader.sanitize_inline("\u{1b}[2J\u{07}\u{7f}\u{9b}\u{202e}ok"),
    "?[2J????ok",
  )

  let r = @logreader.LogReader::new(
    width=30,
    height=3,
    keep_lines=2,
    find_query=Some("a\"b\\c"),
    ansi=true,
  ).unwrap()
  @debug.assert_eq(r.push_bytes(b"\x1b[32mhi a\"b\\c ok\x1b[0m\nnext"), Ok(()))
  let json = r.snapshot_json()
  assert_true(json.length() >= 2)
  @debug.assert_eq(json[0].to_int(), 123)
  @debug.assert_eq(json[json.length() - 1].to_int(), 125)
  for ch in json {
    assert_true(ch.to_int() >= 32)
  }
  assert_true(json.contains("\"status\":\"matched\""))
  assert_true(json.contains("\"query\":\"a\\\"b\\\\c\""))
  assert_true(json.contains("\"visible\":true"))
  assert_true(json.contains("\"hit\":{\"line\":0,\"offset\":3}"))
  assert_true(json.contains("\"spans\":["))
  assert_true(json.contains("\"fg\":2"))

  // Evict line 0 and verify evicted match coordinates remain preserved in JSON.
  @debug.assert_eq(r.push_bytes(b"\nmore\n"), Ok(()))
  let json2 = r.snapshot_json()
  assert_true(json2.contains("\"status\":\"evicted\""))
  assert_true(json2.contains("\"evicted\":true"))
  assert_true(json2.contains("\"line\":0"))
  assert_true(json2.contains("\"start\":3"))
  assert_true(json2.contains("\"end\":8"))
  assert_true(json2.contains("\"visible\":false"))
  assert_true(json2.contains("\"hit\":null"))

  // Extra option parser edge cases: inline values, missing values, boolean flags with values.
  let eq_opts = @logreader.parse_args(
    ["--width=40", "--height=10", "--find=a=b", "-"][:],
  ).unwrap()
  @debug.assert_eq(eq_opts.width, Some(40))
  @debug.assert_eq(eq_opts.height, Some(10))
  @debug.assert_eq(eq_opts.find_query, Some("a=b"))
  @debug.assert_eq(eq_opts.file, Some("-"))
  assert_true(@logreader.parse_args(["--width"][:]) is Err(_))
  assert_true(@logreader.parse_args(["--find"][:]) is Err(_))
  assert_true(@logreader.parse_args(["--width", "1048577"][:]) is Err(_))
  assert_true(@logreader.parse_args(["--json=true"][:]) is Err(_))
  assert_true(@logreader.help_text().contains("Usage: node cli.js"))
  assert_true(
    @logreader.help_text(bundled=true).contains("Usage: node LogReader.cjs"),
  )
}

///|
/// Helper: feed `chunks` sequentially into a fresh `LogReader` and finish it.
fn feed_chunks(
  chunks : Array[BytesView],
  width~ : Int32 = 80,
  height~ : Int32 = 24,
  keep_lines~ : Int32 = 3,
  max_line_units~ : Int32 = 131072,
  find_query~ : String? = None,
  ansi~ : Bool = true,
) -> @logreader.LogReader raise {
  let r = @logreader.LogReader::new(
    width~,
    height~,
    keep_lines~,
    max_line_units~,
    find_query~,
    ansi~,
  ).unwrap()
  for c in chunks {
    @debug.assert_eq(r.push_bytes(c), Ok(()))
  }
  @debug.assert_eq(r.finish(), Ok(()))
  r
}

///|
/// Helper: verify single-chunk, every 2-way split, and 1-byte-at-a-time feeds
/// produce bit-for-bit identical snapshots, JSON, and exit codes.
fn assert_chunk_equivalent(
  payload : Bytes,
  width~ : Int32 = 80,
  height~ : Int32 = 24,
  keep_lines~ : Int32 = 3,
  find_query~ : String? = None,
  ansi~ : Bool = true,
) -> @logreader.LogReader raise {
  let len = payload.length()
  let single = feed_chunks(
    [payload[0:len]],
    width~,
    height~,
    keep_lines~,
    find_query~,
    ansi~,
  )
  let expected_snap = single.snapshot()
  let expected_json = single.snapshot_json()
  let expected_exit = single.exit_code()

  for i in 0..<(len + 1) {
    let split = feed_chunks(
      [payload[0:i], payload[i:len]],
      width~,
      height~,
      keep_lines~,
      find_query~,
      ansi~,
    )
    @debug.assert_eq(split.snapshot(), expected_snap)
    @debug.assert_eq(split.snapshot_json(), expected_json)
    @debug.assert_eq(split.exit_code(), expected_exit)
  }

  let by_byte = @logreader.LogReader::new(
    width~,
    height~,
    keep_lines~,
    find_query~,
    ansi~,
  ).unwrap()
  @debug.assert_eq(push_byte_by_byte(by_byte, payload), Ok(()))
  @debug.assert_eq(by_byte.snapshot(), expected_snap)
  @debug.assert_eq(by_byte.snapshot_json(), expected_json)
  @debug.assert_eq(by_byte.exit_code(), expected_exit)
  single
}

///|
test "evicted first match without trailing LF is identical across single chunk and all splits" {
  let payload = b"ERR first\nmid\nx\nERR second"
  @debug.assert_eq(payload.length(), 26)
  for ansi in [true, false] {
    let single = assert_chunk_equivalent(
      payload,
      width=80,
      height=24,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(single.exit_code(), 1)
    @debug.assert_eq(
      match_status_parts(single.match_status()),
      ("evicted", 0, 0, 3),
    )
    @debug.assert_eq(single.evicted(), true)
    @debug.assert_eq(single.is_following(), false)
    @debug.assert_eq(single.first_line(), 1)
    @debug.assert_eq(single.last_line(), 3)
    let json = single.snapshot_json()
    assert_true(json.contains("\"status\":\"evicted\""))
    assert_true(json.contains("\"line\":0"))
    assert_true(json.contains("\"evicted\":true"))
    assert_true(json.contains("\"following\":false"))

    // Explicit split right after line 1 ("ERR first\n" | "mid\nx\nERR second"),
    // and check with height=2 so pinned oldest-line rows differ from tail rows.
    let narrow_single = assert_chunk_equivalent(
      payload,
      width=20,
      height=2,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    let narrow_split = feed_chunks(
      [payload[0:10], payload[10:26]],
      width=20,
      height=2,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(narrow_single.snapshot(), narrow_split.snapshot())
    @debug.assert_eq(narrow_single.snapshot().rows.map(row => row.text), [
      "mid", "x",
    ])

    // Explicit next_match moves to the retained duplicate and clears eviction.
    @debug.assert_eq(next_match_parts(single.next_match()), ("moved", 3, 0, 3))
    @debug.assert_eq(single.evicted(), false)
    @debug.assert_eq(single.exit_code(), 0)
  }
}

///|
test "evicted first match with trailing LF and no-duplicate inputs never report not_found" {
  let with_dup = b"FAIL #1\nl1\nl2\nFAIL #2\n"
  for ansi in [true, false] {
    let r = assert_chunk_equivalent(
      with_dup,
      width=80,
      height=24,
      keep_lines=3,
      find_query=Some("FAIL"),
      ansi~,
    )
    @debug.assert_eq(r.exit_code(), 1)
    @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 0, 0, 4))
    @debug.assert_eq(r.evicted(), true)
    @debug.assert_eq(r.first_line(), 2)
    @debug.assert_eq(r.last_line(), 4)
  }

  let no_dup_no_lf = b"ERR first\nmid\nx\nlast"
  for ansi in [true, false] {
    let r = assert_chunk_equivalent(
      no_dup_no_lf,
      width=80,
      height=24,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(r.exit_code(), 1)
    @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 0, 0, 3))
    @debug.assert_eq(r.evicted(), true)
    @debug.assert_eq(r.is_following(), false)
  }

  let no_dup_lf = b"FAIL #1\nl1\nl2\nok\n"
  for ansi in [true, false] {
    let r = assert_chunk_equivalent(
      no_dup_lf,
      width=80,
      height=24,
      keep_lines=3,
      find_query=Some("FAIL"),
      ansi~,
    )
    @debug.assert_eq(r.exit_code(), 1)
    @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 0, 0, 4))
    @debug.assert_eq(r.evicted(), true)
  }
}

///|
test "push_bytes chunk equivalence across keep_lines=1, SGR-split UTF-8, CRLF, and retained hits" {
  // keep_lines=1: match on line 0, line 1, after empty lines + CRLF, and flushed ESC.
  for ansi in [true, false] {
    let r0 = assert_chunk_equivalent(
      b"ERR\nmid\nERR2",
      width=20,
      height=2,
      keep_lines=1,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(
      match_status_parts(r0.match_status()),
      ("evicted", 0, 0, 3),
    )

    let r1 = assert_chunk_equivalent(
      b"ok\nERR\nlast",
      width=20,
      height=2,
      keep_lines=1,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(
      match_status_parts(r1.match_status()),
      ("evicted", 1, 0, 3),
    )

    let r2 = assert_chunk_equivalent(
      b"\n\nERR\r\nnext",
      width=20,
      height=2,
      keep_lines=1,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(
      match_status_parts(r2.match_status()),
      ("evicted", 2, 0, 3),
    )
  }

  let r_esc = assert_chunk_equivalent(
    b"a\x1b\nnext",
    width=20,
    height=2,
    keep_lines=1,
    find_query=Some("a\u{1b}"),
    ansi=true,
  )
  @debug.assert_eq(
    match_status_parts(r_esc.match_status()),
    ("evicted", 0, 0, 2),
  )

  // SGR splits the Chinese match "中文错误" in half and CRLF evicts line 0 in one chunk.
  let sgr_cn = b"\x1b[31m\xe4\xb8\xad\x1b[1;32m\xe6\x96\x87\xe9\x94\x99\xe8\xaf\xaf\x1b[0m\r\nl1\r\n\x1b[33m\xe4\xb8\xad\xe6\x96\x87\xe9\x94\x99\xe8\xaf\xaf#2\x1b[0m"
  let r_cn = assert_chunk_equivalent(
    sgr_cn,
    width=20,
    height=3,
    keep_lines=2,
    find_query=Some("中文错误"),
    ansi=true,
  )
  @debug.assert_eq(
    match_status_parts(r_cn.match_status()),
    ("evicted", 0, 0, 4),
  )
  @debug.assert_eq(r_cn.first_line(), 1)
  @debug.assert_eq(r_cn.last_line(), 2)
  @debug.assert_eq(r_cn.snapshot().rows[1].spans[0].fg, 3)

  // Match completed across a chunk boundary and evicted in the same second chunk.
  let cross_payload = b"pre ERR\nl1\nl2\nERR2"
  for ansi in [true, false] {
    let r_cross = assert_chunk_equivalent(
      cross_payload,
      width=20,
      height=3,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(
      match_status_parts(r_cross.match_status()),
      ("evicted", 0, 4, 7),
    )
    let r_two = feed_chunks(
      [cross_payload[0:6], cross_payload[6:18]],
      width=20,
      height=3,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(r_two.snapshot(), r_cross.snapshot())
  }

  // Earlier non-matching lines are evicted while the first match on line 2 stays retained.
  let retained = b"a\nb\nERR first\nc\nERR second"
  for ansi in [true, false] {
    let r_keep = assert_chunk_equivalent(
      retained,
      width=20,
      height=3,
      keep_lines=3,
      find_query=Some("ERR"),
      ansi~,
    )
    @debug.assert_eq(
      match_status_parts(r_keep.match_status()),
      ("matched", 2, 0, 3),
    )
    @debug.assert_eq(r_keep.evicted(), false)
    @debug.assert_eq(r_keep.exit_code(), 0)
  }
}

///|
test "multi-line searching path preserves atomic rejection for invalid UTF-8 and line limits" {
  for ansi in [true, false] {
    let r = @logreader.LogReader::new(
      width=20,
      height=3,
      keep_lines=2,
      max_line_units=6,
      find_query=Some("ERR"),
      ansi~,
    ).unwrap()
    let prefix = if ansi { b"\x1b[31mab" } else { b"ab" }
    @debug.assert_eq(r.push_bytes(prefix), Ok(()))
    let pos = r.byte_position()
    @debug.assert_eq(r.match_status(), @logreader.NotFound)

    // Multi-line chunk has an early match AND a later overlong line; must reject atomically.
    let overlong = if ansi {
      b"\x1b[32m\nERR\nok\n1234567"
    } else {
      b"\nERR\nok\n1234567"
    }
    @debug.assert_eq(r.push_bytes(overlong), Err(@stream.Rejected(pos)))
    @debug.assert_eq(r.byte_position(), pos)
    @debug.assert_eq(r.match_status(), @logreader.NotFound)
    @debug.assert_eq(r.first_line(), 0)
    @debug.assert_eq(r.last_line(), 0)
    @debug.assert_eq(r.evicted(), false)
    @debug.assert_eq(r.source(0), Some("ab"))

    // Multi-line chunk has an early match AND trailing invalid UTF-8; must reject atomically.
    @debug.assert_eq(
      r.push_bytes(b"\nERR\nok\n\xff"),
      Err(@stream.Invalid(pos + 8L)),
    )
    @debug.assert_eq(r.byte_position(), pos)
    @debug.assert_eq(r.match_status(), @logreader.NotFound)
    @debug.assert_eq(r.first_line(), 0)
    @debug.assert_eq(r.last_line(), 0)
    @debug.assert_eq(r.source(0), Some("ab"))

    // Subsequent valid chunk succeeds without leaking rejected SGR style.
    @debug.assert_eq(r.push_bytes(b"c\nERR\nx\nERR2"), Ok(()))
    @debug.assert_eq(r.finish(), Ok(()))
    @debug.assert_eq(match_status_parts(r.match_status()), ("evicted", 1, 0, 3))
    @debug.assert_eq(r.evicted(), true)
    @debug.assert_eq(r.first_line(), 2)
    @debug.assert_eq(r.last_line(), 3)
    if ansi {
      @debug.assert_eq(r.snapshot().rows[0].spans[0].fg, 1)
    }
  }

  // finish() while searching rejects a flushed escape exceeding max_line_units atomically.
  let r_fin = @logreader.LogReader::new(
    width=20,
    height=3,
    keep_lines=2,
    max_line_units=4,
    find_query=Some("ERR"),
    ansi=true,
  ).unwrap()
  @debug.assert_eq(r_fin.push_bytes(b"abc\x1b[31"), Ok(()))
  @debug.assert_eq(r_fin.finish(), Err(@stream.Rejected(7L)))
  @debug.assert_eq(r_fin.is_finished(), false)
  @debug.assert_eq(r_fin.match_status(), @logreader.NotFound)
  @debug.assert_eq(r_fin.push_bytes(b"m"), Ok(()))
  @debug.assert_eq(r_fin.finish(), Ok(()))
  @debug.assert_eq(r_fin.is_finished(), true)
  @debug.assert_eq(r_fin.source(0), Some("abc"))
}
