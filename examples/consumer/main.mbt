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
}
