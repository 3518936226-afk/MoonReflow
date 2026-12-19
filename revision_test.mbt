///|
test "a cached host can detect every source, style, navigation and size change" {
  let v = @moonreflow.Viewport(width=10, height=1)
  let mut token = v.revision()
  fn changed() -> Unit raise {
    let next = v.revision()
    assert_true(next != token)
    token = next
  }
  v.append("ab\ncd")
  changed()
  ignore(v.rows())
  ignore(v.styled_rows())
  assert_true(v.measure(budget=1))
  assert_true(v.measure_slice(budget=100))
  ignore(v.total_rows())
  v.resize(width=10, height=1)
  assert_false(v.pin(line=10))
  assert_false(v.try_append("cd", max_line_units=2))
  assert_false(v.edit(line=0, start=0, end=10, insert="X"))
  assert_false(v.restyle(line=0, start=0, end=10, style=1))
  @debug.assert_eq(v.revision(), token)
  assert_true(v.pin(line=0))
  changed()
  assert_true(v.edit(line=0, start=0, end=1, insert="e"))
  changed()
  assert_true(v.restyle(line=0, start=0, end=1, style=1))
  changed()
  v.scroll(1)
  changed()
  assert_true(v.seek_row(0L))
  changed()
  v.follow()
  changed()
  v.resize(width=1, height=1)
  changed()
  v.resize(width=1, height=3)
  changed()
  assert_true(
    v.try_append_runs([{ text: "x", style: 3, }, { text: "y", style: 5, }]),
  )
  changed()
  @debug.assert_eq(v.rows().length(), 3)
}

///|
test "repeat pin keeps a frame unless it acknowledges eviction" {
  let v = @moonreflow.Viewport(width=6, height=1, keep_lines=2)
  v.append("a\nb")
  assert_true(v.pin(line=0))
  let first = v.revision()
  assert_true(v.pin(line=0))
  @debug.assert_eq(v.revision(), first)
  v.append("\nc")
  assert_true(v.was_evicted())
  let moved = v.revision()
  assert_false(v.pin(line=0))
  assert_true(v.was_evicted())
  @debug.assert_eq(v.revision(), moved)
  assert_true(v.pin(line=1))
  assert_false(v.was_evicted())
  assert_true(v.revision() != moved)
}
