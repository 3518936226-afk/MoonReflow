///|
/// Default retention limits for streaming build logs.
pub let default_width : Int32 = 80

///|
pub let default_height : Int32 = 24

///|
pub let default_keep_lines : Int32 = 10000

///|
pub let default_max_line_units : Int32 = 131072

///|
/// Replace terminal control and bidi override characters with `?` before
/// printing any user-supplied text (query, path, or error) to a terminal.
pub fn sanitize_inline(text : String) -> String {
  let out = StringBuilder()
  let mut changed = false
  for ch in text {
    let c = ch.to_int()
    if c < 32 ||
      c == 0x61c ||
      c == 0x200e ||
      c == 0x200f ||
      (c >= 127 && c <= 159) ||
      (c >= 0x2028 && c <= 0x202e) ||
      (c >= 0x2066 && c <= 0x2069) {
      out.write_char('?')
      changed = true
    } else {
      out.write_char(ch)
    }
  }
  if changed {
    out.to_string()
  } else {
    text
  }
}

///|
/// Status of the `--find` target relative to retained history.
#derive(Eq, Debug)
pub(all) enum MatchStatus {
  /// No search query was configured.
  NoQuery
  /// A query was configured but has not matched any retained line.
  NotFound
  /// The first (or user-selected next) match is locked and still retained.
  Matched(@flow.Match)
  /// The previously locked match fell outside `keep_lines` and was evicted.
  /// The reader never silently switches to a later duplicate occurrence.
  Evicted(@flow.Match)
}

///|
/// Result of asking to jump to the next occurrence of the query.
#derive(Eq, Debug)
pub(all) enum NextMatchResult {
  Moved(@flow.Match)
  NoNext
  NoQuery
}

///|
/// Resolved screen position for a visible source coordinate.
#derive(Eq, Debug)
pub(all) struct LocateInfo {
  row : Int32
  column : Int32
  columns : Int32
  start : Int32
  end : Int32
  text_start : Int32
  text_end : Int32
  hit_line : Int32?
  hit_offset : Int32?
}

///|
/// Snapshot of the current search/match state for UI and JSON verification.
#derive(Eq, Debug)
pub(all) struct MatchSnapshot {
  status : MatchStatus
  query : String?
  visible : Bool
  located : LocateInfo?
}

///|
/// One styled slice within a visible row.
#derive(Eq, Debug)
pub(all) struct SpanInfo {
  style : Int32
  fg : Int32
  bold : Bool
  start : Int32
  end : Int32
  text_start : Int32
  text_end : Int32
  column : Int32
  columns : Int32
}

///|
/// One visible display row with source coordinates and optional SGR spans.
#derive(Eq, Debug)
pub(all) struct RowInfo {
  line : Int32
  start : Int32
  end : Int32
  text : String
  columns : Int32
  substituted : Bool
  spans : Array[SpanInfo]
}

///|
/// Complete observable state of a `LogReader` frame.
#derive(Eq, Debug)
pub(all) struct Snapshot {
  width : Int32
  height : Int32
  keep_lines : Int32
  max_line_units : Int32
  ansi : Bool
  bytes : Int64
  first_line : Int32
  last_line : Int32
  following : Bool
  evicted : Bool
  anchor : @flow.Anchor?
  match_state : MatchSnapshot
  rows : Array[RowInfo]
}

///|
priv enum Ingestor {
  AnsiDirect(@ansi.Reader)
  AnsiSearching(@stream.Decoder, @ansi.Parser, @ansi.Reader, @flow.Viewport)
  Plain(@stream.Decoder)
}

///|
/// Reusable streaming log navigation state built on MoonReflow's public API.
///
/// The reader accepts chunked UTF-8 (and optional 7-bit SGR sequences), bounds
/// retained lines with `keep_lines`, defaults to following the live tail, and
/// locks onto the first occurrence of `find_query` so later appends, duplicate
/// matches, and terminal resizes never swap the selected source location.
struct LogReader {
  view : @flow.Viewport
  mut ingestor : Ingestor
  ansi : Bool
  mut width : Int32
  mut height : Int32
  keep_lines : Int32
  max_line_units : Int32
  find_query : String?
  mut status : MatchStatus
  mut scan_from : Int32
  mut tail_len : Int32
  mut pending_cr : Bool
  mut target_evicted_notice : Bool
  mut finished : Bool
  mut last_note : String
}

