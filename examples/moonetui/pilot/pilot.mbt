///|
const VIEWPORT_HEIGHT : Int32 = 5

///|
const MAX_CHARS : Int32 = 131072

///|
const MAX_LINES : Int32 = 2000

///|
#derive(ToJson)
pub struct RichPhase {
  aligned : Bool
  screen_row : Int32
  scroll_offset : Int32
  screen_verified : Bool
  clamped : Bool
  rewrote : Bool
  resubmitted_records : Int32
  extra_reposition_ops : Int32
  fixed_scroll_drift : Int32
}

///|
#derive(ToJson)
pub struct ReflowPhase {
  aligned : Bool
  screen_row : Int32
  screen_col : Int32
  hit_line : Int32
  hit_offset : Int32
  row_line : Int32
  row_start : Int32
  screen_verified : Bool
  verify_note : String
  clamped : Bool
  fallback_spans : Int32
}

///|
#derive(ToJson)
pub struct PhaseResult {
  phase : String
  width : Int32
  records : Int32
  fair : Bool
  clamped : Bool
  rich_log : RichPhase
  reflow_log : ReflowPhase
}

///|
#derive(ToJson)
pub struct PilotSummary {
  all_fair : Bool
  append_only_tie : Bool
  rich_log_all_aligned : Bool
  reflow_log_all_aligned : Bool
  rich_log_rewrites : Int32
  rich_log_resubmitted_records : Int32
  rich_log_extra_reposition_ops : Int32
  rich_log_fixed_scroll_drifted_phases : Int32
  reflow_log_pins : Int32
  reflow_log_resubmitted_records : Int32
  reflow_log_extra_reposition_ops : Int32
  reflow_log_total_fallbacks : Int32
  cost_note : String
}

///|
#derive(ToJson)
pub struct PilotReport {
  ok : Bool
  viewport_height : Int32
  anchor_row : Int32
  target_line : Int32
  target_offset : Int32
  initial_records : Int32
  appended_records : Int32
  widths : Array[Int32]
  phases : Array[PhaseResult]
  summary : PilotSummary
}

///|
priv struct PilotCtx {
  records : Array[String]
  selected : Int32
  source : String
  rich : @widget.RichLog
  view : @flow.Viewport
  reflow : @adapter.ReflowLog
}

///|
fn is_unicode_whitespace(ch : Char) -> Bool {
  let c = ch.to_int()
  (c >= 0x0009 && c <= 0x000D) ||
  c == 0x0020 ||
  c == 0x0085 ||
  c == 0x00A0 ||
  c == 0x1680 ||
  (c >= 0x2000 && c <= 0x200A) ||
  c == 0x2028 ||
  c == 0x2029 ||
  c == 0x202F ||
  c == 0x205F ||
  c == 0x3000
}

///|
fn is_blank(s : String) -> Bool {
  for ch in s {
    if !is_unicode_whitespace(ch) {
      return false
    }
  }
  true
}

///|
fn matches_padded(rendered : String, expected : String) -> Bool {
  let padding = rendered.length() - expected.length()
  padding >= 0 && rendered == expected + String::make(padding, ' ')
}

///|
/// RichLog keeps literal tabs and can break at the previous word. Confirm
/// source identity separately from its line cache. Only the ASCII padding on
/// the right is optional. Wrap boundaries need not coincide between hosts.
pub fn rich_source_matches(
  rendered : String,
  source : String,
  width~ : Int32 = 80,
) -> Bool {
  if is_blank(rendered) {
    return false
  }
  if source.length() <= width && source.iter().all(c => c.is_ascii()) {
    return matches_padded(rendered, source)
  }
  let mut end = rendered.length()
  while end > 0 && rendered[end - 1].to_int() == 32 {
    end -= 1
  }
  end <= source.length() && rendered[:end] == source[:end]
}

///|
/// Independently count ASCII tabs from column zero, clipped at the right edge.
/// Mixed-width text still follows the core's grapheme and cell policy.
fn matches_source_slice(raw : String, display : String, width : Int32) -> Bool {
  if !raw.contains("\t") {
    return raw == display
  }
  let mut col = 0
  for i in 0..<raw.length() {
    if raw[i].to_int() >= 128 {
      let rows = @flow.wrap(raw, width~)
      return rows.length() == 1 &&
        !rows[0].substituted &&
        rows[0].text == display
    }
    if col >= width || col >= display.length() {
      return false
    }
    if raw[i].to_int() == 9 {
      let next = (col + 8 - col % 8).min(width)
      if next > display.length() ||
        display[col:next].to_owned() != String::make(next - col, ' ') {
        return false
      }
      col = next
    } else {
      if display[col] != raw[i] {
        return false
      }
      col += 1
    }
  }
  col == display.length()
}

