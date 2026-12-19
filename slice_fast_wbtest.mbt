///|
test "measure_slice uses plain arithmetic addressing for long ASCII with budget=1" {
  let text = "a".repeat(260)
  let v = Viewport(width=10, height=30)
  v.append(text)
  assert_false(v.measure_slice(budget=1))
  assert_true(v.cache[0] is None)
  @debug.assert_eq(v.cached_rows(), 0L)
  assert_true(v.total_rows() is None)
  assert_true(v.row_number(line=0, offset=0) is None)
  assert_false(v.seek_row(0L))
  @debug.assert_eq(v.work(), (1L, 1L))
  match v.directory {
    Some(d) => {
      assert_true(d.slicing)
      match d.pending {
        Some(p) => {
          assert_true(p.index.plain)
          @debug.assert_eq(p.index.size, 1)
          @debug.assert_eq(p.index.starts.length(), 1)
          @debug.assert_eq(p.index.widths.length(), 1)
          assert_true(p.index.projection is None)
        }
        None => assert_true(false)
      }
    }
    None => assert_true(false)
  }
  let mut calls = 1
  while !v.measure_slice(budget=1) {
    calls += 1
    assert_true(v.cache[0] is None)
    @debug.assert_eq(v.cached_rows(), 0L)
    @debug.assert_eq(v.work(), (calls.to_int64(), 1L))
    assert_true(calls < 260)
  }
  calls += 1
  @debug.assert_eq(calls, 260)
  @debug.assert_eq(v.work(), (260L, 1L))
  @debug.assert_eq(v.cached_rows(), 26L)
  match v.cache[0] {
    Some(slot) => {
      @debug.assert_eq(slot.id, 0)
      assert_true(slot.index.plain)
      @debug.assert_eq(slot.index.size, 260)
      @debug.assert_eq(slot.index.starts.length(), 1)
      @debug.assert_eq(slot.index.widths.length(), 1)
    }
    None => assert_true(false)
  }
  match v.directory {
    Some(d) => {
      assert_false(d.slicing)
      assert_true(d.pending is None)
    }
    None => assert_true(false)
  }
  @debug.assert_eq(v.total_rows(), Some(26L))
  @debug.assert_eq(v.work(), (260L, 1L))
  @debug.assert_eq(v.rows(), wrap(text, width=10))
  @debug.assert_eq(v.work(), (260L, 1L))
  // Lines below 256 UTF-16 units stay on explicit arrays.
  let short_text = "b".repeat(255)
  let short = Viewport(width=10, height=30)
  short.append(short_text)
  while !short.measure_slice(budget=1) {

  }
  @debug.assert_eq(short.work(), (255L, 1L))
  match short.cache[0] {
    Some(slot) => {
      assert_false(slot.index.plain)
      @debug.assert_eq(slot.index.starts.length(), 26)
      @debug.assert_eq(slot.index.widths.length(), 26)
    }
    None => assert_true(false)
  }
  // A non-ASCII first part on a long line never enters plain mode.
  let non_ascii = "é" + "a".repeat(260)
  let non = Viewport(width=10, height=30)
  non.append(non_ascii)
  assert_false(non.measure_slice(budget=1))
  match non.directory {
    Some(d) =>
      match d.pending {
        Some(p) => {
          assert_false(p.index.plain)
          @debug.assert_eq(p.index.size, 1)
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  while !non.measure_slice(budget=1) {

  }
  @debug.assert_eq(non.work(), (261L, 1L))
  @debug.assert_eq(non.total_rows(), Some(27L))
  @debug.assert_eq(non.rows(), wrap(non_ascii, width=10))
}

///|
test "measure_slice reuses plain and hot projections across resizes" {
  let plain_text = "x".repeat(300)
  let v = Viewport(width=10, height=40)
  v.append(plain_text)
  assert_true(v.measure_slice(budget=300))
  @debug.assert_eq(v.work(), (300L, 1L))
  @debug.assert_eq(v.cached_rows(), 30L)
  v.resize(width=7, height=40)
  assert_true(v.measure_slice(budget=1))
  @debug.assert_eq(v.work(), (300L, 1L))
  @debug.assert_eq(v.cached_rows(), 43L)
  @debug.assert_eq(v.total_rows(), Some(43L))
  match v.cache[0] {
    Some(slot) => {
      assert_true(slot.index.plain)
      @debug.assert_eq(slot.index.starts.length(), 1)
    }
    None => assert_true(false)
  }
  @debug.assert_eq(v.rows(), wrap(plain_text, width=7)[3:].to_owned())
  @debug.assert_eq(v.work(), (300L, 1L))
  v.resize(width=1, height=40)
  assert_true(v.measure_slice(budget=1))
  @debug.assert_eq(v.work(), (300L, 1L))
  @debug.assert_eq(v.cached_rows(), 300L)
  @debug.assert_eq(v.total_rows(), Some(300L))
  v.resize(width=13, height=40)
  assert_true(v.measure_slice(budget=1))
  @debug.assert_eq(v.work(), (300L, 1L))
  @debug.assert_eq(v.cached_rows(), 24L)
  // Build a hot projection via two eager layouts at different widths.
  let wide = "中".repeat(1200)
  let h = Viewport(width=10, height=5)
  h.append(wide)
  ignore(h.rows())
  @debug.assert_eq(h.work(), (1200L, 1L))
  @debug.assert_eq(h.projected_cells(), 0)
  h.resize(width=7, height=5)
  ignore(h.rows())
  @debug.assert_eq(h.work(), (2400L, 2L))
  @debug.assert_eq(h.projected_cells(), 2400)
  @debug.assert_eq(h.cached_rows(), 400L)
  // Reuse the hot projection across multiple widths with zero rescans.
  h.resize(width=5, height=5)
  assert_true(h.measure_slice(budget=1))
  @debug.assert_eq(h.work(), (2400L, 2L))
  @debug.assert_eq(h.projected_cells(), 2400)
  @debug.assert_eq(h.cached_rows(), 600L)
  @debug.assert_eq(h.total_rows(), Some(600L))
  h.resize(width=2, height=5)
  assert_true(h.measure_slice(budget=1))
  @debug.assert_eq(h.work(), (2400L, 2L))
  @debug.assert_eq(h.projected_cells(), 2400)
  @debug.assert_eq(h.cached_rows(), 1200L)
  @debug.assert_eq(h.total_rows(), Some(1200L))
  // A one-unit append that finishes in this call keeps the projection.
  h.append("x")
  assert_true(h.measure_slice(budget=1))
  @debug.assert_eq(h.work(), (2401L, 2L))
  @debug.assert_eq(h.projected_cells(), 2401)
  @debug.assert_eq(h.cached_rows(), 1201L)
  @debug.assert_eq(h.total_rows(), Some(1201L))
  // A multi-unit append that stalls detaches pending and drops its projection.
  h.append("yz")
  assert_false(h.measure_slice(budget=1))
  @debug.assert_eq(h.work(), (2402L, 2L))
  assert_true(h.cache[0] is None)
  @debug.assert_eq(h.cached_rows(), 0L)
  @debug.assert_eq(h.projected_cells(), 0)
  match h.directory {
    Some(d) =>
      match d.pending {
        Some(p) => {
          assert_true(p.index.projection is None)
          @debug.assert_eq(p.index.size, 1202)
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  assert_true(h.measure_slice(budget=1))
  @debug.assert_eq(h.work(), (2403L, 2L))
  @debug.assert_eq(h.cached_rows(), 1202L)
  @debug.assert_eq(h.total_rows(), Some(1202L))
  // Width 1 cannot project 2-cell glyphs and falls back to a fresh build.
  let h2 = Viewport(width=4, height=5)
  h2.append(wide)
  ignore(h2.rows())
  h2.resize(width=6, height=5)
  ignore(h2.rows())
  @debug.assert_eq(h2.work(), (2400L, 2L))
  @debug.assert_eq(h2.projected_cells(), 2400)
  h2.resize(width=1, height=5)
  assert_false(h2.measure_slice(budget=10))
  @debug.assert_eq(h2.work(), (2410L, 3L))
  match h2.cache[0] {
    Some(old) => @debug.assert_eq(old.index.policy.width, 6)
    None => assert_true(false)
  }
  match h2.directory {
    Some(d) =>
      match d.pending {
        Some(p) => {
          assert_true(p.index.projection is None)
          @debug.assert_eq(p.index.size, 10)
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  while !h2.measure_slice(budget=64) {

  }
  @debug.assert_eq(h2.work(), (3600L, 3L))
  @debug.assert_eq(h2.total_rows(), Some(1200L))
  @debug.assert_eq(h2.projected_cells(), 0)
  @debug.assert_eq(h2.rows()[0].text, "?")
}

///|
test "late combining, VS16 and keycap appends promote plain prefixes accurately" {
  // Combining mark appended after a plain line is complete, visible and resized.
  let base_a = "a".repeat(256)
  let v1 = Viewport(width=10, height=30)
  v1.append(base_a)
  assert_true(v1.measure_slice(budget=256))
  ignore(v1.rows())
  v1.append("\u{301}")
  v1.resize(width=7, height=30)
  assert_true(v1.measure_slice(budget=1))
  @debug.assert_eq(v1.work(), (257L, 1L))
  match v1.cache[0] {
    Some(slot) => assert_false(slot.index.plain)
    None => assert_true(false)
  }
  @debug.assert_eq(v1.total_rows(), Some(37L))
  @debug.assert_eq(v1.rows(), wrap(base_a + "\u{301}", width=7)[7:].to_owned())
  // Late VS16 arriving while budget=1 slicing is mid-line on a plain prefix.
  let v2 = Viewport(width=4, height=80)
  let prefix = "a".repeat(259) + "✈"
  v2.append(prefix)
  for _ in 0..<100 {
    assert_false(v2.measure_slice(budget=1))
  }
  match v2.directory {
    Some(d) =>
      match d.pending {
        Some(p) => {
          assert_true(p.index.plain)
          @debug.assert_eq(p.index.size, 100)
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  v2.append("\u{fe0f}")
  while !v2.measure_slice(budget=1) {

  }
  @debug.assert_eq(v2.work(), (261L, 1L))
  @debug.assert_eq(v2.total_rows(), Some(66L))
  let got2 = v2.rows()
  @debug.assert_eq(got2, wrap(prefix + "\u{fe0f}", width=4))
  @debug.assert_eq(got2[64].text, "aaa")
  @debug.assert_eq(got2[65].text, "✈️")
  // Late keycap sequence widening a digit at the right margin after display.
  let digit_line = "a".repeat(255) + "1"
  let v3 = Viewport(width=16, height=20)
  v3.append(digit_line)
  assert_true(v3.measure_slice(budget=256))
  @debug.assert_eq(v3.total_rows(), Some(16L))
  ignore(v3.rows())
  v3.append("\u{fe0f}\u{20e3}")
  assert_false(v3.measure_slice(budget=1))
  assert_true(v3.cache[0] is None)
  @debug.assert_eq(v3.cached_rows(), 0L)
  match v3.directory {
    Some(d) =>
      match d.pending {
        Some(p) => {
          assert_false(p.index.plain)
          @debug.assert_eq(p.index.size, 257)
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  assert_true(v3.measure_slice(budget=1))
  @debug.assert_eq(v3.work(), (258L, 1L))
  @debug.assert_eq(v3.total_rows(), Some(17L))
  let got3 = v3.rows()
  @debug.assert_eq(got3, wrap(digit_line + "\u{fe0f}\u{20e3}", width=16))
  @debug.assert_eq(got3[15].text, "a".repeat(15))
  @debug.assert_eq(got3[16].text, "1\u{fe0f}\u{20e3}")
}

///|
test "deferred surrogate pair preserves cached hot projection" {
  let v = Viewport(width=6, height=5)
  let hot = "中".repeat(1200)
  v.append("a\n" + hot)
  ignore(v.rows())
  v.resize(width=4, height=5)
  ignore(v.rows())
  @debug.assert_eq(v.work(), (2400L, 2L))
  @debug.assert_eq(v.projected_cells(), 2400)
  v.append("🤖")
  // Line 0 consumes 1 unit, leaving 1 unit of a 2-unit call for a surrogate pair.
  assert_false(v.measure_slice(budget=2))
  @debug.assert_eq(v.work(), (2401L, 3L))
  @debug.assert_eq(v.projected_cells(), 2400)
  match v.directory {
    Some(d) => {
      @debug.assert_eq(d.next, 1)
      assert_true(d.pending is None)
    }
    None => assert_true(false)
  }
  assert_true(v.measure_slice(budget=2))
  @debug.assert_eq(v.work(), (2403L, 3L))
  @debug.assert_eq(v.projected_cells(), 2402)
  @debug.assert_eq(v.total_rows(), Some(602L))
}

///|
test "detached pending stays private across interleaved rows" {
  let base = "a".repeat(256)
  let v = Viewport(width=10, height=10)
  v.append(base)
  assert_true(v.measure_slice(budget=256))
  v.append("bc")
  assert_false(v.measure_slice(budget=1))
  assert_true(v.cache[0] is None)
  @debug.assert_eq(v.cached_rows(), 0L)
  @debug.assert_eq(v.work(), (257L, 1L))
  @debug.assert_eq(v.rows(), wrap(base + "bc", width=10)[16:].to_owned())
  @debug.assert_eq(v.work(), (515L, 2L))
  match v.directory {
    Some(d) =>
      match d.pending {
        Some(p) => @debug.assert_eq(p.index.size, 257)
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  assert_true(v.measure_slice(budget=1))
  @debug.assert_eq(v.work(), (516L, 2L))
  @debug.assert_eq(v.total_rows(), Some(26L))
  @debug.assert_eq(v.cached_rows(), 26L)
  match v.directory {
    Some(d) => {
      assert_false(d.slicing)
      assert_true(d.pending is None)
    }
    None => assert_true(false)
  }
}

///|
test "interleaving edits, rows, measure, append, resize and ring eviction with cache_lines=1" {
  let v = Viewport(width=6, height=4, keep_lines=3, cache_lines=1)
  v.append("a".repeat(260) + "\n" + "b".repeat(20) + "\nc")
  assert_false(v.measure_slice(budget=10))
  @debug.assert_eq(v.work(), (10L, 1L))
  assert_true(v.cache[0] is None)
  // Interleaving rows() displaces cache slot 0 without touching pending line 0.
  let frame = v.rows()
  @debug.assert_eq(frame.length(), 4)
  assert_true(v.total_rows() is None)
  match v.directory {
    Some(d) =>
      match d.pending {
        Some(p) => {
          assert_true(p.index.plain)
          @debug.assert_eq(p.index.size, 10)
        }
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  // Editing the pending line cancels pending progress cleanly.
  assert_true(v.edit(line=0, start=100, end=101, insert="é"))
  match v.directory {
    Some(d) => assert_true(d.pending is None)
    None => assert_true(false)
  }
  assert_false(v.measure_slice(budget=5))
  // A no-op edit on another line and a height-only resize preserve pending.
  assert_true(v.edit(line=1, start=0, end=1, insert="b"))
  v.resize(width=6, height=6)
  match v.directory {
    Some(d) =>
      match d.pending {
        Some(p) => @debug.assert_eq(p.index.size, 5)
        None => assert_true(false)
      }
    None => assert_true(false)
  }
  // Ring eviction drops the invalidated directory and pending cursor.
  v.append("\n" + "d".repeat(260))
  assert_true(v.directory is None)
  assert_false(v.measure(budget=1))
  v.append("\ne")
  assert_true(v.directory is None)
  while !v.measure_slice(budget=17) {

  }
  @debug.assert_eq(v.total_rows(), Some(46L))
  match v.cache[0] {
    Some(slot) => @debug.assert_eq(slot.id, 4)
    None => assert_true(false)
  }
  @debug.assert_eq(v.cached_rows(), 1L)
  v.resize(width=8, height=6)
  while !v.measure_slice(budget=13) {

  }
  @debug.assert_eq(v.total_rows(), Some(35L))
}