///|
fn validate_query(query : String?) -> Result[String?, String] {
  match query {
    None => Ok(None)
    Some(q) =>
      if q.is_empty() {
        Err("empty --find query")
      } else if q.contains("\n") || q.contains("\r") {
        Err("--find query must not contain line breaks")
      } else {
        Ok(Some(q))
      }
  }
}

///|
/// Construct a new `LogReader`. Returns `Err` if `find_query` is empty or
/// contains a line break, or if numeric parameters are not positive.
pub fn LogReader::new(
  width~ : Int32 = default_width,
  height~ : Int32 = default_height,
  keep_lines~ : Int32 = default_keep_lines,
  max_line_units~ : Int32 = default_max_line_units,
  find_query~ : String? = None,
  ansi~ : Bool = true,
) -> Result[LogReader, String] {
  if width < 1 || width > 1_048_576 {
    return Err("width must be in 1..1048576")
  }
  if height < 1 || height > 1_048_576 {
    return Err("height must be in 1..1048576")
  }
  if keep_lines < 1 {
    return Err("keep_lines must be >= 1")
  }
  if max_line_units < 1 || max_line_units > 2_147_483_646 {
    return Err("max_line_units must be in 1..2147483646")
  }
  let valid_query = match validate_query(find_query) {
    Ok(q) => q
    Err(msg) => return Err(msg)
  }
  let status = match valid_query {
    Some(_) => NotFound
    None => NoQuery
  }
  let ingestor = if ansi {
    match valid_query {
      Some(_) =>
        AnsiSearching(
          @stream.Decoder(),
          @ansi.Parser(),
          @ansi.Reader(),
          @flow.Viewport(width=1, height=1, keep_lines=1, cache_lines=1),
        )
      None => AnsiDirect(@ansi.Reader())
    }
  } else {
    Plain(@stream.Decoder())
  }
  let view = @flow.Viewport(width~, height~, keep_lines~)
  Ok({
    view,
    ingestor,
    ansi,
    width,
    height,
    keep_lines,
    max_line_units,
    find_query: valid_query,
    status,
    scan_from: 0,
    tail_len: 0,
    pending_cr: false,
    target_evicted_notice: false,
    finished: false,
    last_note: "",
  })
}

///|
fn LogReader::preferred_at(self : LogReader) -> Int32 {
  if self.height >= 3 {
    1
  } else {
    0
  }
}

///|
/// Total bytes accepted by the underlying streaming decoder / ANSI reader.
pub fn LogReader::byte_position(self : LogReader) -> Int64 {
  match self.ingestor {
    AnsiDirect(r) => r.position()
    AnsiSearching(d, _, _, _) => d.position()
    Plain(d) => d.position()
  }
}

///|
/// First retained 0-based hard line ID.
pub fn LogReader::first_line(self : LogReader) -> Int32 {
  self.view.first_line()
}

///|
/// Active (latest) 0-based hard line ID, including a trailing empty line.
pub fn LogReader::last_line(self : LogReader) -> Int32 {
  self.view.last_line()
}

///|
/// Whether the view is currently following the live tail.
pub fn LogReader::is_following(self : LogReader) -> Bool {
  self.view.is_following()
}

///|
/// Whether the pinned anchor or locked match was evicted. Reading does not
/// clear this flag; explicit navigation (`follow`, `jump_to_oldest`, or
/// moving to a retained match) clears it.
pub fn LogReader::evicted(self : LogReader) -> Bool {
  self.view.was_evicted() || self.target_evicted_notice
}

///|
/// Current viewport anchor (`None` while following the live tail).
pub fn LogReader::anchor(self : LogReader) -> @flow.Anchor? {
  self.view.anchor()
}

///|
/// Original text of a retained hard line, or `None` if absent/evicted.
pub fn LogReader::source(self : LogReader, line : Int32) -> String? {
  self.view.source(line)
}

///|
/// Current match status.
pub fn LogReader::match_status(self : LogReader) -> MatchStatus {
  self.status
}

///|
/// Transient status note from the last user action (for TTY feedback).
pub fn LogReader::note(self : LogReader) -> String {
  self.last_note
}

///|
/// Whether `finish()` has already succeeded.
pub fn LogReader::is_finished(self : LogReader) -> Bool {
  self.finished
}

