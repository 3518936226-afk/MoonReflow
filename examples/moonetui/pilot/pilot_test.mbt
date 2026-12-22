///|
fn join_lines(lines : Array[String], sep : String) -> String {
  let mut out = ""
  for i, line in lines {
    if i > 0 {
      out = out + sep
    }
    out = out + line
  }
  out
}

///|
test "normal log: append-only tie and 80->36->20->80 resize cost" {
  let sample = join_lines(
      [
        "2026-12-21T10:00:01Z INFO boot service=ingest worker=01 config=default-production-profile",
        "2026-12-21T10:00:02Z INFO loaded 128 route rules and initialized connection pool size=32",
        "2026-12-21T10:00:03Z WARN upstream timeout on shard-07 retrying request id=req-88412",
        "2026-12-21T10:00:04Z INFO health check ok latency_ms=4", "2026-12-21T10:00:05Z INFO batch committed count=42",
        "2026-12-21T10:00:06Z INFO checkpoint flushed", "2026-12-21T10:00:07Z INFO idle",
      ],
      "\n",
    ) +
    "\n"
  guard @pilot.evaluate_pilot(sample, 3) is Ok(r) else {
    abort("expected normal log to succeed")
  }
  assert_eq(r.initial_records, 7)
  assert_eq(r.appended_records, 2)
  assert_eq(r.phases.length(), 5)
  assert_true(r.summary.all_fair)
  assert_true(r.summary.append_only_tie)
  assert_true(r.summary.rich_log_all_aligned)
  assert_true(r.summary.reflow_log_all_aligned)
  let start = r.phases[0]
  let append = r.phases[1]
  let w36 = r.phases[2]
  let w20 = r.phases[3]
  let w80 = r.phases[4]
  assert_eq(append.rich_log.rewrote, false)
  assert_eq(append.rich_log.resubmitted_records, 0)
  assert_eq(append.rich_log.extra_reposition_ops, 0)
  assert_eq(append.rich_log.fixed_scroll_drift, 0)
  assert_true(
    w36.rich_log.rewrote && w20.rich_log.rewrote && w80.rich_log.rewrote,
  )
  assert_true(w36.rich_log.scroll_offset > start.rich_log.scroll_offset)
  assert_true(w20.rich_log.scroll_offset > w36.rich_log.scroll_offset)
  assert_eq(w80.rich_log.scroll_offset, start.rich_log.scroll_offset)
  assert_true(
    w36.rich_log.fixed_scroll_drift > 0 && w20.rich_log.fixed_scroll_drift > 0,
  )
  assert_eq(w80.rich_log.fixed_scroll_drift, 0)
  assert_eq(r.summary.rich_log_rewrites, 3)
  assert_eq(r.summary.rich_log_resubmitted_records, 27)
  assert_eq(r.summary.rich_log_extra_reposition_ops, 3)
  for p in r.phases {
    assert_true(p.rich_log.screen_verified)
    assert_eq(p.rich_log.screen_row, 0)
    assert_eq(p.reflow_log.screen_row, 0)
    assert_eq(p.reflow_log.screen_col, 0)
    assert_eq(p.reflow_log.hit_line, 3)
    assert_eq(p.reflow_log.hit_offset, 0)
    assert_eq(p.reflow_log.row_line, 3)
    assert_eq(p.reflow_log.row_start, 0)
    assert_true(p.reflow_log.screen_verified)
    assert_eq(p.reflow_log.verify_note, "ok")
    assert_eq(p.reflow_log.fallback_spans, 0)
  }
}

///|
test "duplicate records stay pinned to original record index" {
  let dup = "WARN retry timeout while syncing shard-03 segment-99"
  let sample = join_lines(
    [
      "INFO start pipeline with long header to force wrap under narrow widths", dup,
      "INFO intermediate status line between duplicate entries", dup, "INFO step 5",
      "INFO step 6", "INFO step 7", "INFO step 8",
    ],
    "\n",
  )
  guard @pilot.evaluate_pilot(sample, 4) is Ok(r) else {
    abort("expected duplicate log to succeed")
  }
  assert_true(r.summary.all_fair)
  assert_true(r.summary.rich_log_all_aligned)
  assert_true(r.summary.reflow_log_all_aligned)
  for p in r.phases {
    assert_eq(p.reflow_log.hit_line, 4)
    assert_eq(p.reflow_log.hit_offset, 0)
    assert_eq(p.reflow_log.row_line, 4)
    assert_eq(p.reflow_log.row_start, 0)
    assert_true(p.reflow_log.screen_verified)
    assert_eq(p.reflow_log.verify_note, "ok")
    assert_true(p.rich_log.scroll_offset >= 3)
  }
  assert_true(
    r.phases[3].rich_log.scroll_offset > r.phases[0].rich_log.scroll_offset,
  )
}

