///|
test "map each half of an emoji, a tab, a control and a combining cell back to visible source" {
  for width in [1, 2, 3, 7, 17] {
    let v = @moonreflow.Viewport(width~, height=15, tab_stop=4)
    v.append("a\t👩🏽‍💻e\u{301}\u{1b}\n日本語\n.")
    let rows = v.rows()
    for y in 0..<rows.length() {
      let r = rows[y]
      for col in 0..<r.columns {
        let a = v.hit(row=y, column=col).unwrap()
        let box = v.locate(line=a.line, offset=a.offset).unwrap()
        @debug.assert_eq(box.row, y)
        @debug.assert_eq(box.start, a.offset)
        @debug.assert_eq(
          box.column <= col && col < box.column + box.columns,
          true,
        )
        for x in box.start..<box.end {
          @debug.assert_eq(v.locate(line=a.line, offset=x), Some(box))
        }
      }
    }
  }
}

///|
test "only a visible source unit has screen coordinates, including a zero-width one" {
  let v = @moonreflow.Viewport(width=3, height=1)
  v.append("x\n\u{200b}台\n")
  @debug.assert_eq(v.locate(line=1, offset=1), None)
  ignore(v.pin(line=1))
  @debug.assert_eq(v.locate(line=1, offset=0).unwrap().columns, 0)
  @debug.assert_eq(v.locate(line=1, offset=1).unwrap().columns, 2)
  @debug.assert_eq(v.locate(line=1, offset=2), None)
  @debug.assert_eq(v.locate(line=2, offset=0), None)
  @debug.assert_eq(v.locate(line=-1, offset=0), None)
}

///|
test "safe display offsets survive tabs, replacement and UTF-16 expansion" {
  let v = @moonreflow.Viewport(width=16, height=2, tab_stop=4)
  v.append("A\t\u{1b}📎e\u{301}")
  let box = v.locate(line=0, offset=4).unwrap()
  let row = v.rows()[box.row]
  @debug.assert_eq(box.column, 5)
  @debug.assert_eq(row.text[box.text_start:box.text_end].to_owned(), "📎")
  @debug.assert_eq((box.start, box.end), (3, 5))
}