///|
/// After new input enters the viewport:
/// 1. Check whether a previously locked target was evicted.
/// 2. If still searching for the first match, scan only newly added or open
///    retained lines and lock the first occurrence.
fn LogReader::after_ingest(self : LogReader) -> Unit {
  let first = self.view.first_line()
  match self.status {
    Matched(m) =>
      if m.line < first {
        self.status = Evicted(m)
        self.target_evicted_notice = true
        self.last_note = "locked match evicted"
      }
    NotFound =>
      if self.find_query is Some(query) {
        let start_line = if self.scan_from < first {
          first
        } else if self.scan_from > self.view.last_line() {
          self.view.last_line()
        } else {
          self.scan_from
        }
        match self.view.find(query, line=start_line, offset=0) {
          Some(m) => {
            self.status = Matched(m)
            self.target_evicted_notice = false
            self.scan_from = m.line
            ignore(
              self.view.pin(line=m.line, offset=m.start, at=self.preferred_at()),
            )
            self.last_note = "match locked"
          }
          None =>
            // The active line may grow in the next chunk, so keep scanning it.
            self.scan_from = self.view.last_line()
        }
      }
    NoQuery | Evicted(_) => ()
  }
}

///|
/// Mirror MoonReflow's hard-line admission rules on decoded plain text so a
/// rejected chunk leaves `LogReader` completely untouched.
fn preflight_text(
  chunk : String,
  tail_len : Int32,
  last_line : Int32,
  pending_cr : Bool,
  cap : Int32,
) -> (Int32, Int32, Bool)? {
  if cap < tail_len {
    return None
  }
  let mut n = tail_len
  let mut lines = last_line
  let mut cr = pending_cr
  for i in 0..<chunk.length() {
    let u = chunk[i].to_int()
    if u == 10 || u == 13 {
      if !(u == 10 && cr) {
        if lines == 2147483646 {
          return None
        }
        lines += 1
      }
      n = 0
    } else {
      if n == cap {
        return None
      }
      n += 1
    }
    cr = u == 13
  }
  Some((n, lines, cr))
}

///|
fn runs_end_with_cr(runs : Array[@flow.Run], prev_cr : Bool) -> Bool {
  let mut i = runs.length() - 1
  while i >= 0 {
    let text = runs[i].text
    if !text.is_empty() {
      return text[text.length() - 1].to_int() == 13
    }
    i -= 1
  }
  prev_cr
}

///|
/// Push a half-open slice of `runs` from `(start_run, start_off)` up to
/// `(end_run, end_off)` into `self.view`.
fn LogReader::append_run_slice(
  self : LogReader,
  runs : Array[@flow.Run],
  start_run : Int32,
  start_off : Int32,
  end_run : Int32,
  end_off : Int32,
) -> Unit {
  if start_run > end_run || (start_run == end_run && start_off >= end_off) {
    return
  }
  let batch : Array[@flow.Run] = []
  if start_run == end_run {
    let r = runs[start_run]
    let text = if start_off == 0 && end_off == r.text.length() {
      r.text
    } else {
      r.text[start_off:end_off].to_owned()
    }
    if !text.is_empty() {
      batch.push({ text, style: r.style, })
    }
  } else {
    let first = runs[start_run]
    if start_off < first.text.length() {
      let text = if start_off == 0 {
        first.text
      } else {
        first.text[start_off:].to_owned()
      }
      if !text.is_empty() {
        batch.push({ text, style: first.style, })
      }
    }
    for k in (start_run + 1)..<end_run {
      if !runs[k].text.is_empty() {
        batch.push(runs[k])
      }
    }
    if end_run < runs.length() && end_off > 0 {
      let last = runs[end_run]
      let text = if end_off == last.text.length() {
        last.text
      } else {
        last.text[0:end_off].to_owned()
      }
      if !text.is_empty() {
        batch.push({ text, style: last.style, })
      }
    }
  }
  if !batch.is_empty() {
    ignore(self.view.try_append_runs(batch, max_line_units=self.max_line_units))
  }
}

