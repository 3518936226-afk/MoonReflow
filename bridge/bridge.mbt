///|
/// Export functions only. The host owns the opaque viewport and lifetime.
#export_name("create")
pub fn create(
  width : Int32,
  height : Int32,
  keep : Int32,
  cache : Int32,
  tab : Int32,
  wide : Bool,
) -> @flow.Viewport {
  require_value(
    int32(width) &&
    int32(height) &&
    int32(keep) &&
    int32(cache) &&
    int32(tab) &&
    flag(wide),
  )
  @flow.Viewport(
    width~,
    height~,
    keep_lines=keep,
    cache_lines=cache,
    tab_stop=tab,
    ambiguous_wide=wide,
  )
}

///|
#export_name("append")
pub fn append(v : @flow.Viewport, s : String) -> Unit {
  require_value(scalar_text(s))
  v.append(s)
}

///|
#export_name("resize")
pub fn resize(v : @flow.Viewport, w : Int32, h : Int32) -> Unit {
  require_value(int32(w) && int32(h))
  v.resize(width=w, height=h)
}

///|
#export_name("pin")
pub fn pin(v : @flow.Viewport, n : Int32, x : Int32, y : Int32) -> Bool {
  guard int32(n) && int32(x) && int32(y) else { return false }
  v.pin(line=n, offset=x, at=y)
}

///|
#export_name("follow")
pub fn follow(v : @flow.Viewport) -> Unit {
  v.follow()
}

///|
#export_name("scroll")
pub fn scroll(v : @flow.Viewport, delta : Int32) -> Unit {
  require_value(int32(delta))
  v.scroll(delta)
}

///|
#export_name("source")
pub fn source(v : @flow.Viewport, line : Int32) -> String {
  guard int32(line) else { return "null" }
  match v.source(line) {
    Some(text) => Json(text).stringify()
    None => "null"
  }
}

///|
#export_name("selectedText")
pub fn selected_text(
  v : @flow.Viewport,
  line_a : Int32,
  offset_a : Int32,
  line_b : Int32,
  offset_b : Int32,
) -> String {
  guard int32(line_a) && int32(offset_a) && int32(line_b) && int32(offset_b) else {
    return "null"
  }
  let a = @flow.Anchor(line=line_a, offset=offset_a)
  let b = @flow.Anchor(line=line_b, offset=offset_b)
  match v.selected_text(a, b) {
    Some(text) => Json(text).stringify()
    None => "null"
  }
}

///|
#export_name("sourceLength")
pub fn source_length(v : @flow.Viewport, line : Int32) -> Int32 {
  guard int32(line) else { return -1 }
  match v.source(line) {
    Some(text) => text.length()
    None => -1
  }
}

///|
fn row(r : @flow.Row) -> Json {
  Json::object(row_fields(r))
}

///|
fn row_fields(r : @flow.Row) -> Map[String, Json] {
  {
    "line": Json(r.line),
    "start": Json(r.start),
    "end": Json(r.end),
    "text": Json(r.text),
    "columns": Json(r.columns),
    "substituted": Json(r.substituted),
  }
}

///|
fn anchor_json(v : @flow.Viewport) -> Json {
  match v.anchor() {
    None => Json::null()
    Some(anchor) =>
      {
        "line": Json(anchor.line),
        "offset": Json(anchor.offset),
        "at": Json(anchor.at),
      }
  }
}

///|
#export_name("frame")
pub fn frame(v : @flow.Viewport) -> String {
  render_frame(v, v.rows().map(row))
}

///|
fn render_frame(v : @flow.Viewport, rows : Array[Json]) -> String {
  let (units, builds) = v.work()
  let value : Json = {
    "rows": Json::array(rows),
    "anchor": anchor_json(v),
    "first": Json(v.first_line()),
    "last": Json(v.last_line()),
    "evicted": Json(v.was_evicted()),
    "units": Json(units.to_double()),
    "builds": Json(builds.to_double()),
  }
  value.stringify()
}

///|
#export_name("wrap")
pub fn wrap(text : String, w : Int32, tab : Int32, wide : Bool) -> String {
  require_value(int32(w) && int32(tab) && flag(wide) && scalar_text(text))
  Json::array(
    @flow.wrap(text, width=w, tab_stop=tab, ambiguous_wide=wide).map(row),
  ).stringify()
}

///|
#export_name("segments")
pub fn segments(text : String) -> String {
  require_value(scalar_text(text))
  Json(@cells.boundaries(text)).stringify()
}

///|
#export_name("columns")
pub fn columns(text : String, wide : Bool) -> Int32 {
  require_value(flag(wide) && scalar_text(text))
  @cells.columns(text, ambiguous_wide=wide)
}

///|
#export_name("edit")
pub fn edit(
  v : @flow.Viewport,
  line : Int32,
  start : Int32,
  end : Int32,
  insert : String,
) -> Bool {
  guard int32(line) && int32(start) && int32(end) && scalar_text(insert) else {
    return false
  }
  v.edit(line~, start~, end~, insert~)
}

///|
#export_name("hit")
pub fn hit(v : @flow.Viewport, y : Int32, x : Int32) -> String {
  guard int32(y) && int32(x) else { return "null" }
  match v.hit(row=y, column=x) {
    Some(a) => {
      let result : Json = {
        "line": Json(a.line),
        "offset": Json(a.offset),
        "at": Json(a.at),
      }
      result.stringify()
    }
    None => "null"
  }
}

///|
#export_name("cached")
pub fn cached(v : @flow.Viewport) -> Double {
  v.cached_rows().to_double()
}

