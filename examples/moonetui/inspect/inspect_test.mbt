///|
fn visible_text(w : &@widget.Widget, size : @geom.Size) -> String {
  let out = StringBuilder()
  for row in 0..<size.height {
    out.write_string(w.render_line(row, size).text())
  }
  out.to_string()
}

///|
fn press(
  w : &@widget.Widget,
  ctx : @widget.Ctx,
  code : @event.KeyCode,
) -> Unit raise {
  assert_true(w.handle(ctx, Key(@event.Key::of(code))))
}

///|
test "read a clipped record, scroll back to the tail, then return to the same list" {
  let screen = @logs.Screen::new()
  let w : &@widget.Widget = @inspect.InspectLog::new(screen)
  let size = @geom.Size::new(36, 10)
  let ctx = @widget.Ctx::new(1, size, focused=true)
  let before = visible_text(w, size)
  assert_true(before.contains("job 8412"))
  assert_false(before.contains("sent in 240ms"))
  press(w, ctx, Enter)
  let expanded = visible_text(w, size)
  assert_true(expanded.contains("> 200 18:06:38 INFO job 8412 sent in 240ms"))
  press(w, ctx, Up)
  assert_true(visible_text(w, size) != expanded)
  press(w, ctx, Down)
  @debug.assert_eq(visible_text(w, size), expanded)
  assert_true(
    visible_text(w, @geom.Size::new(18, 10)).contains("job 8412 sent in 240ms"),
  )
  press(w, ctx, Escape)
  @debug.assert_eq(visible_text(w, size), before)
}

///|
test "keep the filter and selected match across reading, navigation and resize" {
  let screen = @logs.Screen::new()
  let w : &@widget.Widget = @inspect.InspectLog::new(screen)
  let size = @geom.Size::new(36, 10)
  let ctx = @widget.Ctx::new(1, size, focused=true)
  for ch in "/8412" {
    press(w, ctx, Char(ch.to_int()))
  }
  assert_true(w.caret(@geom.Size::new(80, 10)) is Some(_))
  press(w, ctx, Enter)
  press(w, ctx, PageUp)
  let selected = screen.tail.lines[screen.tail.visible()[screen.tail.cursor]]
  let before = visible_text(w, size)
  press(w, ctx, Enter)
  let expanded = visible_text(w, @geom.Size::new(20, 10))
  assert_true(
    expanded.contains(
      "> \{selected.number} \{selected.at} INFO job 8412 sent in 240ms",
    ),
  )
  assert_false(expanded.contains("job 8414"))
  press(w, ctx, End)
  assert_true(visible_text(w, size).contains("200 18:06:38"))
  press(w, ctx, Enter)
  @debug.assert_eq(visible_text(w, size), before)
  @debug.assert_eq(screen.tail.query, "8412")
}

///|
test "Enter on an empty result stays with the host" {
  let screen = @logs.Screen::new()
  let w : &@widget.Widget = @inspect.InspectLog::new(screen)
  let ctx = @widget.Ctx::new(1, @geom.Size::new(36, 10), focused=true)
  for ch in "/zzz" {
    press(w, ctx, Char(ch.to_int()))
  }
  press(w, ctx, Enter)
  assert_false(w.handle(ctx, Key(@event.Key::of(Enter))))
  assert_false(w.handle(ctx, Key(@event.Key::of(Char(99)))))
}

///|
test "c opens original neighbors for one duplicate, then restores filtered selection" {
  let screen = @logs.Screen::new()
  let w : &@widget.Widget = @inspect.InspectLog::new(screen)
  let size = @geom.Size::new(80, 24)
  let ctx = @widget.Ctx::new(1, size, focused=true)
  for ch in "/8412" {
    press(w, ctx, Char(ch.to_int()))
  }
  press(w, ctx, Enter)
  press(w, ctx, PageUp)
  let cursor = screen.tail.cursor
  let idx = screen.tail.visible()[cursor]
  let selected = screen.tail.lines[idx]
  let before = visible_text(w, size)
  press(w, ctx, Char(99))
  let expanded = visible_text(w, size)
  assert_true(expanded.contains("job 8414"))
  let marker = "> \{selected.number} \{selected.at}"
  assert_true(expanded.contains(marker))
  assert_true(visible_text(w, @geom.Size::new(18, 10)).contains(marker))
  press(w, ctx, Home)
  let all = visible_text(w, size)
  for i in (idx - 11)..<(idx + 12) {
    let line = screen.tail.lines[i]
    @debug.assert_eq(
      all.contains(" \{line.number} \{line.at} "),
      i >= idx - 10 && i <= idx + 10,
    )
  }
  press(w, ctx, End)
  press(w, ctx, Escape)
  @debug.assert_eq(screen.tail.cursor, cursor)
  @debug.assert_eq(screen.tail.query, "8412")
  @debug.assert_eq(visible_text(w, size), before)
}

///|
test "c respects file edges and is ordinary text when typing" {
  let screen = @logs.Screen::new()
  let w : &@widget.Widget = @inspect.InspectLog::new(screen)
  let size = @geom.Size::new(80, 16)
  let ctx = @widget.Ctx::new(1, size, focused=true)
  let edges : Array[@event.KeyCode] = [Home, End]
  for key in edges {
    press(w, ctx, key)
    press(w, ctx, Char(99))
    let selected = if key is Home { 1 } else { 200 }
    assert_true(visible_text(w, size).contains("> \{selected} "))
    press(w, ctx, Home)
    let records = visible_text(w, size)
    if key is Home {
      assert_true(records.contains(" 11 18:00:20 "))
      assert_false(records.contains(" 12 18:00:22 "))
    } else {
      assert_true(records.contains(" 190 18:06:18 "))
      assert_false(records.contains(" 189 18:06:16 "))
    }
    press(w, ctx, Enter)
  }
  for ch in "/cache" {
    press(w, ctx, Char(ch.to_int()))
  }
  @debug.assert_eq(screen.tail.query, "cache")
  assert_true(w.caret(size) is Some(_))
}