///|
pub fn verify_rendered_row(
  rendered : String,
  row_text : String,
  source_slice : String,
  substituted : Bool,
  fallbacks : Int32,
  width~ : Int32 = 80,
) -> (Bool, String) {
  if substituted {
    return (false, "row_display_substituted")
  }
  if !matches_source_slice(source_slice, row_text, width) {
    return (false, "source_text_mismatch")
  }
  if is_blank(row_text) {
    return (false, "target_row_blank_unverifiable")
  }
  if is_blank(rendered) {
    return (
      false,
      if fallbacks > 0 {
        "render_fallback_blank"
      } else {
        "rendered_strip_blank"
      },
    )
  }
  if !matches_padded(rendered, row_text) {
    return (
      false,
      if fallbacks > 0 {
        "render_fallback_substituted"
      } else {
        "rendered_strip_mismatch"
      },
    )
  }
  if fallbacks > 0 {
    return (false, "render_fallback")
  }
  (true, "ok")
}

///|
fn verify_reflow_frame(
  width : Int32,
  rendered : Array[String],
  rows : Array[@flow.Row],
  reflow_row : Int32,
  selected : Int32,
  source : String,
  fallbacks : Int32,
) -> (Int32, Int32, Bool, String) {
  if reflow_row < 0 || reflow_row >= VIEWPORT_HEIGHT {
    return (0, -1, false, "target_off_screen")
  }
  if reflow_row >= rows.length() {
    return (0, -1, false, "missing_viewport_row")
  }
  let vrow = rows[reflow_row]
  let rl = vrow.line + 1
  let rs = vrow.start
  if vrow.line != selected || vrow.start != 0 {
    return (rl, rs, false, "row_identity_mismatch")
  }
  if vrow.end <= vrow.start || vrow.end > source.length() {
    return (rl, rs, false, "row_range_invalid")
  }
  let slice = source[vrow.start:vrow.end].to_owned()
  let (ok, note) = verify_rendered_row(
    rendered[reflow_row],
    vrow.text,
    slice,
    vrow.substituted,
    fallbacks,
    width~,
  )
  if !ok {
    return (rl, rs, false, note)
  }
  for r in 0..<VIEWPORT_HEIGHT {
    let expected = if r < rows.length() { rows[r].text } else { "" }
    if !matches_padded(rendered[r], expected) {
      return (rl, rs, false, "viewport_row_mismatch")
    }
  }
  (rl, rs, true, "ok")
}

///|
fn parse_lines(text : String) -> Result[Array[String], String] {
  let len = text.length()
  if len == 0 {
    return Err("input is empty")
  }
  if len > MAX_CHARS {
    return Err("input exceeds 128 KiB limit")
  }
  let records : Array[String] = []
  let mut start = 0
  let mut i = 0
  let mut has_non_blank = false
  while i < len {
    let u = text.code_unit_at(i).to_int()
    if u == 0x0A || u == 0x0D {
      let step = if u == 0x0A {
        1
      } else if i + 1 < len && text.code_unit_at(i + 1).to_int() == 0x0A {
        2
      } else {
        return Err("control character in input")
      }
      let rec = text[start:i].to_owned()
      if !is_blank(rec) {
        has_non_blank = true
      }
      records.push(rec)
      if records.length() > MAX_LINES {
        return Err("input exceeds 2000 line limit")
      }
      i += step
      start = i
    } else if (u < 0x20 && u != 0x09) || (u >= 0x7F && u <= 0x9F) {
      return Err("control character in input")
    } else {
      i += 1
    }
  }
  if start < len {
    let rec = text[start:len].to_owned()
    if !is_blank(rec) {
      has_non_blank = true
    }
    records.push(rec)
    if records.length() > MAX_LINES {
      return Err("input exceeds 2000 line limit")
    }
  }
  if !has_non_blank {
    return Err("input contains only whitespace")
  }
  Ok(records)
}

///|
fn rewrite_rich(
  rich : @widget.RichLog,
  records : Array[String],
  selected : Int32,
  width : Int32,
) -> Int32 {
  rich.clear()
  let mut target_row = -1
  for i, line in records {
    if i == selected {
      target_row = rich.line_count()
    }
    rich.write(line, width~, scroll_end=false)
  }
  target_row
}