///|
/// Feed pre-validated runs into `self.view` while `self.status is NotFound`,
/// flushing and scanning before any dirty (unscanned) line can be evicted by
/// `keep_lines`. Once the first match is locked, all remaining runs are pushed
/// in one `try_append_runs` call.
fn LogReader::ingest_runs_searching(
  self : LogReader,
  runs : Array[@flow.Run],
) -> Unit {
  if runs.is_empty() {
    return
  }
  let mut cur_line = self.view.last_line()
  let mut cr = self.pending_cr
  let mut first_dirty : Int32 = -1
  let mut seg_run : Int32 = 0
  let mut seg_off : Int32 = 0
  let keep_minus_one = self.keep_lines - 1
  for r_idx in 0..<runs.length() {
    let text = runs[r_idx].text
    let len = text.length()
    for pos in 0..<len {
      let u = text[pos].to_int()
      if u == 10 || u == 13 {
        let is_new_line = !(u == 10 && cr)
        if is_new_line {
          if first_dirty >= 0 && cur_line - first_dirty >= keep_minus_one {
            self.append_run_slice(runs, seg_run, seg_off, r_idx, pos)
            self.after_ingest()
            seg_run = r_idx
            seg_off = pos
            match self.status {
              NotFound => first_dirty = -1
              _ => {
                self.append_run_slice(runs, seg_run, seg_off, runs.length(), 0)
                self.after_ingest()
                return
              }
            }
          }
          cur_line += 1
        }
        cr = u == 13
      } else {
        if first_dirty < 0 {
          first_dirty = cur_line
        }
        cr = false
      }
    }
  }
  self.append_run_slice(runs, seg_run, seg_off, runs.length(), 0)
  self.after_ingest()
}

///|
/// Feed one chunk of raw UTF-8 bytes (and SGR escapes when `ansi` is true).
/// On error, the reader state and byte position remain unchanged.
pub fn LogReader::push_bytes(
  self : LogReader,
  data : BytesView,
) -> Result[Unit, @stream.Failure] {
  match self.ingestor {
    AnsiDirect(r) =>
      match r.push_to(self.view, data, max_line_units=self.max_line_units) {
        Ok(_) => {
          if !data.is_empty() {
            self.finished = false
          }
          self.after_ingest()
          Ok(())
        }
        Err(e) => Err(e)
      }
    AnsiSearching(decoder, parser, probe_reader, probe_view) =>
      match self.status {
        NotFound =>
          match
            probe_reader.push_to(
              probe_view,
              data,
              max_line_units=self.max_line_units,
            ) {
            Err(e) => Err(e)
            Ok(_) => {
              let text = match decoder.push(data) {
                Ok(t) => t
                Err(e) => return Err(e)
              }
              let pieces = parser.feed(text)
              let runs : Array[@flow.Run] = pieces.map(f => {
                text: f.text,
                style: f.style.id(),
              })
              let old_last = self.view.last_line()
              let new_last = probe_view.last_line()
              if !data.is_empty() {
                self.finished = false
              }
              if new_last - old_last >= self.keep_lines {
                self.ingest_runs_searching(runs)
              } else {
                if !runs.is_empty() {
                  ignore(
                    self.view.try_append_runs(
                      runs,
                      max_line_units=self.max_line_units,
                    ),
                  )
                }
                self.after_ingest()
              }
              self.pending_cr = runs_end_with_cr(runs, self.pending_cr)
              match self.status {
                NotFound => ()
                _ => self.ingestor = AnsiDirect(probe_reader)
              }
              Ok(())
            }
          }
        _ => {
          self.ingestor = AnsiDirect(probe_reader)
          self.push_bytes(data)
        }
      }
    Plain(d) =>
      match self.status {
        NotFound => {
          let next_d = d.copy()
          let text = match next_d.push(data) {
            Ok(t) => t
            Err(e) => return Err(e)
          }
          let old_last = self.view.last_line()
          let (new_tail_len, new_last_line, new_pending_cr) = match
            preflight_text(
              text,
              self.tail_len,
              old_last,
              self.pending_cr,
              self.max_line_units,
            ) {
            Some(state) => state
            None => return Err(@stream.Rejected(d.position()))
          }
          self.ingestor = Plain(next_d)
          if !data.is_empty() {
            self.finished = false
          }
          if new_last_line - old_last >= self.keep_lines {
            let runs : Array[@flow.Run] = [{ text, style: 0, }]
            self.ingest_runs_searching(runs)
          } else {
            if !text.is_empty() {
              ignore(
                self.view.try_append(text, max_line_units=self.max_line_units),
              )
            }
            self.after_ingest()
          }
          self.tail_len = new_tail_len
          self.pending_cr = new_pending_cr
          Ok(())
        }
        _ =>
          match
            d.append_to(self.view, data, max_line_units=self.max_line_units) {
            Ok(_) => {
              if !data.is_empty() {
                self.finished = false
              }
              self.after_ingest()
              Ok(())
            }
            Err(e) => Err(e)
          }
      }
  }
}

