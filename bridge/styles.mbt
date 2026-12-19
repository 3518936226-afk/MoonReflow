///|
/// Keep the plain row shape for consumers that do not request styles.
fn styled_row(r : @flow.StyledRow) -> Json {
  let out = row_fields(r.row)
  let spans : Array[Json] = r.spans.map(s => {
    "style": Json(s.style),
    "start": Json(s.start),
    "end": Json(s.end),
    "textStart": Json(s.text_start),
    "textEnd": Json(s.text_end),
    "column": Json(s.column),
    "columns": Json(s.columns),
  })
  out["spans"] = Json::array(spans)
  Json::object(out)
}

///|
#export_name("styledFrame")
pub fn styled_frame(v : @flow.Viewport) -> String {
  render_frame(v, v.styled_rows().map(styled_row))
}

///|
struct StyledScreen {
  mut rows : Array[@flow.StyledRow]
}

///|
#export_name("styledScreen")
pub fn styled_screen() -> StyledScreen {
  { rows: [], }
}

///|
#export_name("styledUpdate")
pub fn styled_update(
  s : StyledScreen,
  v : @flow.Viewport,
  shift : Bool,
) -> String {
  require_value(flag(shift))
  let rows = v.styled_rows()
  let p = @flow.diff_styled(s.rows, rows, allow_shift=shift)
  let changes : Array[Json] = p.updates.map(pair => {
    let (i, r) = pair
    Json::array([Json(i), styled_row(r)])
  })
  let text = render_patch(v, p.length, p.shift, changes)
  s.rows = rows
  text
}

///|
#export_name("restyle")
pub fn restyle(
  v : @flow.Viewport,
  line : Int32,
  start : Int32,
  end : Int32,
  style : Int32,
) -> Bool {
  guard int32(line) && int32(start) && int32(end) && int32(style) else {
    return false
  }
  v.restyle(line~, start~, end~, style~)
}

///|
#export_name("editStyled")
pub fn edit_styled(
  v : @flow.Viewport,
  line : Int32,
  start : Int32,
  end : Int32,
  insert : String,
  style : Int32,
) -> Bool {
  guard int32(line) &&
    int32(start) &&
    int32(end) &&
    scalar_text(insert) &&
    int32(style) else {
    return false
  }
  v.edit(line~, start~, end~, insert~, style~)
}

///|
#export_name("appendStyled")
pub fn append_styled(
  v : @flow.Viewport,
  text : String,
  style : Int32,
  cap : Int32,
) -> Bool {
  guard int32(style) && int32(cap) && scalar_text(text) else { return false }
  v.try_append(text, style~, max_line_units=cap)
}

///|
#export_name("palette")
pub fn palette(id : Int32) -> String {
  require_value(int32(id))
  match @ansi.style_of(id) {
    Some(style) => {
      let json : Json = { "fg": Json(style.fg), "bold": Json(style.bold) }
      json.stringify()
    }
    None => "null"
  }
}

///|
#export_name("styleId")
pub fn style_id(fg : Int32, bold : Bool) -> Int32 {
  require_value(int32(fg) && flag(bold))
  match @ansi.palette(fg~, bold~) {
    Some(style) => style.id()
    None => -1
  }
}

///|
#export_name("ansiReader")
pub fn ansi_reader() -> @ansi.Reader {
  @ansi.Reader()
}

///|
#export_name("ansiPosition")
pub fn ansi_position(r : @ansi.Reader) -> Double {
  r.position().to_double()
}

///|
fn outcome(res : Result[Unit, @stream.Failure]) -> String {
  match res {
    Ok(_) => "null"
    Err(e) => failure(e)
  }
}

///|
#export_name("ansiIngest")
pub fn ansi_ingest(
  r : @ansi.Reader,
  v : @flow.Viewport,
  buf : Bytes,
  cap : Int32,
) -> String {
  require_value(binary(buf) && int32(cap))
  outcome(r.push_to(v, buf, max_line_units=cap))
}

///|
#export_name("ansiAppend")
pub fn ansi_append(
  r : @ansi.Reader,
  v : @flow.Viewport,
  text : String,
  cap : Int32,
) -> String {
  require_value(scalar_text(text) && int32(cap))
  outcome(r.append_to(v, text, max_line_units=cap))
}

///|
#export_name("ansiCheck")
pub fn ansi_check(r : @ansi.Reader) -> String {
  outcome(r.check_utf8())
}

///|
#export_name("ansiFinish")
pub fn ansi_finish(r : @ansi.Reader, v : @flow.Viewport, cap : Int32) -> String {
  require_value(int32(cap))
  outcome(r.finish_to(v, max_line_units=cap))
}
