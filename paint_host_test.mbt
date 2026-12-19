///|
test "prepare a host value once when the painted width agrees" {
  let v = @moonreflow.Viewport(width=12, height=2)
  let mut calls = 0
  let result = v
    .fit_paint("abcdef", columns=6, render=text => {
      calls += 1
      (text.length(), text.length())
    })
    .unwrap()
  assert_false(result.substituted)
  @debug.assert_eq(result.value, 6)
  @debug.assert_eq(calls, 1)
  @debug.assert_eq(v.work(), (0L, 0L))
}

///|
test "a mismatching host gets a local repair, including a zero-cell replacement" {
  let v = @moonreflow.Viewport(width=12, height=2, ambiguous_wide=true)
  v.append("a·b")
  let narrow = v
    .fit_paint("a·b", columns=4, render=s => (s, s.length()))
    .unwrap()
  @debug.assert_eq(narrow.value, "a??b")
  assert_true(narrow.substituted)
  @debug.assert_eq(v.source(0), Some("a·b"))
  let zero = v
    .fit_paint("\u{600}", columns=0, render=s => (s, s.length()))
    .unwrap()
  @debug.assert_eq(zero.value, "")
  assert_true(zero.substituted)
}

///|
test "recheck the assembled value, use a measured fallback, refuse an incompatible host" {
  let v = @moonreflow.Viewport(width=4, height=1)
  let x = v
    .fit_paint("A你", columns=3, render=s => {
      if s == "A??" {
        (s, 2)
      } else {
        (s, s.length())
      }
    })
    .unwrap()
  @debug.assert_eq(x.value, "???")
  assert_true(x.substituted)
  assert_true(v.fit_paint("X", columns=1, render=s => (s, 0)) is None)
  for w in [-1, 5, 2147483647] {
    assert_true(v.fit_paint("X", columns=w, render=s => (s, w)) is None)
  }
}

///|
test "one width conflict among a million cells preserves the other glyphs" {
  let width = 1_048_576
  let v = @moonreflow.Viewport(width~, height=1, ambiguous_wide=true)
  let mut calls = 0
  let left = "a".repeat(524_287)
  let right = "b".repeat(524_287)
  let fitted = v
    .fit_paint(left + "·" + right, columns=width, render=s => {
      calls += 1
      (s, s.length())
    })
    .unwrap()
  assert_true(fitted.value == left + "??" + right)
  assert_true(fitted.substituted)
  assert_true(calls <= 128)
}

///|
test "very long clusters at either edge do not swallow a small neighbor" {
  let v = @moonreflow.Viewport(width=4, height=1, ambiguous_wide=true)
  let cluster = "z" + "\u{301}".repeat(5000)
  for
    (text, expected) in [
      ("·" + cluster, "??" + cluster),
      (cluster + "·", cluster + "??"),
    ] {
    let mut calls = 0
    let fit = v
      .fit_paint(text, columns=3, render=s => {
        calls += 1
        let n = if s == cluster {
          1
        } else if s == text {
          2
        } else if s == expected {
          3
        } else {
          s.length()
        }
        (s, n)
      })
      .unwrap()
    assert_true(fit.value == expected)
    assert_true(calls <= 8)
  }
}

///|
test "one repair remembers short repeats but a later renderer gets its own measurements" {
  let v = @moonreflow.Viewport(width=4095, height=1, ambiguous_wide=true)
  let text = "A·".repeat(1365)
  let mut calls = 0
  let fitted = v
    .fit_paint(text, columns=4095, render=s => {
      calls += 1
      (s, s.length())
    })
    .unwrap()
  assert_true(fitted.substituted)
  assert_true(fitted.value == "A??".repeat(1365))
  assert_true(calls <= 259)
  let next = v
    .fit_paint("A·", columns=3, render=s => {
      let w = if s == "A" {
        0
      } else if s == "·" {
        2
      } else if s == "?·" {
        3
      } else {
        s.length()
      }
      (s, w)
    })
    .unwrap()
  @debug.assert_eq(next.value, "?·")
}

///|
test "a hard budget can decline local repair while guaranteeing a measured width" {
  let v = @moonreflow.Viewport(width=16, height=1, ambiguous_wide=true)
  for budget in [-1, 0, 1] {
    let mut calls = 0
    let result = v
      .fit_paint("abc·z", columns=6, max_probes=budget, render=s => {
        calls += 1
        (s, s.length())
      })
      .unwrap()
    @debug.assert_eq(result.value, "??????")
    assert_true(calls <= 3)
  }
}
