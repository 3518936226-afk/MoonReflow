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
fn InspectLog::open(self : InspectLog, size : @geom.Size) -> Bool {
  let visible = self.tail.visible()
  if visible.is_empty() {
    return false
  }
  let view = @flow.Viewport(width=size.width, height=size.height)
  for i, idx in visible {
    let line = self.tail.lines[idx]
    if i > 0 {
      view.append("\n")
    }
    let mark = if i == self.tail.cursor { ">" } else { " " }
    let level = match line.level {
      Info => "INFO"
      Warn => "WARN"
      Error => "ERROR"
    }
    view.append("\{mark} \{line.number} \{line.at} \{level} \{line.text}")
  }
  // The last record follows the end, including its wrapped continuation.
  // For older records keep tail context if they are already in the frame.
  let line = self.tail.cursor
  if line != view.last_line() {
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
      (None, Enter) if !self.tail.typing =>
        if !self.open(ctx.size) {
          return false
        }
      _ => return self.active().handle(ctx, msg)
    }
    ctx.repaint()
    return true
  }
  self.active().handle(ctx, msg)
}
