///|
/// One stream of UTF-8 or complete strings, with SGR controls removed
/// from source coordinates. Use a separate reader for each source.
/// An error consumes none of the current call, including partial controls.
struct Reader {
  mut decoder : @stream.Decoder
  mut parser : Parser
}

///|
pub fn Reader::Reader() -> Reader {
  { decoder: @stream.Decoder(), parser: Parser(), }
}

///|
/// Accepted bytes only. Direct strings do not advance this offset.
pub fn Reader::position(self : Reader) -> Int64 {
  self.decoder.position()
}

///|
/// Check for an unfinished UTF-8 scalar without flushing SGR state.
pub fn Reader::check_utf8(self : Reader) -> Result[Unit, @stream.Failure] {
  self.decoder.finish()
}

///|
/// No mutable buffers are shared with the speculative parser.
fn Parser::snapshot(self : Parser) -> Parser {
  let next = Parser()
  next.style = self.style
  next.state = self.state
  next.esc_len = self.esc_len
  for i in 0..<self.esc_len {
    next.esc[i] = self.esc[i]
  }
  next
}

///|
fn Reader::commit(
  self : Reader,
  view : @flow.Viewport,
  chunk : String?,
  limit : Int32,
) -> Result[Unit, @stream.Failure] {
  let next = self.parser.snapshot()
  let pieces = match chunk {
    Some(text) => next.feed(text)
    None => next.finish()
  }
  let runs : Array[@flow.Run] = pieces.map(f => {
    text: f.text,
    style: f.style.id(),
  })
  if !view.try_append_runs(runs, max_line_units=limit) {
    return Err(@stream.Rejected(self.position()))
  }
  self.parser = next
  Ok(())
}

///|
/// Decode bytes, parse SGR and append visible source in one transaction.
/// Retry the entire chunk after a decoding error or a source limit.
pub fn Reader::push_to(
  self : Reader,
  view : @flow.Viewport,
  data : BytesView,
  max_line_units~ : Int32 = 2147483646,
) -> Result[Unit, @stream.Failure] {
  let decoder = self.decoder.copy()
  match decoder.push(data) {
    Err(e) => Err(e)
    Ok(text) =>
      match self.commit(view, Some(text), max_line_units) {
        Err(e) => Err(e)
        Ok(_) => {
          self.decoder = decoder
          Ok(())
        }
      }
  }
}

///|
/// Submit decoded scalars. These may complete a pending SGR but cannot
/// interrupt a partially decoded scalar.
pub fn Reader::append_to(
  self : Reader,
  view : @flow.Viewport,
  text : String,
  max_line_units~ : Int32 = 2147483646,
) -> Result[Unit, @stream.Failure] {
  match self.check_utf8() {
    Err(e) => Err(e)
    Ok(_) => self.commit(view, Some(text), max_line_units)
  }
}

///|
/// At EOF flush unfinished escapes as literal text and reset the palette.
/// A failed flush is retryable. The byte counter is cumulative.
pub fn Reader::finish_to(
  self : Reader,
  view : @flow.Viewport,
  max_line_units~ : Int32 = 2147483646,
) -> Result[Unit, @stream.Failure] {
  match self.check_utf8() {
    Err(e) => Err(e)
    Ok(_) => self.commit(view, None, max_line_units)
  }
}
