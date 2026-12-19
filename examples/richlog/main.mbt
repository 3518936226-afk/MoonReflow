///|
/// This reference program uses MoonetUI alone. Check the stored strips as
/// well as the visible rows to distinguish clipping from lost data.
fn observe(log : @widget.RichLog, event : String, width : Int32) -> Unit {
  let widget : &@widget.Widget = log
  let size = @geom.Size::new(width, 3)
  let rows = Array::makei(3, i => widget.render_line(i, size).text())
  let record : Json = {
    "event": Json(event),
    "width": Json(width),
    "strips": Json(log.line_count()),
    "rows": Json::array(rows.map(s => Json(s))),
  }
  println(record.stringify())
}

///|
fn main {
  let source = "abcdefghijkl"
  let log = @widget.RichLog::new(min_width=1, wrap=true)
  log.write(source, width=12)
  observe(log, "write-wide", 12)
  observe(log, "shrink", 4)
  observe(log, "restore", 12)
  log.clear()
  log.write(source, width=4)
  observe(log, "rewrite-narrow", 4)
  observe(log, "expand", 12)
  log.clear()
  log.write(source, width=12)
  observe(log, "rewrite-wide", 12)
}
