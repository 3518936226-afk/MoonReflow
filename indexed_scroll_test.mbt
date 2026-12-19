///|
fn assert_same_view(
  indexed : @moonreflow.Viewport,
  plain : @moonreflow.Viewport,
) -> Unit raise {
  @debug.assert_eq(indexed.is_following(), plain.is_following())
  @debug.assert_eq(indexed.was_evicted(), plain.was_evicted())
  @debug.assert_eq(indexed.anchor(), plain.anchor())
  @debug.assert_eq(indexed.rows(), plain.rows())
}

///|
fn apply_scroll_both(
  indexed : @moonreflow.Viewport,
  plain : @moonreflow.Viewport,
  delta : Int32,
) -> Unit raise {
  indexed.scroll(delta)
  plain.scroll(delta)
  assert_same_view(indexed, plain)
}

///|
test "indexed scroll avoids scanning intermediate lines across Fenwick pages" {
  let v = @moonreflow.Viewport(
    width=4,
    height=3,
    keep_lines=1000,
    cache_lines=2,
  )
  let plain = @moonreflow.Viewport(
    width=4,
    height=3,
    keep_lines=1000,
    cache_lines=2,
  )
  let buf = StringBuilder()
  for i in 0..<600 {
    if i % 17 == 0 {
      buf.write_char('\n')
    } else {
      buf.write_string("abcdefgh\n")
    }
  }
  buf.write_string("tail012345")
  let text = buf.to_string()
  v.append(text)
  plain.append(text)
  assert_true(v.measure(budget=600))
  assert_true(v.total_rows() is Some(_))
  let (_, b0) = v.work()
  v.scroll(-900)
  let (_, b1) = v.work()
  assert_true(b1 - b0 <= 2L)
  plain.scroll(-900)
  assert_same_view(v, plain)
  let (_, b2) = v.work()
  v.scroll(500)
  let (_, b3) = v.work()
  assert_true(b3 - b2 <= 3L)
  plain.scroll(500)
  assert_same_view(v, plain)
  let (_, b4) = v.work()
  v.scroll(-2147483648)
  let (_, b5) = v.work()
  assert_true(b5 - b4 <= 2L)
  plain.scroll(-2147483648)
  assert_same_view(v, plain)
  @debug.assert_eq(
    v.anchor().map(a => (a.line, a.offset, a.at)),
    Some((0, 0, 0)),
  )
  let (_, b6) = v.work()
  v.scroll(2147483647)
  let (_, b7) = v.work()
  assert_true(b7 - b6 <= 2L)
  plain.scroll(2147483647)
  assert_same_view(v, plain)
  assert_true(v.is_following())
}

///|
test "indexed scroll matches unindexed with at anchors, empty lines, clamping, and follow" {
  let indexed = @moonreflow.Viewport(width=3, height=4)
  let plain = @moonreflow.Viewport(width=3, height=4)
  let text = "012345\n\n你a\nabcdefg\n\n"
  indexed.append(text)
  plain.append(text)
  assert_true(indexed.measure(budget=10))
  // Pin at top with nonzero `at`; negative no-op must preserve original anchor.
  assert_true(indexed.pin(line=0, offset=2, at=3))
  assert_true(plain.pin(line=0, offset=2, at=3))
  apply_scroll_both(indexed, plain, -1)
  apply_scroll_both(indexed, plain, -10)
  apply_scroll_both(indexed, plain, 0)
  @debug.assert_eq(
    indexed.anchor().map(a => (a.line, a.offset, a.at)),
    Some((0, 2, 3)),
  )
  // Sweep deltas from interior anchors with varying `at`, including empty active line.
  let deltas = [-100, -5, -2, -1, 0, 1, 2, 5, 100]
  let anchors = [
    (0, 4, 2),
    (1, 0, 2),
    (2, 1, 10),
    (3, 6, 3),
    (4, 0, 1),
    (5, 0, 2),
  ]
  for a in anchors {
    let (line, offset, at) = a
    for d in deltas {
      assert_true(indexed.pin(line~, offset~, at~))
      assert_true(plain.pin(line~, offset~, at~))
      apply_scroll_both(indexed, plain, d)
    }
  }
  // Extend the active tail into multiple rows and verify tail/follow transitions.
  indexed.append("tail01234567")
  plain.append("tail01234567")
  assert_true(indexed.total_rows() is Some(_))
  assert_true(indexed.pin(line=5, offset=10, at=0))
  assert_true(plain.pin(line=5, offset=10, at=0))
  apply_scroll_both(indexed, plain, 1)
  assert_true(indexed.is_following())
  apply_scroll_both(indexed, plain, 5)
  assert_true(indexed.is_following())
  apply_scroll_both(indexed, plain, -2)
  apply_scroll_both(indexed, plain, -100)
  apply_scroll_both(indexed, plain, 100)
  assert_true(indexed.is_following())
}

