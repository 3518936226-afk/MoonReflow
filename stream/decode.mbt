///|
/// Byte offsets are zero-based. Invalid points to the first byte proving
/// an encoding error. Incomplete carries the starting offset of the
/// unfinished scalar and the number of continuation bytes still needed.
/// Rejected points to the start of a chunk rejected by the viewport.
#derive(Eq, Debug)
pub(all) enum Failure {
  Invalid(Int64)
  Incomplete(Int64, Int32)
  Rejected(Int64)
}

///|
/// RFC 3629 scalar decoder. Keeps at most three incomplete bytes as
/// numeric state, never any caller buffer. U+FEFF is preserved.
struct Decoder {
  mut offset : Int64
  mut start : Int64
  mut code : Int32
  mut left : Int32
  mut lo : Int32
  mut hi : Int32
}

///|
/// Start a new UTF-8 stream. Use one decoder per independent byte stream.
pub fn Decoder::Decoder() -> Decoder {
  { offset: 0L, start: 0L, code: 0, left: 0, lo: 128, hi: 191, }
}

///|
/// Number of bytes accepted, including an incomplete trailing sequence.
pub fn Decoder::position(self : Decoder) -> Int64 {
  self.offset
}

///|
/// Check the end of input without consuming state. A truncated sequence
/// can still be completed by a later call.
pub fn Decoder::finish(self : Decoder) -> Result[Unit, Failure] {
  if self.left == 0 {
    Ok(())
  } else {
    Err(Incomplete(self.start, self.left))
  }
}

///|
/// The first continuation byte rules reject overlong forms, encoded
/// surrogates and values above U+10FFFF as soon as they become knowable.
/// Commit once both validation and optional admission have succeeded.
fn Decoder::accept(
  self : Decoder,
  data : BytesView,
  target : @flow.Viewport?,
  limit : Int32,
) -> Result[String, Failure] {
  let mut code = self.code
  let mut left = self.left
  let mut start = self.start
  let mut lo = self.lo
  let mut hi = self.hi
  let result = StringBuilder(capacity=data.length())
  for i in 0..<data.length() {
    let b = data[i].to_int()
    if left > 0 {
      if b < lo || b > hi {
        return Err(Invalid(self.offset + i.to_int64()))
      }
      lo = 128
      hi = 191
      code = (code << 6) | (b & 63)
      left -= 1
      if left == 0 {
        result.write_char(code.to_char().unwrap())
      }
    } else if b < 128 {
      result.write_char(data[i].to_char())
    } else {
      start = self.offset + i.to_int64()
      if b >= 194 && b <= 223 {
        code = b & 31
        left = 1
      } else if b >= 224 && b <= 239 {
        code = b & 15
        left = 2
        if b == 224 {
          lo = 160
        }
        if b == 237 {
          hi = 159
        }
      } else if b >= 240 && b <= 244 {
        code = b & 7
        left = 3
        if b == 240 {
          lo = 144
        }
        if b == 244 {
          hi = 143
        }
      } else {
        return Err(Invalid(start))
      }
    }
  }
  let text = result.to_string()
  if target is Some(view) && !view.try_append(text, max_line_units=limit) {
    return Err(Rejected(self.offset))
  }
  self.code = code
  self.left = left
  self.start = start
  self.lo = lo
  self.hi = hi
  self.offset += data.length().to_int64()
  Ok(text)
}

///|
/// Return complete scalars in a chunk. On error the whole call rolls back.
/// Call finish at EOF to detect a truncated final scalar.
pub fn Decoder::push(
  self : Decoder,
  data : BytesView,
) -> Result[String, Failure] {
  self.accept(data, None, 0)
}

///|
/// Decode and append atomically. On any failure neither the decoder nor
/// the viewport moves. Retry the complete chunk after correcting it.
pub fn Decoder::append_to(
  self : Decoder,
  view : @flow.Viewport,
  data : BytesView,
  max_line_units~ : Int32 = 2147483646,
) -> Result[Unit, Failure] {
  match self.accept(data, Some(view), max_line_units) {
    Ok(_) => Ok(())
    Err(e) => Err(e)
  }
}

///|
/// Fork the scalar decoder with the same offset and partial scalar.
/// The copy shares no mutable state or input buffers with the original.
pub fn Decoder::copy(self : Decoder) -> Decoder {
  {
    offset: self.offset,
    start: self.start,
    code: self.code,
    left: self.left,
    lo: self.lo,
    hi: self.hi,
  }
}
