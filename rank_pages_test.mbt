///|
test "seek and rank invert one another across page and ring seams" {
  for cap in [127, 128, 129, 253, 257, 515, 1057] {
    let v = @moonreflow.Viewport(
      width=9,
      height=1,
      keep_lines=cap,
      cache_lines=4,
    )
    for pass in 0..<6 {
      let count = if pass == 0 { cap - 1 } else { cap / 3 + pass }
      for j in 0..<count {
        v.append("A中b".repeat((j + pass) % 8) + "\n")
      }
      while !v.measure(budget=37) {

      }
      for i in 0..<10 {
        let line = v.first_line() + (pass + 23 * i) % (cap - 1)
        assert_true(v.edit(line~, start=0, end=0, insert="a".repeat(17 - i)))
      }
      let text = Array::makei(cap, i => v.source(v.first_line() + i).unwrap()).join(
        "\n",
      )
      let rows = @moonreflow.wrap(text, width=9)
      @debug.assert_eq(v.total_rows(), Some(rows.length().to_int64()))
      for i, r in rows {
        let n = i.to_int64()
        let line = r.line + v.first_line()
        @debug.assert_eq(v.row_number(line~, offset=r.start), Some(n))
        if i % 7 == 0 || i == rows.length() - 1 {
          assert_true(v.seek_row(n))
          let top = v.rows()[0]
          @debug.assert_eq(
            (top.line, top.start, top.text),
            (line, r.start, r.text),
          )
        }
      }
    }
  }
}