///|
/// Flush end-of-stream state: rejects incomplete UTF-8 sequences and, in ANSI
/// mode, commits any unfinished escape sequence as literal text and resets style.
pub fn LogReader::finish(self : LogReader) -> Result[Unit, @stream.Failure] {
  match self.ingestor {
    AnsiDirect(r) =>
      match r.finish_to(self.view, max_line_units=self.max_line_units) {
        Ok(_) => {
          self.finished = true
          self.after_ingest()
          Ok(())
        }
        Err(e) => Err(e)
      }
    AnsiSearching(decoder, parser, probe_reader, probe_view) =>
      match self.status {
        NotFound =>
          match
            probe_reader.finish_to(
              probe_view,
              max_line_units=self.max_line_units,
            ) {
            Err(e) => Err(e)
            Ok(_) => {
              ignore(decoder.finish())
              let pieces = parser.finish()
              let runs : Array[@flow.Run] = pieces.map(f => {
                text: f.text,
                style: f.style.id(),
              })
              if !runs.is_empty() {
                ignore(
                  self.view.try_append_runs(
                    runs,
                    max_line_units=self.max_line_units,
                  ),
                )
                self.pending_cr = runs_end_with_cr(runs, self.pending_cr)
              }
              self.finished = true
              self.after_ingest()
              match self.status {
                NotFound => ()
                _ => self.ingestor = AnsiDirect(probe_reader)
              }
              Ok(())
            }
          }
        _ => {
          self.ingestor = AnsiDirect(probe_reader)
          self.finish()
        }
      }
    Plain(d) =>
      match d.finish() {
        Ok(_) => {
          self.finished = true
          self.after_ingest()
          Ok(())
        }
        Err(e) => Err(e)
      }
  }
}

///|
/// Resize the viewport window while preserving the pinned source anchor.
pub fn LogReader::resize(
  self : LogReader,
  width~ : Int32,
  height~ : Int32,
) -> Unit {
  let w = width.clamp(min=1, max=1_048_576)
  let h = height.clamp(min=1, max=1_048_576)
  self.width = w
  self.height = h
  self.view.resize(width=w, height=h)
}

///|
/// Move by physical display rows (negative scrolls earlier, positive later).
/// Scrolling down to the live tail automatically resumes follow mode and
/// clears eviction notices.
pub fn LogReader::scroll_lines(self : LogReader, delta : Int32) -> Unit {
  let was_following = self.view.is_following()
  self.last_note = ""
  self.view.scroll(delta)
  if !was_following && self.view.is_following() {
    self.target_evicted_notice = false
    self.last_note = "following tail"
  }
}

///|
/// Scroll up by one screen page (keeping 1 overlap row when height >= 2).
pub fn LogReader::page_up(self : LogReader) -> Unit {
  let step = (self.height - 1).max(1)
  self.scroll_lines(-step)
}

///|
/// Scroll down by one screen page (keeping 1 overlap row when height >= 2).
pub fn LogReader::page_down(self : LogReader) -> Unit {
  let step = (self.height - 1).max(1)
  self.scroll_lines(step)
}

///|
/// Resume following the live tail and clear eviction notices.
pub fn LogReader::follow(self : LogReader) -> Unit {
  self.view.follow()
  self.target_evicted_notice = false
  self.last_note = "following tail"
}

///|
/// Jump to the start of the oldest retained hard line and clear eviction notice.
pub fn LogReader::jump_to_oldest(self : LogReader) -> Unit {
  if self.view.pin(line=self.view.first_line(), offset=0, at=0) {
    self.target_evicted_notice = false
    self.last_note = "at oldest retained line"
  }
}

///|
/// Re-pin the currently locked match if it is still retained.
pub fn LogReader::jump_to_target(self : LogReader) -> Bool {
  match self.status {
    Matched(m) =>
      if self.view.pin(line=m.line, offset=m.start, at=self.preferred_at()) {
        self.target_evicted_notice = false
        self.last_note = "at locked match"
        true
      } else {
        false
      }
    _ => {
      self.last_note = "no retained match"
      false
    }
  }
}

