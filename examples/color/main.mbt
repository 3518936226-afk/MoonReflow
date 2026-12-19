///|
/// Only this small example selects a new parser on each preview.
/// Real consumers retain the same parser and viewport between packets.
#export_name("preview")
pub fn preview(text : String, width : Int32, split : Bool) -> String {
  let parser = @ansi.Parser()
  let view = @flow.Viewport(width~, height=8192, tab_stop=4)
  fn apply_runs(runs : Array[@ansi.Fragment]) -> Unit {
    for run in runs {
      ignore(view.try_append(run.text, style=run.style.id()))
    }
  }
  if split {
    for ch in text {
      apply_runs(parser.feed(ch.to_string()))
    }
  } else {
    apply_runs(parser.feed(text))
  }
  apply_runs(parser.finish())
  let rows = view
    .styled_rows()
    .map(r => {
      let parts = r.spans.map(s => {
        let style = @ansi.style_of(s.style).unwrap()
        let value : Json = {
          "s": Json(r.row.text[s.text_start:s.text_end].to_owned()),
          "fg": Json(style.fg),
          "bold": Json(style.bold),
          "start": Json(s.start),
          "end": Json(s.end),
          "col": Json(s.column),
          "n": Json(s.columns),
        }
        value
      })
      let row : Json = {
        "line": Json(r.row.line),
        "start": Json(r.row.start),
        "end": Json(r.row.end),
        "columns": Json(r.row.columns),
        "parts": Json::array(parts),
      }
      row
    })
  Json::array(rows).stringify()
}