///|
test "indexed scroll handles short views, eviction preservation, and extreme deltas" {
  // Short transcript where total rows <= height: negative scroll stays following.
  let s_idx = @moonreflow.Viewport(width=4, height=5)
  let s_raw = @moonreflow.Viewport(width=4, height=5)
  s_idx.append("ab\n\ncd")
  s_raw.append("ab\n\ncd")
  assert_true(s_idx.measure(budget=5))
  apply_scroll_both(s_idx, s_raw, -1)
  apply_scroll_both(s_idx, s_raw, -2147483648)
  assert_true(s_idx.is_following())
  assert_true(s_idx.pin(line=0, offset=0, at=2))
  assert_true(s_raw.pin(line=0, offset=0, at=2))
  apply_scroll_both(s_idx, s_raw, -2147483648)
  @debug.assert_eq(
    s_idx.anchor().map(a => (a.line, a.offset, a.at)),
    Some((0, 0, 2)),
  )
  apply_scroll_both(s_idx, s_raw, 1)
  assert_true(s_idx.is_following())
  // Evicted anchor stays evicted on negative/zero no-op and clears on real move.
  let e_idx = @moonreflow.Viewport(width=3, height=3, keep_lines=6)
  let e_raw = @moonreflow.Viewport(width=3, height=3, keep_lines=6)
  let seed = "a0\na1\n\na34567\na4\na5678"
  e_idx.append(seed)
  e_raw.append(seed)
  assert_true(e_idx.measure(budget=6))
  assert_true(e_idx.pin(line=0, offset=1, at=1))
  assert_true(e_raw.pin(line=0, offset=1, at=1))
  e_idx.append("\nend012345")
  e_raw.append("\nend012345")
  assert_true(e_idx.measure(budget=2))
  assert_true(e_idx.was_evicted())
  assert_true(e_raw.was_evicted())
  let before_scroll = e_idx.revision()
  apply_scroll_both(e_idx, e_raw, 0)
  apply_scroll_both(e_idx, e_raw, -1)
  apply_scroll_both(e_idx, e_raw, -2147483648)
  assert_true(e_idx.was_evicted())
  @debug.assert_eq(e_idx.revision(), before_scroll)
  apply_scroll_both(e_idx, e_raw, 1)
  assert_true(e_idx.revision() != before_scroll)
  assert_false(e_idx.was_evicted())
  apply_scroll_both(e_idx, e_raw, -2147483647)
  assert_false(e_idx.was_evicted())
  apply_scroll_both(e_idx, e_raw, 2147483647)
  assert_true(e_idx.is_following())
  assert_false(e_idx.was_evicted())
}

///|
test "indexed scroll matches unindexed across ring seam over 128-line page boundary" {
  let indexed = @moonreflow.Viewport(width=3, height=4, keep_lines=140)
  let plain = @moonreflow.Viewport(width=3, height=4, keep_lines=140)
  for i in 0..<210 {
    let chunk = if i % 11 == 0 { "\n" } else { "x".repeat(i % 7 + 1) + "\n" }
    indexed.append(chunk)
    plain.append(chunk)
    assert_true(indexed.measure(budget=1))
  }
  indexed.append("final0123")
  plain.append("final0123")
  assert_true(indexed.total_rows() is Some(_))
  let steps = [
    -1, -20, -120, -150, 0, 5, 130, 140, -300, 2147483647, -2147483648,
  ]
  for d in steps {
    apply_scroll_both(indexed, plain, d)
  }
  // Pin on the oldest retained line and sweep across the wrapped ring.
  let first = indexed.first_line()
  assert_true(indexed.pin(line=first, offset=0, at=2))
  assert_true(plain.pin(line=first, offset=0, at=2))
  apply_scroll_both(indexed, plain, -1)
  apply_scroll_both(indexed, plain, 180)
  apply_scroll_both(indexed, plain, -90)
  apply_scroll_both(indexed, plain, 2000)
  assert_true(indexed.is_following())
}

///|
test "scroll falls back when directory is not ready and handles single-line retention" {
  let indexed = @moonreflow.Viewport(width=3, height=2)
  let plain = @moonreflow.Viewport(width=3, height=2)
  indexed.append("012345\nabc\n\nxyz0123")
  plain.append("012345\nabc\n\nxyz0123")
  // Unmeasured fallback.
  apply_scroll_both(indexed, plain, -2)
  // Partially measured fallback.
  assert_false(indexed.measure(budget=1))
  @debug.assert_eq(indexed.total_rows(), None)
  apply_scroll_both(indexed, plain, -2)
  apply_scroll_both(indexed, plain, 3)
  // Ready, then invalidated by width change, then re-ready.
  assert_true(indexed.measure(budget=10))
  indexed.resize(width=2, height=3)
  plain.resize(width=2, height=3)
  @debug.assert_eq(indexed.total_rows(), None)
  apply_scroll_both(indexed, plain, -4)
  assert_true(indexed.measure(budget=10))
  apply_scroll_both(indexed, plain, 2)
  apply_scroll_both(indexed, plain, -2147483648)
  apply_scroll_both(indexed, plain, 2147483647)
  // Single retained line with ready empty directory.
  let one_idx = @moonreflow.Viewport(width=3, height=2, keep_lines=1)
  let one_raw = @moonreflow.Viewport(width=3, height=2, keep_lines=1)
  one_idx.append("a\n01234567")
  one_raw.append("a\n01234567")
  assert_true(one_idx.measure(budget=0))
  @debug.assert_eq(one_idx.total_rows(), Some(3L))
  apply_scroll_both(one_idx, one_raw, -1)
  apply_scroll_both(one_idx, one_raw, -2147483648)
  apply_scroll_both(one_idx, one_raw, 1)
  apply_scroll_both(one_idx, one_raw, -2147483648)
  apply_scroll_both(one_idx, one_raw, 2147483647)
  assert_true(one_idx.is_following())
}
