///|
/// Drive a real frame loop and expose its output for an external VT replay.
/// Each line of stdout is JSON. No terminal escape is executed by the demo.
struct Run {
  name : String
  tty : @driver.Headless
  ui : @app.App[@driver.Headless]
  screen : @vt.Grid
}

///|
fn start(name : String, w : &@widget.Widget) -> Run raise {
  let tty = @driver.Headless::new(@geom.Size::new(12, 3), tick=20)
  let ui = @app.App::new(tty, @app.leaf(1, w))
  ui.start()
  { name, tty, ui, screen: @vt.Grid::new(12, 3), }
}

///|
fn Run::frame(
  self : Run,
  label : String,
  expected : Array[String],
) -> Unit raise {
  let width = self.tty.size().width
  let output = self.tty.output()
  self.tty.clear_output()
  if width != self.screen.width() {
    self.screen.resize(width, 3)
  }
  self.screen.write(output)
  let actual = self.ui.screen()
  @debug.assert_eq(actual, expected)
  @debug.assert_eq(self.screen.rows(), expected)
  let record : Json = {
    "widget": Json(self.name),
    "event": Json(label),
    "width": Json(width),
    "rows": Json::array(actual.map(s => Json(s))),
    "stream": Json(output),
  }
  println(record.stringify())
}

///|
fn Run::resize(self : Run, width : Int32) -> Unit raise {
  self.tty.set_size(@geom.Size::new(width, 3))
  // MoonetUI settles the measured size on the next poll.
  ignore(self.ui.step())
  ignore(self.ui.step())
}

///|
fn Run::redraw(self : Run) -> Unit raise {
  self.ui.repaint(1)
  ignore(self.ui.step())
}

///|
fn Run::key(self : Run, input : Bytes) -> Unit raise {
  self.tty.push(input)
  ignore(self.ui.step())
}

///|
fn play() -> Unit raise {
  let full = ["abcdefghijkl", "            ", "            "]
  let baseline = @widget.RichLog::new(min_width=1, wrap=true)
  baseline.write("abcdefghijkl", width=12)
  let original = start("RichLog", baseline)
  original.frame("open", full)
  original.resize(4)
  original.frame("narrow", ["abcd", "    ", "    "])
  original.ui.stop()

  // Keep the width comparison free of palette differences. Start a
  // separate application below for the multicolour streaming scenario.
  let plain = @flow.Viewport(width=12, height=3)
  plain.append("abcdefghijkl")
  let control = start("ReflowLog (plain)", @adapter.ReflowLog::new(plain))
  control.frame("open", full)
  control.resize(4)
  control.frame("narrow", ["abcd", "efgh", "ijkl"])
  control.ui.stop()

  let v = @flow.Viewport(width=12, height=3, keep_lines=3)
  let src = @ansi.Reader()
  @debug.assert_eq(src.push_to(v, b"abcdef\x1b[1;3"), Ok(()))
  @debug.assert_eq(src.push_to(v, b"1mgh\x1b[mijkl"), Ok(()))
  @debug.assert_eq(src.finish_to(v), Ok(()))
  let log = @adapter.ReflowLog::new(v)
  let trace = start("ReflowLog", log)
  trace.frame("open", full)
  trace.resize(4)
  let narrow = ["abcd", "efgh", "ijkl"]
  trace.frame("narrow", narrow)
  assert_true(v.pin(line=0, offset=6, at=1))
  v.append("\r\nNEXT\nTAIL")
  trace.redraw()
  trace.frame("pinned append", narrow)
  trace.resize(6)
  let wider = ["abcdef", "ghijkl", "NEXT  "]
  trace.frame("widen", wider)
  @debug.assert_eq(v.locate(line=0, offset=6).unwrap().row, 1)
  assert_true(v.restyle(line=0, start=6, end=8, style=3))
  trace.redraw()
  trace.frame("recolor", wider)
  assert_true(v.edit(line=0, start=0, end=2, insert="QR"))
  trace.redraw()
  trace.frame("edit", ["QRcdef", "ghijkl", "NEXT  "])
  trace.key(b"\x1b[F")
  trace.frame("end", ["ghijkl", "NEXT  ", "TAIL  "])
  trace.key(b"\x1b[5~")
  trace.frame("page up", ["QRcdef", "ghijkl", "NEXT  "])
  v.append("\n中文Z")
  trace.redraw()
  trace.frame("evict", ["NEXT  ", "TAIL  ", "中文Z "])
  assert_true(v.was_evicted())
  @debug.assert_eq(log.fallback_spans(), 0)
  trace.ui.stop()
}

///|
fn main {
  try! play()
}
