///|
fn step_slice(v : @moonreflow.Viewport, budget : Int32) -> Bool raise {
  let before = v.work().0
  let done = v.measure_slice(budget~)
  let after = v.work().0
  let cap = if budget <= 0 {
    0L
  } else if budget == 1 {
    2L
  } else {
    budget.to_int64()
  }
  assert_true(after >= before && after - before <= cap)
  let m = v.measured_lines()
  assert_true(m >= 0 && m <= v.last_line() - v.first_line())
  if budget <= 0 {
    assert_false(done)
    @debug.assert_eq(after, before)
  } else if !done {
    assert_true(v.total_rows() is None)
    assert_false(v.seek_row(0L))
    assert_true(v.row_number(line=v.first_line() + m, offset=0) is None)
    @debug.assert_eq(v.work().0, after)
  }
  done
}

///|
fn finish_slice(v : @moonreflow.Viewport, budget : Int32) -> Unit raise {
  let mut cap = 16L
  for line in v.first_line()..<(v.last_line() + 1) {
    if v.source(line) is Some(s) {
      cap += s.length().to_int64() * 2L + 4L
    }
  }
  let mut steps = 0L
  while !step_slice(v, budget) {
    steps += 1L
    assert_true(steps <= cap)
  }
}

///|
fn check_ready(
  sut1 : @moonreflow.Viewport,
  sut2 : @moonreflow.Viewport,
  base : @moonreflow.Viewport,
) -> Unit raise {
  let total = base.total_rows().unwrap()
  for sut in [sut1, sut2] {
    @debug.assert_eq(sut.total_rows(), Some(total))
    @debug.assert_eq(
      (sut.first_line(), sut.last_line()),
      (base.first_line(), base.last_line()),
    )
    @debug.assert_eq(sut.measured_lines(), base.measured_lines())
    @debug.assert_eq(
      (sut.is_following(), sut.was_evicted()),
      (base.is_following(), base.was_evicted()),
    )
    @debug.assert_eq(sut.anchor(), base.anchor())
    @debug.assert_eq(sut.rows(), base.rows())
    for line in base.first_line()..<(base.last_line() + 1) {
      @debug.assert_eq(sut.source(line), base.source(line))
      let len = base.source(line).unwrap().length()
      @debug.assert_eq(
        sut.row_number(line~, offset=0),
        base.row_number(line~, offset=0),
      )
      @debug.assert_eq(
        sut.row_number(line~, offset=len),
        base.row_number(line~, offset=len),
      )
    }
  }
  for target in [0L, total / 2L, total - 1L] {
    assert_true(base.seek_row(target))
    let br = base.rows()
    for sut in [sut1, sut2] {
      assert_true(sut.seek_row(target))
      @debug.assert_eq(sut.anchor(), base.anchor())
      @debug.assert_eq(sut.rows(), br)
      @debug.assert_eq(sut.hit(row=0, column=0), base.hit(row=0, column=0))
      if !br.is_empty() {
        @debug.assert_eq(
          sut.locate(line=br[0].line, offset=br[0].start),
          base.locate(line=br[0].line, offset=br[0].start),
        )
      }
    }
  }
  for sut in [sut1, sut2] {
    let (keep_anchor, keep_rows) = (sut.anchor(), sut.rows())
    assert_false(sut.seek_row(total))
    assert_false(sut.seek_row(-1L))
    @debug.assert_eq((sut.anchor(), sut.rows()), (keep_anchor, keep_rows))
  }
}

///|
test "sliced indexing differential against full measurement under pressure" {
  let base = @moonreflow.Viewport(
    width=17,
    height=4,
    keep_lines=6,
    cache_lines=64,
  )
  let sut1 = @moonreflow.Viewport(
    width=17,
    height=4,
    keep_lines=6,
    cache_lines=1,
  )
  let sut2 = @moonreflow.Viewport(
    width=17,
    height=4,
    keep_lines=6,
    cache_lines=2,
  )
  let views = [base, sut1, sut2]
  let chunks = [
    "a✈",
    "\u{fe0f}",
    "🇨🇳",
    "🇺🇸",
    "👍🏻",
    "1\u{fe0f}\u{20e3}",
    "👨‍👩‍👧",
    "e\u{301}",
    "\u{1b}\u{301}",
    "\r",
    "\n",
    "x\r\ny",
    "a".repeat(260),
    "中文ab🧩".repeat(12),
    "\tZ",
  ]
  let widths = [1, 2, 17, 5, 1, 2, 8]
  let budgets = [0, -1, 1, 2, 3, 7, 19, 63]
  for v in views {
    v.append("a中b".repeat(360))
    ignore(v.rows())
    v.resize(width=2, height=4)
    ignore(v.rows())
  }
  assert_true(sut2.projected_cells() > 0)
  for v in views {
    v.append("🇨🇳")
  }
  assert_false(step_slice(sut1, 1))
  assert_false(step_slice(sut2, 1))
  @debug.assert_eq(sut2.projected_cells(), 0)
  let mut rng = 0x517cc1b7L
  for step in 0..<384 {
    rng = (rng * 1103515245L + 12345L) & 0x7fffffffL
    let op = (rng / 65536L % 8L).to_int()
    if op <= 2 {
      let text = chunks[(rng / 8L).to_int() % chunks.length()]
      for v in views {
        v.append(text)
      }
    } else if op == 3 {
      let line = match (rng / 8L % 3L).to_int() {
        0 => base.first_line()
        1 => base.first_line() + sut1.measured_lines()
        _ => base.last_line()
      }
      let len = base.source(line).unwrap().length()
      let at = if (rng & 16L) == 0L { 0 } else { len }
      let ins = if (rng & 32L) == 0L { "q" } else { "🧩" }
      for v in views {
        assert_true(v.edit(line~, start=at, end=at, insert=ins))
      }
    } else if op == 4 {
      let w = widths[(rng / 8L).to_int() % widths.length()]
      let h = 1 + (rng / 64L % 5L).to_int()
      for v in views {
        v.resize(width=w, height=h)
      }
    } else if op == 5 {
      ignore(step_slice(sut1, budgets[(rng / 8L).to_int() % budgets.length()]))
      ignore(step_slice(sut2, budgets[(rng / 16L).to_int() % budgets.length()]))
    } else if op == 6 {
      let b = (rng / 8L % 3L).to_int()
      ignore(sut1.measure(budget=b))
      ignore(sut2.measure(budget=b))
    } else {
      let d = (rng / 8L % 5L).to_int() - 2
      for v in views {
        v.scroll(d)
      }
    }
    if sut1.measured_lines() > 0 &&
      base.measure(budget=base.last_line() - base.first_line() + 1) {
      let p = sut1.first_line() + sut1.measured_lines() - 1
      @debug.assert_eq(
        sut1.row_number(line=p, offset=0),
        base.row_number(line=p, offset=0),
      )
    }
    if step % 6 == 5 {
      assert_true(base.measure(budget=16))
      finish_slice(sut1, if step % 12 == 5 { 1 } else { 3 })
      finish_slice(sut2, 2)
      check_ready(sut1, sut2, base)
      for v in views {
        v.follow()
      }
    }
  }
  assert_true(base.first_line() > 6)
}
