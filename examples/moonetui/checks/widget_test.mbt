///|
test "out-of-order rows are resized once and a caller cannot mutate the next render" {
  let v = @flow.Viewport(width=7, height=1)
  v.append("abcdefghi")
  let mut calls = 0
  let w : &@widget.Widget = @adapter.ReflowLog::new(v, palette=_ => {
    calls += 1
    @style.default
  })
  let size = @geom.Size::new(4, 4)
  let last = w.render_line(2, size)
  @debug.assert_eq(last.text(), "i   ")
  @debug.assert_eq(w.render_line(3, size).text(), "    ")
  let row = w.render_line(0, size)
  row.segs.clear()
  @debug.assert_eq(w.render_line(0, size).text(), "abcd")
  @debug.assert_eq(w.render_line(1, size).text(), "efgh")
  @debug.assert_eq(calls, 3)
  assert_true(v.measure(budget=1))
  @debug.assert_eq(w.render_line(0, size).text(), "abcd")
  @debug.assert_eq(calls, 3)
  v.resize(width=2, height=7)
  @debug.assert_eq(w.render_line(0, size).text(), "abcd")
  @debug.assert_eq(calls, 6)
}

///|
test "zero sizes and off-screen rows do not allocate a full-history index" {
  let v = @flow.Viewport(width=12, height=2)
  v.append("中123\n".repeat(5000))
  let w : &@widget.Widget = @adapter.ReflowLog::new(v)
  let size = @geom.Size::new(5, 2)
  @debug.assert_eq(w.hint(size), size)
  @debug.assert_eq(w.render_line(-1, size).cells, 0)
  @debug.assert_eq(w.render_line(2, size).cells, 0)
  @debug.assert_eq(w.render_line(0, @geom.Size::new(0, 1)).cells, 0)
  @debug.assert_eq(v.work(), (0L, 0L))
  @debug.assert_eq(w.render_line(0, size).text(), "中123")
  assert_true(v.total_rows() is None)
  assert_true(v.work().1 <= 2L)
}

///|
test "tab expansion and indexed bold foreground use actual painted spans" {
  let v = @flow.Viewport(width=12, height=2, tab_stop=4)
  let r = @ansi.Reader()
  @debug.assert_eq(r.append_to(v, "a\t\u{1b}[1;38;5;216m你\u{1b}[0m!"), Ok(()))
  let log = @adapter.ReflowLog::new(v)
  let w : &@widget.Widget = log
  let row = w.render_line(0, @geom.Size::new(7, 2))
  @debug.assert_eq(row.text(), "a   你!")
  @debug.assert_eq(row.segs[1].style.fg, @style.Colour::Ansi256(216))
  assert_true(row.segs[1].style.attrs.bold)
  @debug.assert_eq(row.segs[1].cells, 2)
  @debug.assert_eq(log.fallback_spans(), 0)
}

///|
test "palette changes need no source edit and do not poison prior frames" {
  let v = @flow.Viewport(width=2, height=1)
  v.append("aa")
  let mut theme = @style.Style::new(fg=@style.red)
  let log = @adapter.ReflowLog::new(v, palette=_ => theme)
  let w : &@widget.Widget = log
  let size = @geom.Size::new(2, 1)
  let red = w.render_line(0, size)
  theme = @style.Style::new(fg=@style.green)
  log.invalidate()
  @debug.assert_eq(w.render_line(0, size).segs[0].style.fg, @style.green)
  @debug.assert_eq(red.segs[0].style.fg, @style.red)
}

///|
test "ambiguous width disagreement replaces just the conflicting cluster" {
  let v = @flow.Viewport(width=4, height=1, ambiguous_wide=true)
  v.append("a·b")
  let log = @adapter.ReflowLog::new(v)
  let w : &@widget.Widget = log
  let row = w.render_line(0, @geom.Size::new(4, 1))
  @debug.assert_eq(@strip.str_cells("·"), 1)
  @debug.assert_eq(row.text(), "a??b")
  @debug.assert_eq(row.cells, 4)
  @debug.assert_eq(log.fallback_spans(), 1)
  @debug.assert_eq(v.source(0), Some("a·b"))
}

///|
test "keys and wheel move the viewport and leave modified shortcuts to the app" {
  let v = @flow.Viewport(width=5, height=2)
  v.append("a\nb\nc\nd\ne\nf")
  let w : &@widget.Widget = @adapter.ReflowLog::new(v)
  let size = @geom.Size::new(5, 2)
  let ctx = @widget.Ctx::new(7, size, focused=true)
  let idle = @widget.Ctx::new(7, size)
  assert_false(w.handle(idle, Key(@event.Key::of(Up))))
  let mods = @event.Mods::{ ctrl: true, alt: false, shift: false, }
  assert_false(w.handle(ctx, Key(@event.Key::with_mods(Up, mods))))
  assert_true(ctx.asked().is_empty())
  assert_true(w.handle(ctx, Key(@event.Key::of(Home))))
  @debug.assert_eq(w.render_line(0, size).text(), "a    ")
  assert_true(w.handle(ctx, Key(@event.Key::of(Down))))
  @debug.assert_eq(w.render_line(0, size).text(), "b    ")
  assert_true(w.handle(ctx, Key(@event.Key::of(PageDown))))
  @debug.assert_eq(w.render_line(0, size).text(), "c    ")
  assert_true(w.handle(ctx, Key(@event.Key::of(End))))
  assert_true(v.is_following())
  assert_true(
    w.handle(
      ctx,
      Mouse({ kind: ScrollUp, button: 0, x: 0, y: 0, mods: @event.none, }),
    ),
  )
  @debug.assert_eq(w.render_line(0, size).text(), "b    ")
  assert_true(
    w.handle(
      ctx,
      Mouse({ kind: ScrollDown, button: 0, x: 0, y: 0, mods: @event.none, }),
    ),
  )
  @debug.assert_eq(w.render_line(0, size).text(), "e    ")
  assert_false(ctx.asked().is_empty())
}

