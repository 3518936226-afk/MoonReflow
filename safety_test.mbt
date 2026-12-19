///|
test "all twelve Unicode Bidi_Control scalars are visible but inert" {
  let controls = "\u{61C}\u{200E}\u{200F}\u{202A}\u{202B}\u{202C}\u{202D}\u{202E}\u{2066}\u{2067}\u{2068}\u{2069}"
  let v = @moonreflow.Viewport(width=20, height=1)
  v.append("a" + controls + "z")
  let r = v.rows()[0]
  @debug.assert_eq(
    (r.text, r.columns, r.substituted),
    ("a????????????z", 14, true),
  )
  @debug.assert_eq(v.source(0), Some("a" + controls + "z"))
}

///|
test "a spacing mark after a replaced control cannot add a phantom column" {
  let r = @moonreflow.wrap("\u{1b}\u{093e}", width=4)[0]
  @debug.assert_eq((r.text, r.columns), ("?\u{200b}\u{093e}", 2))
}

///|
test "emoji modifiers and halfwidth voiced marks participate in the width policy" {
  @debug.assert_eq(
    @moonreflow.wrap("✌🏽☝🏽✍🏽", width=8)[0].columns,
    6,
  )
  @debug.assert_eq(@moonreflow.wrap("ｶﾞ", width=8)[0].columns, 2)
}
