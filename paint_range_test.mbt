///|
fn paint_range_base_tokens() -> Array[(String, Int32)] {
  [
    ("a", 1),
    ("你", 2),
    ("\u{1F600}", 2),
    ("e\u{0301}", 1),
    ("汉\u{0301}\u{0302}", 2),
    ("g\u{0308}\u{0301}\u{0300}", 1),
    ("\u{1F469}\u{1F3FD}\u{200D}\u{1F4BB}", 2),
    ("\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}\u{200D}\u{1F466}", 2),
  ]
}

///|
/// A deliberately tiny independent renderer. No partial emoji or combining
/// sequence is a token. An invalid probe fails even if the final result fits.
fn measure_tokens(text : String, tokens : Array[(String, Int32)]) -> Int32? {
  let mut tail = text[:]
  let mut width = 0
  while !tail.is_empty() {
    let mut matched = false
    for token in tokens {
      let (glyph, w) = token
      if tail.has_prefix(glyph[:]) {
        width += w
        tail = tail[glyph.length():]
        matched = true
        break
      }
    }
    if !matched {
      return None
    }
  }
  Some(width)
}

///|
fn check_repair(count : Int32, pos : Int32, budget : Int32) -> Unit raise {
  let base = paint_range_base_tokens()
  let narrow = paint_range_base_tokens()
  narrow.push(("·", 1))
  narrow.push(("?", 1))
  let input = StringBuilder()
  let expected = StringBuilder()
  let mut cols = 0
  for i in 0..<=count {
    if i == pos {
      input.write_string("·")
      expected.write_string("??")
      cols += 2
    }
    if i < count {
      let (s, w) = base[i % base.length()]
      input.write_string(s)
      expected.write_string(s)
      cols += w
    }
  }
  let v = @moonreflow.Viewport(width=64, height=1, ambiguous_wide=true)
  let mut calls = 0
  let render = (frag : String) => {
    calls += 1
    (frag, measure_tokens(frag, narrow).unwrap())
  }
  let s = input.to_string()
  let fit = (if budget == 256 {
    v.fit_paint(s, columns=cols, render~)
  } else {
    v.fit_paint(s, columns=cols, max_probes=budget, render~)
  }).unwrap()
  @debug.assert_eq(fit.substituted, pos >= 0)
  @debug.assert_eq(measure_tokens(fit.value, narrow), Some(cols))
  assert_true(calls <= budget.max(0) + 3)
  if pos < 0 {
    @debug.assert_eq(calls, 1)
  }
  if budget == 256 || pos < 0 {
    @debug.assert_eq(fit.value, expected.to_string())
  }
}

///|
test "local repair preserves surrounding grapheme clusters across positions and lengths" {
  check_repair(8, -1, 256)
  for count in [0, 1, 2, 3, 5, 8, 16, 32] {
    for pos in 0..<=count {
      check_repair(count, pos, 256)
    }
  }
}

///|
test "small and non-positive probe budgets stay bounded without splitting clusters" {
  for budget in [-5, 0, 1, 2, 4, 8] {
    check_repair(32, -1, budget)
    check_repair(32, 16, budget)
  }
}

///|
test "out-of-range columns and incompatible hosts are rejected within budget" {
  let v = @moonreflow.Viewport(width=4, height=1)
  for budget in [-1, 0, 2, 16] {
    for cols in [-1, 5, 2147483647] {
      let mut calls = 0
      let result = v.fit_paint("X", columns=cols, max_probes=budget, render=s => {
        calls += 1
        (s, cols)
      })
      assert_true(result is None)
      @debug.assert_eq(calls, 0)
    }
    for mode in 0..<5 {
      let mut calls = 0
      let result = v.fit_paint(
        if mode == 4 {
          "\u{0600}"
        } else {
          "A你"
        },
        columns=if mode == 4 { 0 } else { 3 },
        max_probes=budget,
        render=s => {
          calls += 1
          let n = match mode {
            0 => if s == "???" { 3 } else { 0 }
            1 => 0
            2 => if s == "???" { 2 } else { 0 }
            3 =>
              match s {
                "A" => 1
                "??" | "A??" => 2
                "???" => 4
                _ => 0
              }
            _ => 1
          }
          (s, n)
        },
      )
      assert_true(calls <= budget.max(0) + 3)
      if mode == 0 {
        assert_true(result.unwrap().substituted)
        @debug.assert_eq(result.unwrap().value, "???")
      } else {
        assert_true(result is None)
      }
    }
  }
}
