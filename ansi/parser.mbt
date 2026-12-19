///|
/// Maximum number of parameter code units buffered between `ESC [` and the
/// terminating byte. Longer runs are flushed verbatim so memory stays bounded.
let max_csi_params : Int32 = 64

///|
/// Visual style produced by the supported 7-bit SGR subset.
/// `fg` is `-1` for the default foreground color or `0..255` for an indexed color.
#derive(Eq, Debug)
pub struct Style {
  fg : Int32
  bold : Bool
}

///|
/// Default style with no foreground color and bold disabled.
pub fn default_style() -> Style {
  { fg: -1, bold: false, }
}

///|
/// A run of decoded text sharing one resolved style.
#derive(Eq, Debug)
pub struct Fragment {
  text : String
  style : Style
}

///|
priv enum State {
  Ground
  Esc
  Csi
}

///|
/// Streaming parser for the 7-bit `ESC [ ... m` SGR subset.
/// Unsupported, malformed, non-SGR, and truncated sequences are emitted verbatim
/// without changing style; downstream Viewport rendering handles control safety.
struct Parser {
  mut state : State
  mut style : Style
  esc : FixedArray[Int32]
  mut esc_len : Int32
}

///|
/// Start a new parser in the default style and ground state.
pub fn Parser::Parser() -> Parser {
  {
    state: Ground,
    style: default_style(),
    esc: FixedArray::make(max_csi_params + 2, 0),
    esc_len: 0,
  }
}

///|
/// Read one semicolon-delimited decimal SGR parameter from `esc[pos..<end]`.
/// Returns `(value, is_empty, next_pos, has_more)` or `None` when the numeric
/// value exceeds 255 (which is outside every supported SGR parameter and avoids
/// integer overflow).
fn read_param(
  esc : FixedArray[Int32],
  pos : Int32,
  end : Int32,
) -> (Int32, Bool, Int32, Bool)? {
  if pos == end {
    return Some((0, true, end, false))
  }
  if esc[pos] == 59 {
    return Some((0, true, pos + 1, true))
  }
  let mut val : Int32 = 0
  let mut i = pos
  while i < end && esc[i] != 59 {
    val = val * 10 + (esc[i] - 48)
    if val > 255 {
      return None
    }
    i += 1
  }
  if i < end {
    Some((val, false, i + 1, true))
  } else {
    Some((val, false, i, false))
  }
}

///|
/// Transactionally apply all parameters in `esc[start..<end]` onto `base`.
/// Returns `None` if any parameter is unsupported, incomplete, or out of range.
fn parse_sgr(
  esc : FixedArray[Int32],
  start : Int32,
  end : Int32,
  base : Style,
) -> Style? {
  let mut fg = base.fg
  let mut bold = base.bold
  let mut pos = start
  let mut more = true
  while more {
    match read_param(esc, pos, end) {
      None => return None
      Some((code, empty, next, has_more)) => {
        pos = next
        more = has_more
        if empty || code == 0 {
          fg = -1
          bold = false
        } else if code == 1 {
          bold = true
        } else if code == 22 {
          bold = false
        } else if code >= 30 && code <= 37 {
          fg = code - 30
        } else if code == 39 {
          fg = -1
        } else if code >= 90 && code <= 97 {
          fg = code - 82
        } else if code == 38 {
          if !more {
            return None
          }
          match read_param(esc, pos, end) {
            None => return None
            Some((mode, mode_empty, next2, more2)) => {
              if mode_empty || mode != 5 || !more2 {
                return None
              }
              match read_param(esc, next2, end) {
                None => return None
                Some((idx, idx_empty, next3, more3)) => {
                  if idx_empty {
                    return None
                  }
                  fg = idx
                  pos = next3
                  more = more3
                }
              }
            }
          }
        } else {
          return None
        }
      }
    }
  }
  Some({ fg, bold, })
}