///|
test "mixed CJK and English with CRLF across wide and narrow widths" {
  let sample = join_lines(
      [
        "2026-12-21 INFO 启动日志流水线并加载默认配置 moonreflow-pilot-v1",
        "2026-12-21 WARN 节点 sh-02 响应偏慢 latency=420ms 准备切换备用通道",
        "2026-12-21 ERROR 校验失败：模块 moonetui/widget 返回异常状态码 code=503",
        "2026-12-21 INFO 已触发重试队列 queue=alpha", "2026-12-21 INFO 节点恢复正常",
        "2026-12-21 INFO 写入快照完成", "2026-12-21 INFO 心跳正常",
      ],
      "\r\n",
    ) +
    "\r\n"
  guard @pilot.evaluate_pilot(sample, 3) is Ok(r) else {
    abort("expected CJK CRLF log to succeed")
  }
  assert_eq(r.initial_records, 7)
  assert_true(r.summary.all_fair)
  assert_true(r.summary.rich_log_all_aligned)
  assert_true(r.summary.reflow_log_all_aligned)
  assert_true(
    r.phases[2].rich_log.scroll_offset > r.phases[0].rich_log.scroll_offset,
  )
  assert_true(
    r.phases[3].rich_log.scroll_offset > r.phases[2].rich_log.scroll_offset,
  )
  assert_true(r.phases[2].rich_log.fixed_scroll_drift > 0)
  assert_true(
    r.phases[3].rich_log.fixed_scroll_drift >
    r.phases[2].rich_log.fixed_scroll_drift,
  )
  for p in r.phases {
    assert_eq(p.reflow_log.hit_line, 3)
    assert_eq(p.reflow_log.hit_offset, 0)
    assert_eq(p.reflow_log.row_line, 3)
    assert_eq(p.reflow_log.row_start, 0)
    assert_true(p.reflow_log.screen_verified)
    assert_eq(p.reflow_log.fallback_spans, 0)
  }
}

///|
test "box drawing, trailing spaces, and tab expansion verify real screen strips" {
  let compile_like = join_lines(
    [
      "Error: [4036]", "     ╭─[ .\\logreader\\logreader_test.mbt:136:24 ]",
      "     │", " 136 │     @logreader.Matched({ line: 1, start: 7, end: 13 }),",
      "     │                        ───────────────┬──────────────  ",
      "     │                                       ╰──────────────── Cannot create values.",
      "─────╯",
    ],
    "\n",
  )
  guard @pilot.evaluate_pilot(compile_like, 1) is Ok(cr) else {
    abort("expected compile-like log to succeed")
  }
  assert_true(cr.summary.all_fair)
  assert_true(cr.summary.rich_log_all_aligned)
  assert_true(cr.summary.reflow_log_all_aligned)
  assert_eq(cr.summary.reflow_log_total_fallbacks, 0)
  for p in cr.phases {
    assert_true(p.reflow_log.screen_verified)
    assert_eq(p.reflow_log.verify_note, "ok")
    assert_eq(p.reflow_log.row_line, 1)
    assert_eq(p.reflow_log.row_start, 0)
  }
  let tabbed = join_lines(
    [
      "INFO header line", "\tWARN\tpayload with trailing spaces  ", "INFO line 3",
      "INFO line 4", "INFO line 5", "INFO line 6",
    ],
    "\n",
  )
  guard @pilot.evaluate_pilot(tabbed, 2) is Ok(tr) else {
    abort("expected tabbed log to succeed")
  }
  assert_true(tr.summary.reflow_log_all_aligned)
  for p in tr.phases {
    assert_true(p.reflow_log.screen_verified)
    assert_eq(p.reflow_log.verify_note, "ok")
  }
}