///|
fn scroll_rich(
  rich : @widget.RichLog,
  size : @geom.Size,
  desired_y : Int32,
) -> Unit {
  let w : &@widget.Widget = rich
  let ctx = @widget.Ctx::new(1, size, focused=true)
  ignore(w.handle(ctx, Key(@event.Key::of(Home))))
  let step = (size.height - 1).max(1)
  let target = desired_y.max(0)
  for _ in 0..<(target / step) {
    ignore(w.handle(ctx, Key(@event.Key::of(PageDown))))
  }
  for _ in 0..<(target % step) {
    ignore(w.handle(ctx, Key(@event.Key::of(Down))))
  }
}

///|
fn observe_phase(
  ctx : PilotCtx,
  phase : String,
  width : Int32,
  target_row : Int32,
  rewrote : Bool,
  fixed_top : Int32,
) -> PhaseResult {
  let size = @geom.Size::new(width, VIEWPORT_HEIGHT)
  let count = ctx.records.length()
  let rw : &@widget.Widget = ctx.rich
  let rich_rendered = Array::makei(VIEWPORT_HEIGHT, i => {
    rw.render_line(i, size).text()
  })
  let (ox, oy) = ctx.rich.offset()
  let rich_clamped = oy != target_row
  let rich_row = target_row - oy
  let on_screen = rich_row >= 0 && rich_row < VIEWPORT_HEIGHT
  let rich_screen_ok = on_screen &&
    target_row >= 0 &&
    target_row < ctx.rich.line_count() &&
    rich_rendered[rich_row] == ctx.rich.lines()[target_row].text() &&
    rich_source_matches(rich_rendered[rich_row], ctx.source, width~)
  let max_y = (ctx.rich.line_count() - VIEWPORT_HEIGHT).max(0)
  let fixed_y = if fixed_top > max_y { max_y } else { fixed_top.max(0) }

  let fw : &@widget.Widget = ctx.reflow
  let reflow_rendered = Array::makei(VIEWPORT_HEIGHT, r => {
    fw.render_line(r, size).text()
  })
  let rows = ctx.view.rows()
  let fallbacks = ctx.reflow.fallback_spans()
  let (reflow_row, reflow_col, hit_line, hit_offset) = match
    ctx.view.locate(line=ctx.selected, offset=0) {
    Some(box) =>
      match ctx.view.hit(row=box.row, column=box.column) {
        Some(h) => (box.row, box.column, h.line + 1, h.offset)
        None => (box.row, box.column, 0, -1)
      }
    None => (-1, -1, 0, -1)
  }
  let (row_line, row_start, reflow_screen_ok, verify_note) = verify_reflow_frame(
    width,
    reflow_rendered,
    rows,
    reflow_row,
    ctx.selected,
    ctx.source,
    fallbacks,
  )
  let hit_ok = hit_line == ctx.selected + 1 && hit_offset == 0
  let reflow_clamped = reflow_row != 0
  let clamped = rich_clamped || reflow_clamped
  {
    phase,
    width,
    records: count,
    fair: !clamped,
    clamped,
    rich_log: {
      aligned: ox == 0 && rich_row == 0 && rich_screen_ok,
      screen_row: if on_screen {
        rich_row
      } else {
        -1
      },
      scroll_offset: oy,
      screen_verified: rich_screen_ok,
      clamped: rich_clamped,
      rewrote,
      resubmitted_records: if rewrote {
        count
      } else {
        0
      },
      extra_reposition_ops: if rewrote {
        1
      } else {
        0
      },
      fixed_scroll_drift: target_row - fixed_y,
    },
    reflow_log: {
      aligned: reflow_row == 0 && reflow_col == 0 && hit_ok && reflow_screen_ok,
      screen_row: reflow_row,
      screen_col: reflow_col,
      hit_line,
      hit_offset,
      row_line,
      row_start,
      screen_verified: reflow_screen_ok,
      verify_note: if reflow_screen_ok && !hit_ok {
        "hit_position_mismatch"
      } else if reflow_screen_ok && reflow_col != 0 {
        "start_column_mismatch"
      } else {
        verify_note
      },
      clamped: reflow_clamped,
      fallback_spans: fallbacks,
    },
  }
}

