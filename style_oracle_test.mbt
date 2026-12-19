///|
priv struct OracleRng {
  mut state : Int32
}

///|
fn OracleRng::next(self : OracleRng, limit : Int32) -> Int32 {
  let next = 48271 * (self.state % 44488) - 3399 * (self.state / 44488)
  self.state = if next > 0 { next } else { next + 2147483647 }
  self.state % limit
}

///|
fn OracleRng::range(self : OracleRng, len : Int32) -> (Int32, Int32) {
  let a = self.next(len + 1)
  let b = self.next(len + 1)
  if a <= b {
    (a, b)
  } else {
    (b, a)
  }
}

///|
fn[T] splice_items(
  items : Array[T],
  s : Int32,
  e : Int32,
  ins : Array[T],
) -> Array[T] {
  let out = []
  for i in 0..<s {
    out.push(items[i])
  }
  for x in ins {
    out.push(x)
  }
  for i in e..<items.length() {
    out.push(items[i])
  }
  out
}

///|
fn slice_text(chars : Array[String], s : Int32, e : Int32) -> String {
  let out = StringBuilder(capacity=e - s)
  for i in s..<e {
    out.write_string(chars[i])
  }
  out.to_string()
}

///|
fn rand_chars(rng : OracleRng, n : Int32) -> Array[String] {
  let alphabet = "abcdef0123"
  let out = []
  for _ in 0..<n {
    let k = rng.next(10)
    out.push(alphabet[k:k + 1].to_owned())
  }
  out
}

///|
fn replay_styled(
  old : Array[@moonreflow.StyledRow],
  p : @moonreflow.StyledPatch,
) -> Array[@moonreflow.StyledRow] {
  let next : Array[@moonreflow.StyledRow?] = Array::make(p.length, None)
  for y in 0..<p.length {
    let from = y + p.shift
    if from >= 0 && from < old.length() {
      next[y] = Some(old[from])
    }
  }
  for u in p.updates {
    next[u.0] = Some(u.1)
  }
  next.map(r => r.unwrap())
}

///|
fn check_frame(
  chars : Array[String],
  styles : Array[Int32],
  width : Int32,
  height : Int32,
  frame : Array[@moonreflow.StyledRow],
  plain : Array[@moonreflow.Row],
) -> Unit raise {
  @debug.assert_eq(chars.length(), styles.length())
  @debug.assert_eq(frame.map(r => r.row), plain)
  let len = chars.length()
  let total = if len == 0 { 1 } else { (len + width - 1) / width }
  let first = (total - height).max(0)
  @debug.assert_eq(frame.length(), total - first)
  for y in 0..<frame.length() {
    let sr = frame[y]
    let row = sr.row
    let rs = (first + y) * width
    let re = (rs + width).min(len)
    @debug.assert_eq(
      (row.line, row.start, row.end, row.columns),
      (0, rs, re, re - rs),
    )
    assert_false(row.substituted)
    @debug.assert_eq(row.text, slice_text(chars, rs, re))
    if rs == re {
      @debug.assert_eq(sr.spans.length(), 0)
      continue
    }
    let mut cursor = rs
    let mut last : Int32? = None
    for s in sr.spans {
      @debug.assert_eq(s.start, cursor)
      assert_true(s.end > s.start && s.end <= re && last != Some(s.style))
      let (ts, te) = (s.start - rs, s.end - rs)
      @debug.assert_eq(
        (s.text_start, s.text_end, s.column, s.columns),
        (ts, te, ts, te - ts),
      )
      for i in s.start..<s.end {
        @debug.assert_eq(styles[i], s.style)
        @debug.assert_eq(row.text[i - rs:i - rs + 1].to_owned(), chars[i])
      }
      cursor = s.end
      last = Some(s.style)
    }
    @debug.assert_eq(cursor, re)
  }
}

///|
fn check_diff(
  prev : Array[@moonreflow.StyledRow],
  curr : Array[@moonreflow.StyledRow],
) -> Unit raise {
  @debug.assert_eq(
    replay_styled(prev, @moonreflow.diff_styled(prev, curr)),
    curr,
  )
  let fixed = @moonreflow.diff_styled(prev, curr, allow_shift=false)
  @debug.assert_eq(fixed.shift, 0)
  @debug.assert_eq(replay_styled(prev, fixed), curr)
  @debug.assert_eq(@moonreflow.diff_styled(curr, curr).updates.length(), 0)
}