///|
test "tab expansion must end at the actual stop, not just somewhere in the next eight cells" {
  let (bad, _) = @pilot.verify_rendered_row("x Z", "x Z", "x\tZ", false, 0)
  assert_false(bad)
  let (good, _) = @pilot.verify_rendered_row(
    "x       Z", "x       Z", "x\tZ", false, 0,
  )
  assert_true(good)
  let (edge, _) = @pilot.verify_rendered_row(
    "xx  ",
    "xx  ",
    "xx\t",
    false,
    0,
    width=4,
  )
  assert_true(edge)
  let (last, _) = @pilot.verify_rendered_row(
    "abcdefg Z", "abcdefg Z", "abcdefg\tZ", false, 0,
  )
  let (next, _) = @pilot.verify_rendered_row(
    "abcdefgh        Z", "abcdefgh        Z", "abcdefgh\tZ", false, 0,
  )
  assert_true(last && next)
}

///|
test "regression: blank strip, wrong row/text, substitution, and fallback fail conservatively" {
  let cases : Array[(String, String, String, Bool, Int32, Bool, String)] = [
    (
      "Error: [4036]       ", "Error: [4036]", "Error: [4036]", false, 0, true, "ok",
    ),
    ("WARN   " + "     ", "WARN   ", "WARN   ", false, 0, true, "ok"),
    ("        WARN        ", "        WARN", "\tWARN", false, 0, true, "ok"),
    (
      "                    ", "Error: [4036]", "Error: [4036]", false, 0, false,
      "rendered_strip_blank",
    ),
    (
      "     ╭─[ foo.mbt ]  ", "Error: [4036]", "Error: [4036]", false, 0, false,
      "rendered_strip_mismatch",
    ),
    (
      "Error: [4036]!      ", "Error: [4036]", "Error: [4036]", false, 0, false,
      "rendered_strip_mismatch",
    ),
    (
      "OTHER               ", "OTHER", "Error: [4036]", false, 0, false, "source_text_mismatch",
    ),
    (
      "Error: ?????        ", "Error: ?????", "Error: [4036]", true, 0, false, "row_display_substituted",
    ),
    (
      "Error: ?????        ", "Error: [4036]", "Error: [4036]", false, 1, false,
      "render_fallback_substituted",
    ),
    (
      "                    ", "Error: [4036]", "Error: [4036]", false, 1, false,
      "render_fallback_blank",
    ),
    (
      "Error: [4036]       ", "Error: [4036]", "Error: [4036]", false, 1, false,
      "render_fallback",
    ),
    (
      "                    ", "                    ", "                    ", false,
      0, false, "target_row_blank_unverifiable",
    ),
  ]
  for c in cases {
    let (rendered, row_text, src, subst, fb, exp_ok, exp_note) = c
    let (ok, note) = @pilot.verify_rendered_row(
      rendered, row_text, src, subst, fb,
    )
    assert_eq(ok, exp_ok)
    assert_eq(note, exp_note)
  }
  let leading_spaces = join_lines(
    [
      "line 1", "                         TAIL", "line 3", "line 4", "line 5", "line 6",
    ],
    "\n",
  )
  guard @pilot.evaluate_pilot(leading_spaces, 2) is Ok(r) else {
    abort("expected leading-spaces log to return report")
  }
  assert_true(r.phases[0].reflow_log.aligned)
  assert_true(r.phases[2].reflow_log.aligned)
  assert_false(r.phases[3].reflow_log.aligned)
  assert_false(r.phases[3].reflow_log.screen_verified)
  assert_eq(r.phases[3].reflow_log.verify_note, "target_row_blank_unverifiable")
  assert_false(r.phases[3].rich_log.aligned)
  assert_true(r.phases[4].reflow_log.aligned)
  assert_false(r.summary.reflow_log_all_aligned)
  assert_false(r.summary.rich_log_all_aligned)
}