///|
test "invalid sizes and ignored inputs preserve viewport state until a valid action arrives" {
  let v = @flow.Viewport(width=5, height=2)
  v.append("a\nb\nc\nd\ne\nf")
  let mut calls = 0
  let w : &@widget.Widget = @adapter.ReflowLog::new(v, palette=_ => {
    calls += 1
    @style.default
  })
  let size = @geom.Size::new(5, 2)
  @debug.assert_eq(w.render_line(0, size).text(), "e    ")
  @debug.assert_eq(w.render_line(1, size).text(), "f    ")
  assert_true(v.is_following())
  let rev = v.revision()
  let rendered_calls = calls
  let tall = @widget.Ctx::new(8, @geom.Size::new(10, 2_000_000), focused=true)
  assert_false(w.handle(tall, Key(@event.Key::of(PageUp))))
  assert_true(tall.asked().is_empty())
  @debug.assert_eq(v.revision(), rev)
  assert_true(v.is_following())
  let wide = @widget.Ctx::new(9, @geom.Size::new(1_048_577, 2), focused=true)
  assert_false(
    w.handle(
      wide,
      Mouse({ kind: ScrollUp, button: 0, x: 0, y: 0, mods: @event.none, }),
    ),
  )
  assert_true(wide.asked().is_empty())
  @debug.assert_eq(v.revision(), rev)
  assert_true(v.is_following())
  let zero = @widget.Ctx::new(10, @geom.Size::new(0, 0), focused=true)
  assert_false(w.handle(zero, Key(@event.Key::of(PageUp))))
  assert_false(
    w.handle(
      zero,
      Mouse({ kind: ScrollUp, button: 0, x: 0, y: 0, mods: @event.none, }),
    ),
  )
  assert_true(zero.asked().is_empty())
  @debug.assert_eq(v.revision(), rev)
  assert_true(v.is_following())
  let next = @geom.Size::new(4, 3)
  let next_ctx = @widget.Ctx::new(11, next, focused=true)
  // Ignored inputs must not sync a new valid size onto the viewport.
  assert_false(w.handle(next_ctx, Key(@event.Key::of(Char('x')))))
  assert_false(
    w.handle(
      next_ctx,
      Mouse({ kind: Move, button: 0, x: 0, y: 0, mods: @event.none, }),
    ),
  )
  assert_true(next_ctx.asked().is_empty())
  @debug.assert_eq(v.revision(), rev)
  assert_true(v.is_following())
  @debug.assert_eq(w.render_line(0, size).text(), "e    ")
  @debug.assert_eq(w.render_line(1, size).text(), "f    ")
  @debug.assert_eq(calls, rendered_calls)
  // A valid action syncs the new size (page = 2 at height 3), moves, and repaints.
  assert_true(w.handle(next_ctx, Key(@event.Key::of(PageUp))))
  assert_false(next_ctx.asked().is_empty())
  assert_true(v.revision() != rev)
  assert_false(v.is_following())
  @debug.assert_eq(w.render_line(0, next).text(), "b   ")
  @debug.assert_eq(w.render_line(1, next).text(), "c   ")
  @debug.assert_eq(w.render_line(2, next).text(), "d   ")
  assert_true(calls > rendered_calls)
}

///|
test "navigation consumes a boundary key without repainting a current frame" {
  let v = @flow.Viewport(width=5, height=2)
  v.append("a\nb\nc")
  let mut calls = 0
  let log = @adapter.ReflowLog::new(v, palette=_ => {
    calls += 1
    @style.default
  })
  let w : &@widget.Widget = log
  let mut size = @geom.Size::new(5, 2)
  fn handle(msg : @widget.Msg, repaint : Bool) -> Unit raise {
    let ctx = @widget.Ctx::new(1, size, focused=true)
    assert_true(w.handle(ctx, msg))
    @debug.assert_eq(!ctx.asked().is_empty(), repaint)
  }
  @debug.assert_eq(w.render_line(0, size).text(), "b    ")
  let cached = calls
  handle(Key(@event.Key::of(Down)), false)
  handle(Key(@event.Key::of(PageDown)), false)
  handle(Key(@event.Key::of(End)), false)
  handle(
    Mouse({ kind: ScrollDown, button: 0, x: 0, y: 0, mods: @event.none, }),
    false,
  )
  ignore(w.render_line(0, size))
  @debug.assert_eq(calls, cached)
  handle(Key(@event.Key::of(Home)), true)
  @debug.assert_eq(w.render_line(0, size).text(), "a    ")
  handle(Key(@event.Key::of(Home)), false)
  handle(Key(@event.Key::of(Up)), false)
  log.invalidate()
  handle(Key(@event.Key::of(Up)), true)
  ignore(w.render_line(0, size))
  v.append("\nd")
  handle(Key(@event.Key::of(Up)), true)
  ignore(w.render_line(0, size))
  size = @geom.Size::new(6, 2)
  handle(Key(@event.Key::of(Up)), true)
}
