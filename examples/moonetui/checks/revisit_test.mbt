///|
/// Two compiler diagnostics share a file position (compile.txt, lines 30 & 37).
/// Keep the first source address even when the later one has identical text.
test "return to the same inline diagnostic after append, resize and paging" {
  let source = "     ╭─[ .\\logreader\\logreader_test.mbt:136:24 ]"
  let v = @flow.Viewport(width=80, height=5)
  let log = @adapter.ReflowLog::new(v)
  let widget : &@widget.Widget = log
  v.append("Error: [4036]\n" + source + "\n")
  guard v.find("136:24") is Some(first) else { abort("missing diagnostic") }
  @debug.assert_eq((first.line, first.start), (1, 40))
  assert_true(v.pin(line=first.line, offset=first.start))
  v.append("a\nb\nc\nd\ne\nError: [4033]\n" + source + "\n")
  v.append("tail\n".repeat(12))
  for width in [80, 36, 20, 80] {
    let size = @geom.Size::new(width, 5)
    let ctx = @widget.Ctx::new(1, size, focused=true)
    let row = widget.render_line(0, size).text()
    let col = 40 % width
    @debug.assert_eq(row[col:col + 6].to_owned(), "136:24")
    guard v.hit(row=0, column=col) is Some(hit) else { abort("lost hit") }
    @debug.assert_eq((hit.line, hit.offset), (first.line, first.start))
    assert_true(widget.handle(ctx, Key(@event.Key::of(PageDown))))
    ignore(widget.render_line(0, size))
    assert_true(v.locate(line=first.line, offset=first.start) is None)
    assert_true(widget.handle(ctx, Key(@event.Key::of(PageUp))))
    ignore(widget.render_line(0, size))
    guard v.hit(row=0, column=col) is Some(back) else { abort("lost return") }
    @debug.assert_eq((back.line, back.offset), (first.line, first.start))
    assert_true(v.pin(line=first.line, offset=first.start))
  }
}
