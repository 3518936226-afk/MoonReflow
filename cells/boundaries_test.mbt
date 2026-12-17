///|
test "a width change must never split an accented letter or the developer emoji" {
  @debug.assert_eq(@cells.boundaries("A\u{0301}👩🏽‍💻中"), [
    0, 2, 9, 10,
  ])
}