///|
pub fn evaluate_pilot(
  text : String,
  line_no : Int32,
) -> Result[PilotReport, String] {
  let records = match parse_lines(text) {
    Ok(r) => r
    Err(msg) => return Err(msg)
  }
  if line_no < 1 || line_no > records.length() {
    return Err("line number out of range")
  }
  let selected = line_no - 1
  let source = records[selected]
  if is_blank(source) {
    return Err("selected line must be non-empty")
  }
  let initial_count = records.length()
  let extras = [source, "[pilot] append tail"]
  let rich = @widget.RichLog::new(min_width=1, wrap=true, auto_scroll=false)
  let mut target_row = rewrite_rich(rich, records, selected, 80)
  scroll_rich(rich, @geom.Size::new(80, VIEWPORT_HEIGHT), target_row)
  let view = @flow.Viewport(
    width=80,
    height=VIEWPORT_HEIGHT,
    keep_lines=initial_count + extras.length(),
  )
  for i, line in records {
    if i != 0 {
      view.append("\n")
    }
    view.append(line)
  }
  guard view.pin(line=selected, offset=0, at=0) else {
    return Err("failed to pin selected line")
  }
  let ctx : PilotCtx = {
    records,
    selected,
    source,
    rich,
    view,
    reflow: @adapter.ReflowLog::new(view),
  }
  let start = observe_phase(ctx, "start", 80, target_row, false, target_row)
  if start.clamped || view.rows().length() < VIEWPORT_HEIGHT {
    return Err(
      "insufficient trailing context: need at least 5 rendered rows from selected line to end at width 80 (typically at least 4 lines after it)",
    )
  }
  let fixed_top = start.rich_log.scroll_offset
  let phases : Array[PhaseResult] = [start]
  for extra in extras {
    records.push(extra)
    rich.write(extra, width=80, scroll_end=false)
    view.append("\n")
    view.append(extra)
  }
  let append_phase = observe_phase(
    ctx, "append", 80, target_row, false, fixed_top,
  )
  phases.push(append_phase)
  for step in [("narrow_36", 36), ("narrow_20", 20), ("restore_80", 80)] {
    let (name, width) = step
    target_row = rewrite_rich(rich, records, selected, width)
    scroll_rich(rich, @geom.Size::new(width, VIEWPORT_HEIGHT), target_row)
    phases.push(observe_phase(ctx, name, width, target_row, true, fixed_top))
  }
  let mut all_fair = true
  let mut rich_ok = true
  let mut reflow_ok = true
  let mut rewrites = 0
  let mut resubmitted = 0
  let mut extra_repos = 0
  let mut drifted = 0
  let mut fallbacks = 0
  for p in phases {
    all_fair = all_fair && p.fair
    rich_ok = rich_ok && p.rich_log.aligned
    reflow_ok = reflow_ok && p.reflow_log.aligned
    if p.rich_log.rewrote {
      rewrites += 1
    }
    resubmitted += p.rich_log.resubmitted_records
    extra_repos += p.rich_log.extra_reposition_ops
    if p.rich_log.fixed_scroll_drift != 0 {
      drifted += 1
    }
    fallbacks += p.reflow_log.fallback_spans
  }
  let append_tie = append_phase.fair &&
    append_phase.rich_log.aligned &&
    append_phase.reflow_log.aligned &&
    append_phase.rich_log.resubmitted_records == 0 &&
    append_phase.rich_log.extra_reposition_ops == 0
  Ok({
    ok: all_fair && rich_ok && reflow_ok,
    viewport_height: VIEWPORT_HEIGHT,
    anchor_row: 0,
    target_line: line_no,
    target_offset: 0,
    initial_records: initial_count,
    appended_records: extras.length(),
    widths: [80, 36, 20, 80],
    phases,
    summary: {
      all_fair,
      append_only_tie: append_tie,
      rich_log_all_aligned: rich_ok,
      reflow_log_all_aligned: reflow_ok,
      rich_log_rewrites: rewrites,
      rich_log_resubmitted_records: resubmitted,
      rich_log_extra_reposition_ops: extra_repos,
      rich_log_fixed_scroll_drifted_phases: drifted,
      reflow_log_pins: 1,
      reflow_log_resubmitted_records: 0,
      reflow_log_extra_reposition_ops: 0,
      reflow_log_total_fallbacks: fallbacks,
      cost_note: "counts host-side resubmitted records and reposition ops only; not underlying CPU work or speed",
    },
  })
}

///|
#export_name("run_pilot")
pub fn run_pilot(text : String, line_no : Int32) -> String {
  match evaluate_pilot(text, line_no) {
    Ok(r) => ToJson::to_json(r).stringify()
    Err(msg) => {
      let err : Json = { "ok": Json::boolean(false), "error": Json(msg) }
      err.stringify()
    }
  }
}
