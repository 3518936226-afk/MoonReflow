///|
fn replay(
  old : Array[@moonreflow.Row],
  diff : @moonreflow.Patch,
) -> Array[@moonreflow.Row] {
  let next : Array[@moonreflow.Row?] = Array::make(diff.length, None)
  for i in 0..<diff.length {
    let j = i + diff.shift
    if j >= 0 && j < old.length() {
      next[i] = Some(old[j])
    }
  }
  for change in diff.updates {
    let (y, row) = change
    next[y] = Some(row)
  }
  next.map(r => r.unwrap())
}

///|
test "a pure scroll transports one new row, the fixed-grid fallback repaints every changed row" {
  let v = @moonreflow.Viewport(width=5, height=4)
  v.append("a\nb\nc\nd\ne")
  let before = v.rows()
  v.scroll(-1)
  let after = v.rows()
  let p = @moonreflow.diff(before, after)
  @debug.assert_eq(p.shift, -1)
  @debug.assert_eq(p.updates, [(0, after[0])])
  @debug.assert_eq(replay(before, p), after)
  let no_move = @moonreflow.diff(before, after, allow_shift=false)
  @debug.assert_eq(no_move.shift, 0)
  @debug.assert_eq(no_move.updates.length(), 4)
  @debug.assert_eq(replay(before, no_move), after)
  let newer = @moonreflow.diff(after, before)
  @debug.assert_eq(newer.shift, 1)
  @debug.assert_eq(replay(after, newer), before)
}

///|
test "every update exactly reproduces its frame with minimal changes for one shift" {
  let v = @moonreflow.Viewport(width=7, height=9, keep_lines=17, cache_lines=4)
  v.append("开始滚动\ncopy\ncopy\ncopy\ncopy\n最后一行")
  let mut before = []
  for i in 0..<210 {
    match i % 7 {
      0 => v.scroll(-3)
      1 => v.append("📌\ncopy\ncopy\ncopy\ncopy\ncopy")
      2 => v.resize(width=i % 13 + 1, height=i % 17 + 1)
      3 =>
        ignore(v.edit(line=v.last_line() - 1, start=0, end=0, insert="复查"))
      4 => v.scroll(5)
      5 => ignore(v.pin(line=v.last_line(), offset=0, at=2))
      _ => v.follow()
    }
    let after = v.rows()
    let diff = @moonreflow.diff(before, after)
    @debug.assert_eq(replay(before, diff), after)
    let mut best = after.length()
    for delta in (0 - after.length())..<=before.length() {
      let mut changes = 0
      for i in 0..<after.length() {
        let j = i + delta
        if j < 0 || j >= before.length() || before[j] != after[i] {
          changes += 1
        }
      }
      best = best.min(changes)
    }
    @debug.assert_eq(diff.updates.length(), best)
    @debug.assert_eq(@moonreflow.diff(after, after).updates.length(), 0)
    before = after
  }
  @debug.assert_eq(replay(before, @moonreflow.diff(before, [])), [])
}