///|
test "whitespace-only inputs, boundaries, no-drift log, and zero source leakage" {
  assert_eq(@pilot.evaluate_pilot("", 1) is Err(_), true)
  guard @pilot.evaluate_pilot("   ", 1) is Err(ws1) else {
    abort("expected spaces-only input to fail")
  }
  assert_true(ws1.contains("whitespace"))
  guard @pilot.evaluate_pilot("\t\t\n  \r\n\n", 1) is Err(ws2) else {
    abort("expected multiline whitespace-only input to fail")
  }
  assert_true(ws2.contains("whitespace"))
  let short_log = join_lines(
    ["line 1", "line 2", "line 3", "line 4", "line 5"],
    "\n",
  )
  guard @pilot.evaluate_pilot(short_log, 1) is Ok(no_drift) else {
    abort("expected exact 5-line log from line 1 to succeed")
  }
  assert_true(no_drift.summary.all_fair)
  assert_true(no_drift.summary.rich_log_all_aligned)
  assert_true(no_drift.summary.reflow_log_all_aligned)
  assert_eq(no_drift.summary.rich_log_fixed_scroll_drifted_phases, 0)
  guard @pilot.evaluate_pilot(short_log, 2) is Err(tail_err) else {
    abort("expected insufficient tail to be rejected")
  }
  assert_true(tail_err.contains("trailing") && tail_err.contains("5"))
  assert_true(@pilot.evaluate_pilot("l1\nl2\nl3\nl4", 1) is Err(_))
  let secret = "SECRET_TOKEN_XYZ_987"
  let ansi = "ok 1\n\u{1b}[31m" + secret + "\u{1b}[0m\nok 3\nok 4\nok 5\nok 6\n"
  let ansi_json = @pilot.run_pilot(ansi, 2)
  assert_true(ansi_json.contains("\"ok\":false"))
  assert_false(ansi_json.contains(secret))
  assert_true(@pilot.evaluate_pilot("a\rb\nc\nd\ne\nf", 1) is Err(_))
  assert_true(@pilot.evaluate_pilot("a\u{00}b\nc\nd\ne\nf", 1) is Err(_))
  assert_true(@pilot.evaluate_pilot("a\n\nc\nd\ne\nf", 2) is Err(_))
  assert_true(@pilot.evaluate_pilot("a\nb\nc\nd\ne", 0) is Err(_))
  assert_true(@pilot.evaluate_pilot("a\nb\nc\nd\ne", 6) is Err(_))
  let clean = join_lines(["p1", secret, "p3", "p4", "p5", "p6"], "\n")
  let ok_json = @pilot.run_pilot(clean, 2)
  assert_true(ok_json.contains("\"ok\":true"))
  assert_true(ok_json.contains("\"append_only_tie\":true"))
  assert_true(ok_json.contains("\"screen_verified\":true"))
  assert_true(ok_json.contains("\"verify_note\":\"ok\""))
  assert_true(ok_json.contains("\"row_line\":2"))
  assert_true(ok_json.contains("\"row_start\":0"))
  assert_false(ok_json.contains(secret))
}

///|
test "Unicode blanks are refused, leading spaces and literal tabs are kept" {
  guard @pilot.evaluate_pilot("\u{3000}\n\u{00a0}\r\n\u{2002}", 1) is Err(ws) else {
    abort("expected unicode whitespace-only input to fail")
  }
  assert_true(ws.contains("whitespace"))
  let rest = "\nb\nc\nd\ne\nf\n"
  for gap in ["\u{3000}", "\u{a0}", "\u{2002}", "\t"] {
    assert_true(@pilot.evaluate_pilot(gap + rest, 1) is Err(_))
    guard @pilot.evaluate_pilot(gap + "X" + rest, 1) is Ok(j) else {
      abort("indented text rejected")
    }
    assert_true(j.ok)
  }
  guard @pilot.evaluate_pilot("\u{3000}".repeat(40) + "X" + rest, 1) is Ok(p) else {
    abort("the record contains text")
  }
  assert_false(p.ok)
  assert_eq(p.phases[0].reflow_log.verify_note, "target_row_blank_unverifiable")
  assert_true(@pilot.rich_source_matches("a\tb   ", "a\tb"))
  assert_false(@pilot.rich_source_matches("wrong     ", "right"))
  assert_false(@pilot.rich_source_matches("r      ", "right"))
  assert_false(@pilot.rich_source_matches("x z  ", "x\tz"))
}

///|
test "zero-width prefix can render but clicking the first cell hits another offset" {
  for prefix in ["\u{200b}", "\u{feff}"] {
    guard @pilot.evaluate_pilot("a\n" + prefix + "X\nb\nc\nd\ne\nf", 2) is Ok(p) else {
      abort("missing diagnostic")
    }
    let phase = p.phases[0].reflow_log
    assert_false(p.ok)
    assert_true(phase.screen_verified)
    assert_eq(phase.hit_offset, 1)
    assert_eq(phase.fallback_spans, 0)
    assert_eq(phase.verify_note, "hit_position_mismatch")
  }
}
