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
