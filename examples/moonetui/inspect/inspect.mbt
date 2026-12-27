///|
/// Add a reading mode to the pinned MoonetUI logs example. The original
/// widget keeps ownership of the filter, caret and selected record.
struct InspectLog {
  tail : @logs.Tail
  list : &@widget.Widget
  mut reader : &@widget.Widget?
}

///|
pub fn InspectLog::new(screen : @logs.Screen) -> InspectLog {
  { tail: screen.tail, list: screen.root.find(1).unwrap(), reader: None, }
}

///|
fn InspectLog::open(
  self : InspectLog,
  size : @geom.Size,
  context~ : Bool,
) -> Bool {
  let visible = self.tail.visible()
  if visible.is_empty() {
    return false
  }
  // The cursor indexes the filtered list. Map it back once, even when
  // several records have exactly the same message.
  let selected = visible[self.tail.cursor]
  let (indices, line) = if context {
    let start = (selected - 10).max(0)
    let end = (selected + 11).min(self.tail.lines.length())
    (Array::makei(end - start, i => start + i), selected - start)
  } else {
    (visible, self.tail.cursor)
  }
  let view = @flow.Viewport(width=size.width, height=size.height)
  for i, idx in indices {
    let line = self.tail.lines[idx]
    if i > 0 {
      view.append("\n")
    }
    let mark = if idx == selected { ">" } else { " " }
    let level = match line.level {
      Info => "INFO"
      Warn => "WARN"
      Error => "ERROR"
    }
    view.append("\{mark} \{line.number} \{line.at} \{level} \{line.text}")
  }
  // Center the chosen record in context mode. The filtered snapshot keeps
  // tail-following for the final record and pins earlier selections.
  if context {
    let _ = view.pin(line~, at=size.height / 2)
  } else if line != view.last_line() {
    let at = match view.locate(line~, offset=0) {
      Some(cell) => cell.row
      None => 0
    }
    let _ = view.pin(line~, at~)
  }
  self.reader = Some(@adapter.ReflowLog::new(view))
  true
}

///|
fn InspectLog::active(self : InspectLog) -> &@widget.Widget {
  self.reader.unwrap_or(self.list)
}

///|
pub impl @widget.Widget for InspectLog with fn render_line(self, row, size) {
  self.active().render_line(row, size)
}

///|
pub impl @widget.Widget for InspectLog with fn hint(self, avail) {
  self.active().hint(avail)
}

///|
pub impl @widget.Widget for InspectLog with fn focusable(self) {
  self.active().focusable()
}

///|
pub impl @widget.Widget for InspectLog with fn caret(self, size) {
  self.active().caret(size)
}

///|
pub impl @widget.Widget for InspectLog with fn handle(self, ctx, msg) {
  if msg is Key(key) && ctx.focused && key.mods.is_none() {
    match (self.reader, key.code) {
      (Some(_), Enter | Escape) => self.reader = None
      (None, Enter | Char(99)) if !self.tail.typing =>
        if !self.open(ctx.size, context=key.code is Char(99)) {
          return false
        }
      _ => return self.active().handle(ctx, msg)
    }
    ctx.repaint()
    return true
  }
  self.active().handle(ctx, msg)
}