///|
/// Feed a decoded Unicode chunk. Adjacent same-style text is merged into one
/// fragment. Any unfinished escape sequence is held (bounded) for the next call
/// or flushed by `finish`.
pub fn Parser::feed(self : Parser, input : String) -> Array[Fragment] {
  let out : Array[Fragment] = []
  let len = input.length()
  if len == 0 {
    return out
  }
  let mut buf : StringBuilder? = None
  let mut run_start : Int32 = -1

  fn ensure_buf() -> StringBuilder {
    match buf {
      Some(b) => b
      None => {
        let b = StringBuilder()
        buf = Some(b)
        b
      }
    }
  }

  fn stage_run(end : Int32) -> Unit {
    if run_start >= 0 && end > run_start {
      ensure_buf().write_view(input[run_start:end])
      run_start = -1
    }
  }

  fn flush_esc() -> Unit {
    if self.esc_len > 0 {
      let b = ensure_buf()
      for i in 0..<self.esc_len {
        b.write_char(self.esc[i].to_char().unwrap())
      }
      self.esc_len = 0
    }
  }

  fn commit_run(end : Int32) -> Unit {
    match buf {
      Some(b) => {
        if run_start >= 0 && end > run_start {
          b.write_view(input[run_start:end])
        }
        let text = b.to_string()
        if !text.is_empty() {
          out.push({ text, style: self.style, })
        }
        buf = None
        run_start = -1
      }
      None =>
        if run_start >= 0 && end > run_start {
          let text = if run_start == 0 && end == len {
            input
          } else {
            input[run_start:end].to_owned()
          }
          out.push({ text, style: self.style, })
          run_start = -1
        }
    }
  }

  for pos in 0..<len {
    let u = input[pos].to_int()
    match self.state {
      Ground =>
        if u == 27 {
          stage_run(pos)
          self.esc[0] = 27
          self.esc_len = 1
          self.state = Esc
        } else if run_start < 0 {
          run_start = pos
        }
      Esc =>
        if u == 91 {
          self.esc[1] = 91
          self.esc_len = 2
          self.state = Csi
        } else if u == 27 {
          flush_esc()
          self.esc[0] = 27
          self.esc_len = 1
        } else {
          flush_esc()
          self.state = Ground
          run_start = pos
        }
      Csi =>
        if u == 27 {
          flush_esc()
          self.esc[0] = 27
          self.esc_len = 1
          self.state = Esc
        } else if u == 109 {
          match parse_sgr(self.esc, 2, self.esc_len, self.style) {
            Some(next_style) => {
              self.esc_len = 0
              self.state = Ground
              if next_style != self.style {
                commit_run(pos)
                self.style = next_style
              }
            }
            None => {
              flush_esc()
              self.state = Ground
              run_start = pos
            }
          }
        } else if (u >= 48 && u <= 57) || u == 59 {
          if self.esc_len - 2 >= max_csi_params {
            flush_esc()
            self.state = Ground
            run_start = pos
          } else {
            self.esc[self.esc_len] = u
            self.esc_len += 1
          }
        } else {
          flush_esc()
          self.state = Ground
          run_start = pos
        }
    }
  }
  commit_run(len)
  out
}

///|
/// Emit any unfinished control sequence with the current style and reset the
/// parser back to its initial state.
pub fn Parser::finish(self : Parser) -> Array[Fragment] {
  let out : Array[Fragment] = []
  if self.esc_len > 0 {
    let b = StringBuilder(capacity=self.esc_len)
    for i in 0..<self.esc_len {
      b.write_char(self.esc[i].to_char().unwrap())
    }
    out.push({ text: b.to_string(), style: self.style, })
  }
  self.state = Ground
  self.esc_len = 0
  self.style = default_style()
  out
}

///|
/// Encode this palette for Viewport::try_append(style=...). Zero means default.
pub fn Style::id(self : Style) -> Int32 {
  self.fg + 1 + (if self.bold { 512 } else { 0 })
}

///|
/// Interpret an ID using this palette. Foreign IDs outside the encoding fail.
pub fn style_of(id : Int32) -> Style? {
  if id < 0 || id > 768 || (id > 256 && id < 512) {
    return None
  }
  Some({ fg: (id & 511) - 1, bold: id >= 512, })
}

///|
/// Create a palette entry from checked values. Use -1 for default.
pub fn palette(fg~ : Int32, bold~ : Bool = false) -> Style? {
  if fg < -1 || fg > 255 {
    None
  } else {
    Some({ fg, bold, })
  }
}