///|
/// Jump to the next literal occurrence after the current target (or the first
/// retained occurrence if the previous target was evicted).
/// If no later match exists, the current state and target are preserved.
pub fn LogReader::next_match(self : LogReader) -> NextMatchResult {
  guard self.find_query is Some(query) else {
    self.last_note = "no --find query"
    return NoQuery
  }
  let (from_line, from_offset) = match self.status {
    Matched(m) =>
      if m.line < self.view.first_line() {
        self.status = Evicted(m)
        self.target_evicted_notice = true
        (self.view.first_line(), 0)
      } else {
        (m.line, m.end)
      }
    Evicted(_) | NotFound => (self.view.first_line(), 0)
    NoQuery => return NoQuery
  }
  match self.view.find(query, line=from_line, offset=from_offset) {
    Some(m) => {
      self.status = Matched(m)
      self.target_evicted_notice = false
      ignore(self.view.pin(line=m.line, offset=m.start, at=self.preferred_at()))
      self.last_note = "moved to next match"
      Moved(m)
    }
    None => {
      self.last_note = "no further match"
      NoNext
    }
  }
}

///|
/// Compute the screen location and hit-test round-trip for a source match.
pub fn LogReader::locate_match(self : LogReader) -> LocateInfo? {
  guard self.status is Matched(m) else { return None }
  guard self.view.locate(line=m.line, offset=m.start) is Some(box) else {
    return None
  }
  let (hit_line, hit_offset) = match
    self.view.hit(row=box.row, column=box.column) {
    Some(a) => (Some(a.line), Some(a.offset))
    None => (None, None)
  }
  Some({
    row: box.row,
    column: box.column,
    columns: box.columns,
    start: box.start,
    end: box.end,
    text_start: box.text_start,
    text_end: box.text_end,
    hit_line,
    hit_offset,
  })
}

///|
fn status_code(status : MatchStatus) -> String {
  match status {
    NoQuery => "none"
    NotFound => "not_found"
    Matched(_) => "matched"
    Evicted(_) => "evicted"
  }
}

///|
fn status_message(
  status : MatchStatus,
  visible : Bool,
  evicted : Bool,
) -> String {
  match status {
    NoQuery => if evicted { "anchor evicted" } else { "ok" }
    NotFound => "no match found in retained history"
    Matched(_) =>
      if visible {
        "matched and visible"
      } else {
        "matched (off screen)"
      }
    Evicted(_) => "locked match evicted from retained history"
  }
}

///|
/// Produce a complete snapshot of the current viewport, match, and rows.
pub fn LogReader::snapshot(self : LogReader) -> Snapshot {
  let located = self.locate_match()
  let visible = located is Some(_)
  let rows : Array[RowInfo] = if self.ansi {
    self.view
    .styled_rows()
    .map(sr => {
      let spans : Array[SpanInfo] = sr.spans.map(s => {
        let (fg, bold) = match @ansi.style_of(s.style) {
          Some(st) => (st.fg, st.bold)
          None => (-1, false)
        }
        {
          style: s.style,
          fg,
          bold,
          start: s.start,
          end: s.end,
          text_start: s.text_start,
          text_end: s.text_end,
          column: s.column,
          columns: s.columns,
        }
      })
      {
        line: sr.row.line,
        start: sr.row.start,
        end: sr.row.end,
        text: sr.row.text,
        columns: sr.row.columns,
        substituted: sr.row.substituted,
        spans,
      }
    })
  } else {
    self.view
    .rows()
    .map(r => {
      line: r.line,
      start: r.start,
      end: r.end,
      text: r.text,
      columns: r.columns,
      substituted: r.substituted,
      spans: [],
    })
  }
  {
    width: self.width,
    height: self.height,
    keep_lines: self.keep_lines,
    max_line_units: self.max_line_units,
    ansi: self.ansi,
    bytes: self.byte_position(),
    first_line: self.view.first_line(),
    last_line: self.view.last_line(),
    following: self.view.is_following(),
    evicted: self.evicted(),
    anchor: self.view.anchor(),
    match_state: {
      status: self.status,
      query: self.find_query,
      visible,
      located,
    },
    rows,
  }
}

