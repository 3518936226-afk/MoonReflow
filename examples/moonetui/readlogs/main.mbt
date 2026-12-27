///|
extern "js" fn interactive() -> Bool =
  #| () => Boolean(process.stdin.isTTY && process.stdout.isTTY)

///|
fn main raise {
  if !interactive() {
    println("Open this example in an interactive terminal: node ReadLogs.cjs")
    return
  }
  let screen = @logs.Screen::new()
  let help = @theme.line(w => {
    @theme.keys(
      [("Enter", "read/back"), ("c", "context"), ("q", "quit")],
      width=w,
    )
  })
  let root = @app.column(0, [
    @app.leaf(
      1,
      @inspect.InspectLog::new(screen),
      box=@layout.Box::new(extent=Frac(1)),
    ),
    @app.leaf(2, help, box=@layout.Box::new(extent=Cells(1))),
  ])
  let ui = @app.App::new(@node.NodeTty::new(), root, sheet=@logs.sheet(), quit=[
    @app.ctrl_c, @app.esc, @app.q,
  ])
  ui.start()
  @node.pump(16, () => {
    let more = try! ui.step()
    if !more {
      try! ui.stop()
    }
    more
  })
}
