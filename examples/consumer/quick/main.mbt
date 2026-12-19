///|
fn main {
  let history = @flow.Viewport(width=12, height=4, keep_lines=100)
  history.append("编译完成\nA-123 检查失败")
  guard history.find("检查") is Some(pos) else { abort("missing text") }
  if !history.pin(line=pos.line, offset=pos.start, at=1) {
    abort("cannot pin")
  }
  history.append("\n追加一条记录")
  history.resize(width=6, height=4)
  for row in history.rows() {
    println(row.text)
  }
}