///|
/// Serialize a snapshot into a single machine-verifiable JSON string.
/// Control characters inside row text and queries are safely JSON-escaped.
pub fn LogReader::snapshot_json(self : LogReader) -> String {
  let snap = self.snapshot()
  let anchor_json : Json = match snap.anchor {
    None => Json::null()
    Some(a) =>
      { "line": Json(a.line), "offset": Json(a.offset), "at": Json(a.at) }
  }
  let (m_line, m_start, m_end) : (Json, Json, Json) = match
    snap.match_state.status {
    Matched(m) | Evicted(m) => (Json(m.line), Json(m.start), Json(m.end))
    NoQuery | NotFound => (Json::null(), Json::null(), Json::null())
  }
  let (m_row, m_col, m_cols, m_tstart, m_tend, m_hit) : (
    Json,
    Json,
    Json,
    Json,
    Json,
    Json,
  ) = match snap.match_state.located {
    None =>
      (
        Json::null(),
        Json::null(),
        Json::null(),
        Json::null(),
        Json::null(),
        Json::null(),
      )
    Some(loc) => {
      let hit_json : Json = match (loc.hit_line, loc.hit_offset) {
        (Some(hl), Some(ho)) => { "line": Json(hl), "offset": Json(ho) }
        _ => Json::null()
      }
      (
        Json(loc.row),
        Json(loc.column),
        Json(loc.columns),
        Json(loc.text_start),
        Json(loc.text_end),
        hit_json,
      )
    }
  }
  let match_json : Json = {
    "status": Json(status_code(snap.match_state.status)),
    "query": match snap.match_state.query {
      Some(q) => Json(q)
      None => Json::null()
    },
    "line": m_line,
    "start": m_start,
    "end": m_end,
    "visible": Json(snap.match_state.visible),
    "row": m_row,
    "column": m_col,
    "columns": m_cols,
    "textStart": m_tstart,
    "textEnd": m_tend,
    "hit": m_hit,
    "message": Json(
      status_message(
        snap.match_state.status,
        snap.match_state.visible,
        snap.evicted,
      ),
    ),
  }
  let rows_json : Array[Json] = snap.rows.map(r => {
    let spans_json : Array[Json] = r.spans.map(s => {
      "style": Json(s.style),
      "fg": Json(s.fg),
      "bold": Json(s.bold),
      "start": Json(s.start),
      "end": Json(s.end),
      "textStart": Json(s.text_start),
      "textEnd": Json(s.text_end),
      "column": Json(s.column),
      "columns": Json(s.columns),
    })
    let obj : Map[String, Json] = {
      "line": Json(r.line),
      "start": Json(r.start),
      "end": Json(r.end),
      "text": Json(r.text),
      "columns": Json(r.columns),
      "substituted": Json(r.substituted),
    }
    if snap.ansi {
      obj["spans"] = Json::array(spans_json)
    }
    Json::object(obj)
  })
  let root : Json = {
    "width": Json(snap.width),
    "height": Json(snap.height),
    "keepLines": Json(snap.keep_lines),
    "maxLineUnits": Json(snap.max_line_units),
    "ansi": Json(snap.ansi),
    "bytes": Json(snap.bytes.to_double()),
    "firstLine": Json(snap.first_line),
    "lastLine": Json(snap.last_line),
    "following": Json(snap.following),
    "evicted": Json(snap.evicted),
    "anchor": anchor_json,
    "match": match_json,
    "rows": Json::array(rows_json),
  }
  root.stringify()
}

///|
/// Recommended exit code for non-interactive runs:
/// 0 = ok, 1 = `--find` query was not found or its locked target was evicted.
pub fn LogReader::exit_code(self : LogReader) -> Int32 {
  match self.status {
    NotFound | Evicted(_) => 1
    NoQuery | Matched(_) => 0
  }
}

///|
/// Format a `@stream.Failure` with its byte offset for user diagnostics.
pub fn format_stream_error(err : @stream.Failure) -> String {
  match err {
    Invalid(at) => "invalid UTF-8 at byte \{at}"
    Incomplete(at, need) =>
      "incomplete UTF-8 at byte \{at} (missing \{need} byte(s))"
    Rejected(at) => "input rejected at byte \{at} (line exceeds max-line-units)"
  }
}

