///|
/// A consumer depends only on the packaged public interfaces. Each
/// read checks an observable invariant before printing a transcript.
fn main {
  let d = @stream.Decoder()
  let v = @flow.Viewport(width=8, height=3, keep_lines=4096)
  for chunk in [b"start\r",b"\nABC\xe4",b"\xb8\xad-Z\r\nrow 2"] {
    if d.append_to(v, chunk, max_line_units=256) is Err(_) {
      abort("UTF-8 input rejected")
    }
  }
  if d.finish() is Err(_) { abort("incomplete input") }
  guard v.find("中-Z") is Some(hit) else { abort("missing match") }
  if !v.pin(line=hit.line,offset=hit.start,at=1) { abort("cannot pin") }
  let before = v.rows()
  println(before[1].text)
  v.append("\nrow 3\nrow 4")
  let held = @flow.diff(before,v.rows())
  if held.updates.length()!=0 { abort("reader moved") }
  println("held updates=\{held.updates.length()}")
  v.resize(width=4,height=3)
  guard v.locate(line=hit.line,offset=hit.start) is Some(box) else { abort("invisible") }
  if box.row!=1 || box.columns!=2 { abort("lost the selected cluster") }
  println(v.rows()[box.row].text)
  v.follow()
  while !v.measure(budget=2) {
    // A host may return to its event loop here.
  }
  let rank = v.row_number(line=hit.line,offset=hit.start).unwrap()
  if !v.seek_row(rank) || v.rows()[0].text!="中-Z" { abort("seek") }
  println("rank=\{rank}, total=\{v.total_rows().unwrap()}")
  let p = @ansi.Parser()
  let log = @flow.Viewport(width=6, height=2)
  for chunk in ["ok \u{1b}[3","1m你a","b\u{1b}[0m!"] {
    for f in p.feed(chunk) {
      if !log.try_append(f.text,style=f.style.id()) { abort("limit") }
    }
  }
  if !p.finish().is_empty() { abort("truncated escape") }
  let painted = log.styled_rows()
  if painted[0].spans[1].style != 2 || painted[1].spans[0].style != 2 ||
    painted[1].spans[1].style != 0 { abort("wrong colors across wrap") }
  println(painted[0].row.text+" / "+painted[1].row.text)
}
