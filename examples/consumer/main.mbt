///|
/// A consumer depends only on the packaged public interfaces. Each
/// read checks an observable invariant before printing a transcript.
fn main {
  let d = @stream.Decoder()
  let v = @flow.Viewport(width=8, height=3, keep_lines=4096)
  for chunk in [b"start\r", b"\nABC\xe4", b"\xb8\xad-Z\r\nrow 2"] {
    if d.append_to(v, chunk, max_line_units=256) is Err(_) {
      abort("UTF-8 input rejected")
    }
  }
  if d.finish() is Err(_) {
    abort("incomplete input")
  }
  guard v.find("中-Z") is Some(hit) else { abort("missing match") }
  if !v.pin(line=hit.line, offset=hit.start, at=1) {
    abort("cannot pin")
  }
  let before = v.rows()
  println(before[1].text)
  v.append("\nrow 3\nrow 4")
  let held = @flow.diff(before, v.rows())
  if held.updates.length() != 0 {
    abort("reader moved")
  }
  println("held updates=\{held.updates.length()}")
  v.resize(width=4, height=3)
  guard v.locate(line=hit.line, offset=hit.start) is Some(box) else {
    abort("invisible")
  }
  if box.row != 1 || box.columns != 2 {
    abort("lost the selected cluster")
  }
  println(v.rows()[box.row].text)
  v.follow()
  while !v.measure(budget=2) {
    // A host may return to its event loop here.
  }
  let rank = v.row_number(line=hit.line, offset=hit.start).unwrap()
  if !v.seek_row(rank) || v.rows()[0].text != "中-Z" {
    abort("seek")
  }
  println("rank=\{rank}, total=\{v.total_rows().unwrap()}")
  let r = @ansi.Reader()
  let log = @flow.Viewport(width=6, height=2)
  for chunk in [b"CI \x1b[3", b"1m\xe9\x94"] {
    if r.push_to(log, chunk, max_line_units=16) is Err(_) {
      abort("CI prefix rejected")
    }
  }
  let pos = r.position()
  let rev = log.revision()
  let snap = log.styled_rows()
  let tail = b"\x99#4\x1b[0m:ok"
  guard r.push_to(log, tail, max_line_units=6) is Err(@stream.Rejected(_)) else {
    abort("expected max_line_units rejection")
  }
  if r.position() != pos || log.revision() != rev || log.styled_rows() != snap {
    abort("rejection mutated state")
  }
  if r.push_to(log, tail, max_line_units=16) is Err(_) {
    abort("retry failed")
  }
  if r.finish_to(log, max_line_units=16) is Err(_) {
    abort("incomplete log")
  }
  if r.position() <= pos {
    abort("reader did not advance")
  }
  let painted = log.styled_rows()
  if painted.length() != 2 ||
    painted[0].row.text != "CI 错#" ||
    painted[1].row.text != "4:ok" {
    abort("wrong wrapped text")
  }
  guard @ansi.palette(fg=1) is Some(red) else { abort("missing red") }
  let plain = @ansi.default_style()
  if painted[0].spans.length() != 2 ||
    painted[1].spans.length() != 2 ||
    @ansi.style_of(painted[0].spans[0].style) != Some(plain) ||
    @ansi.style_of(painted[0].spans[1].style) != Some(red) ||
    @ansi.style_of(painted[1].spans[0].style) != Some(red) ||
    @ansi.style_of(painted[1].spans[1].style) != Some(plain) {
    abort("wrong colors across wrap")
  }
  println(painted[0].row.text + " / " + painted[1].row.text)
  let first = log.hit(row=0, column=4).unwrap()
  let last = log.hit(row=1, column=3).unwrap()
  log.resize(width=3, height=1)
  if log.selected_text(last, first) != Some("错#4:ok") {
    abort("selection must exclude SGR and visual line breaks")
  }
  println(
    "row0 cols=\{painted[0].row.columns}, units=\{painted[0].row.end - painted[0].row.start}",
  )
}