///|
fn emit_style(out : StringBuilder, fg : Int32, bold : Bool) -> Unit {
  if fg < 0 && !bold {
    out.write_string("\u{1b}[0m")
  } else if fg < 0 && bold {
    out.write_string("\u{1b}[0;1m")
  } else if bold {
    out.write_string("\u{1b}[0;1;38;5;\{fg}m")
  } else {
    out.write_string("\u{1b}[0;38;5;\{fg}m")
  }
}

///|
fn write_highlighted_slice(
  out : StringBuilder,
  text : String,
  start : Int32,
  end : Int32,
  fg : Int32,
  bold : Bool,
  hl_start : Int32,
  hl_end : Int32,
) -> Unit {
  if hl_start < 0 || hl_end <= start || hl_start >= end {
    emit_style(out, fg, bold)
    out.write_view(text[start:end])
    return
  }
  let a = hl_start.max(start)
  let b = hl_end.min(end)
  if start < a {
    emit_style(out, fg, bold)
    out.write_view(text[start:a])
  }
  if a < b {
    out.write_string("\u{1b}[0;1;7m")
    out.write_view(text[a:b])
  }
  if b < end {
    emit_style(out, fg, bold)
    out.write_view(text[b:end])
  }
}

///|
/// Render a full interactive TTY frame (exactly `height` content rows plus
/// 1 bottom status/key bar). Only validated SGR sequences generated by this
/// function are emitted; raw log controls are already neutralized in `row.text`.
pub fn LogReader::render_tty(
  self : LogReader,
  loading~ : Bool = false,
) -> String {
  let snap = self.snapshot()
  let out = StringBuilder()
  let (hl_row, hl_start, hl_end) = match snap.match_state.located {
    Some(loc) => (loc.row, loc.text_start, loc.text_end)
    None => (-1, -1, -1)
  }
  out.write_string("\u{1b}[H")
  for i in 0..<snap.height {
    out.write_string("\u{1b}[0m\u{1b}[2K")
    if i < snap.rows.length() {
      let r = snap.rows[i]
      let row_hl_start = if i == hl_row { hl_start } else { -1 }
      let row_hl_end = if i == hl_row { hl_end } else { -1 }
      if snap.ansi && !r.spans.is_empty() {
        for s in r.spans {
          write_highlighted_slice(
            out,
            r.text,
            s.text_start,
            s.text_end,
            s.fg,
            s.bold,
            row_hl_start,
            row_hl_end,
          )
        }
      } else {
        write_highlighted_slice(
          out,
          r.text,
          0,
          r.text.length(),
          -1,
          false,
          row_hl_start,
          row_hl_end,
        )
      }
    }
    out.write_string("\u{1b}[0m\r\n")
  }
  let status_part = match snap.match_state.status {
    NoQuery =>
      if snap.evicted {
        "EVICTED(anchor)"
      } else if snap.following {
        "TAIL"
      } else {
        "HISTORY"
      }
    NotFound => "NO MATCH"
    Matched(m) =>
      match snap.match_state.located {
        Some(loc) => "HIT L\{m.line}:\{m.start}@R\{loc.row}:C\{loc.column}"
        None => "HIT L\{m.line}:\{m.start}(off)"
      }
    Evicted(m) => "EVICTED L\{m.line}:\{m.start}"
  }
  let evict_flag = match snap.match_state.status {
    NoQuery | Evicted(_) => ""
    NotFound | Matched(_) => if snap.evicted { " [EVICTED]" } else { "" }
  }
  let load_flag = if loading { " [loading]" } else { "" }
  let note_flag = if !self.last_note.is_empty() {
    " " + sanitize_inline(self.last_note)
  } else {
    ""
  }
  let raw_bar = "[\{status_part}]\{evict_flag}\{load_flag} W\{snap.width} L\{snap.first_line}..\{snap.last_line}\{note_flag} | n:next m:hit j/k/PgUp/PgDn:scroll g:top G/f:tail q:quit"
  let clean_bar = sanitize_inline(raw_bar)
  let wrapped = @flow.wrap(clean_bar, width=snap.width)
  let clipped = if wrapped.is_empty() { "" } else { wrapped[0].text }
  out.write_string("\u{1b}[0;7m\u{1b}[2K")
  out.write_string(clipped)
  out.write_string("\u{1b}[0m")
  out.to_string()
}