///|
#export_name("tryAppend")
pub fn try_append(v : @flow.Viewport, text : String, cap : Int32) -> Bool {
  guard int32(cap) && scalar_text(text) else { return false }
  v.try_append(text, max_line_units=cap)
}

///|
#export_name("measure")
pub fn measure(v : @flow.Viewport, budget : Int32) -> Bool {
  guard int32(budget) else { return false }
  v.measure(budget~)
}

///|
#export_name("totalRows")
pub fn total_rows(v : @flow.Viewport) -> Double {
  match v.total_rows() {
    Some(n) => n.to_double()
    None => -1.0
  }
}

///|
#export_name("seek")
pub fn seek(v : @flow.Viewport, pos : Double) -> Bool {
  guard integral(pos) else { return false }
  pos >= 0.0 && v.seek_row(pos.to_int64())
}

///|
#export_name("rank")
pub fn rank(v : @flow.Viewport, line : Int32, offset : Int32) -> Double {
  guard int32(line) && int32(offset) else { return -1.0 }
  match v.row_number(line~, offset~) {
    Some(n) => n.to_double()
    None => -1.0
  }
}

///|
#export_name("decoder")
pub fn decoder() -> @stream.Decoder {
  @stream.Decoder()
}

///|
fn failure(e : @stream.Failure) -> String {
  let out : Json = match e {
    Invalid(at) => { "error": "invalid", "offset": Json(at.to_double()) }
    Incomplete(at, left) =>
      {
        "error": "truncated",
        "offset": Json(at.to_double()),
        "need": Json(left),
      }
    Rejected(at) => { "error": "limit", "offset": Json(at.to_double()) }
  }
  out.stringify()
}

///|
#export_name("decode")
pub fn decode(d : @stream.Decoder, buf : Bytes) -> String {
  require_value(binary(buf))
  match d.push(buf) {
    Ok(s) => Json(s).stringify()
    Err(e) => failure(e)
  }
}

///|
#export_name("ingest")
pub fn ingest(
  d : @stream.Decoder,
  v : @flow.Viewport,
  buf : Bytes,
  cap : Int32,
) -> String {
  require_value(binary(buf) && int32(cap))
  match d.append_to(v, buf, max_line_units=cap) {
    Ok(_) => "null"
    Err(e) => failure(e)
  }
}

///|
#export_name("finish")
pub fn finish(d : @stream.Decoder) -> String {
  match d.finish() {
    Ok(_) => "null"
    Err(e) => failure(e)
  }
}

///|
#export_name("position")
pub fn position(d : @stream.Decoder) -> Double {
  d.position().to_double()
}

///|
/// Each receiver owns a screen. Pull a patch exactly once per frame.
/// Recreate the screen to request a complete reset after transport loss.
struct Screen {
  mut rows : Array[@flow.Row]
}

///|
#export_name("screen")
pub fn screen() -> Screen {
  { rows: [], }
}

///|
#export_name("update")
pub fn update(s : Screen, v : @flow.Viewport, shift : Bool) -> String {
  require_value(flag(shift))
  let rows = v.rows()
  let p = @flow.diff(s.rows, rows, allow_shift=shift)
  let changes : Array[Json] = p.updates.map(pair => {
    let (i, r) = pair
    Json::array([Json(i), row(r)])
  })
  let text = render_patch(v, p.length, p.shift, changes)
  s.rows = rows
  text
}

///|
fn render_patch(
  v : @flow.Viewport,
  length : Int32,
  shift : Int32,
  changes : Array[Json],
) -> String {
  let (units, builds) = v.work()
  let value : Json = {
    "length": Json(length),
    "shift": Json(shift),
    "updates": Json::array(changes),
    "anchor": anchor_json(v),
    "first": Json(v.first_line()),
    "last": Json(v.last_line()),
    "evicted": Json(v.was_evicted()),
    "units": Json(units.to_double()),
    "builds": Json(builds.to_double()),
  }
  value.stringify()
}

///|
#export_name("locate")
pub fn locate(v : @flow.Viewport, line : Int32, offset : Int32) -> String {
  guard int32(line) && int32(offset) else { return "null" }
  match v.locate(line~, offset~) {
    Some(b) => {
      let out : Json = {
        "row": Json(b.row),
        "column": Json(b.column),
        "columns": Json(b.columns),
        "start": Json(b.start),
        "end": Json(b.end),
        "textStart": Json(b.text_start),
        "textEnd": Json(b.text_end),
      }
      out.stringify()
    }
    None => "null"
  }
}

///|
#export_name("find")
pub fn find(
  v : @flow.Viewport,
  query : String,
  line : Int32,
  offset : Int32,
  limit : Int32,
) -> String {
  guard scalar_text(query) && int32(line) && int32(offset) && int32(limit) else {
    return "null"
  }
  let origin = if line == -1 { v.first_line() } else { line }
  match v.find(query, line=origin, offset~, max_lines=limit) {
    None => "null"
    Some(m) => {
      let out : Json = {
        "line": Json(m.line),
        "start": Json(m.start),
        "end": Json(m.end),
      }
      out.stringify()
    }
  }
}

///|
#export_name("measureSlice")
pub fn measure_slice(v : @flow.Viewport, budget : Int32) -> Bool {
  guard int32(budget) else { return false }
  v.measure_slice(budget~)
}

///|
#export_name("measuredLines")
pub fn measured_lines(v : @flow.Viewport) -> Int32 {
  v.measured_lines()
}