///|
test "styled oracle matches per-character model across edits, restyles, appends and resize" {
  let rng : OracleRng = { state: 20260201, }
  let palette : Array[Int32] = [0, 1, 2, -3]
  let mut width = 5
  let mut height = 4
  let v = @moonreflow.Viewport(width~, height~)
  let mut chars : Array[String] = []
  let mut styles : Array[Int32] = []
  let mut prev = v.styled_rows()
  check_frame(chars, styles, width, height, prev, v.rows())
  for _ in 0..<240 {
    let saved_rows = prev.map(r => r.row)
    let saved_spans = prev.map(r => r.spans.map(s => s))
    let style = palette[rng.next(palette.length())]
    let op = rng.next(7)
    if op <= 2 {
      let (start, end) = if op == 0 {
        let a = rng.next(chars.length() + 1)
        (a, a)
      } else {
        rng.range(chars.length())
      }
      let piece = if op == 1 { [] } else { rand_chars(rng, rng.next(6)) }
      let insert = slice_text(piece, 0, piece.length())
      assert_true(v.edit(line=0, start~, end~, insert~, style~))
      if slice_text(chars, start, end) != insert {
        chars = splice_items(chars, start, end, piece)
        styles = splice_items(
          styles,
          start,
          end,
          Array::make(piece.length(), style),
        )
      }
    } else if op == 3 {
      let (start, end) = rng.range(chars.length())
      assert_true(v.restyle(line=0, start~, end~, style~))
      for i in start..<end {
        styles[i] = style
      }
    } else if op == 4 {
      let piece = rand_chars(rng, rng.next(6))
      assert_true(v.try_append(slice_text(piece, 0, piece.length()), style~))
      for ch in piece {
        chars.push(ch)
        styles.push(style)
      }
    } else if op == 5 {
      width = rng.next(11) + 1
      height = rng.next(8) + 1
      v.resize(width~, height~)
    } else {
      let (start, end) = rng.range(chars.length())
      assert_true(
        v.edit(
          line=0,
          start~,
          end~,
          insert=slice_text(chars, start, end),
          style~,
        ),
      )
    }
    let curr = v.styled_rows()
    @debug.assert_eq(prev.map(r => r.row), saved_rows)
    @debug.assert_eq(prev.map(r => r.spans), saved_spans)
    @debug.assert_eq(v.source(0), Some(slice_text(chars, 0, chars.length())))
    check_frame(chars, styles, width, height, curr, v.rows())
    check_diff(prev, curr)
    prev = curr
  }
}

///|
test "zero-width intervals, unchanged edits, restyle, merges and default reset" {
  let v = @moonreflow.Viewport(width=12, height=4)
  assert_true(v.try_append("ab", style=4) && v.try_append("cd", style=4))
  assert_true(v.try_append("", style=9) && v.try_append("ef", style=4))
  let f0 = v.styled_rows()
  @debug.assert_eq(f0[0].spans.map(s => (s.style, s.start, s.end)), [(4, 0, 6)])
  assert_true(v.edit(line=0, start=2, end=2, insert="", style=9))
  assert_true(v.restyle(line=0, start=2, end=2, style=9))
  assert_true(v.edit(line=0, start=1, end=5, insert="bcde", style=9))
  let f1 = v.styled_rows()
  @debug.assert_eq(@moonreflow.diff_styled(f0, f1).updates.length(), 0)
  assert_true(v.restyle(line=0, start=2, end=4, style=0))
  let f2 = v.styled_rows()
  @debug.assert_eq(f2[0].spans.map(s => (s.style, s.start, s.end)), [
    (4, 0, 2),
    (0, 2, 4),
    (4, 4, 6),
  ])
  @debug.assert_eq(@moonreflow.diff_styled(f1, f2).updates.map(u => u.0), [0])
  assert_true(v.edit(line=0, start=2, end=4, insert="", style=0))
  let f3 = v.styled_rows()
  @debug.assert_eq(f3[0].spans.map(s => (s.style, s.start, s.end)), [(4, 0, 4)])
  @debug.assert_eq(f0[0].spans.map(s => (s.style, s.start, s.end)), [(4, 0, 6)])
  check_diff(f2, f3)
}
