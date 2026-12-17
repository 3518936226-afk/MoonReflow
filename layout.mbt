///|
/// A display row with a half-open UTF-16 interval in its original hard line.
/// Tabs are expanded. A control or glyph wider than the window becomes '?'.
/// The input can be read back through Viewport::source.
#derive(Eq, Debug)
pub struct Row {
  line : Int32
  start : Int32
  end : Int32
  text : String
  columns : Int32
  substituted : Bool
}

///|
priv struct Policy {
  width : Int32
  tab : Int32
  wide : Bool
}

///|
fn policy(width : Int32, tab : Int32, wide : Bool) -> Policy {
  {
    width: width.clamp(min=1, max=1_048_576),
    tab: tab.clamp(min=1, max=256),
    wide,
  }
}

///|
/// Mutable state at the right edge of a hard line. Only the open grapheme
/// can change width after an append. Its previous wrapping decision is
/// reversible in constant time, even for a long run of combining marks.
priv struct Wrap {
  mut policy : Policy
  mut projection : Projection?
  mut plain : Bool
  scanner : @cells.Scanner
  starts : Array[Int32]
  widths : Array[Int32]
  mut size : Int32
  mut cluster : Int32
  mut before : Int32
  mut broke : Bool
  mut kind : Int32
  mut special : Bool
}

///|
fn Wrap::new(p : Policy) -> Wrap {
  {
    projection: None,
    plain: false,
    policy: p,
    scanner: @cells.Scanner(ambiguous_wide=p.wide),
    starts: [0],
    widths: [0],
    size: 0,
    cluster: 0,
    before: 0,
    broke: false,
    kind: 0,
    special: false,
  }
}

///|
/// 0 for plain text, 1 for a tab, 2 for controls that must not reach a TTY.
fn kind(ch : Char) -> Int32 {
  let c = ch.to_int()
  if c == 9 {
    1
  } else if c < 32 ||
    c == 0x61c ||
    c == 0x200e ||
    c == 0x200f ||
    (c >= 127 && c <= 159) ||
    (c >= 0x2028 && c <= 0x202e) ||
    (c >= 0x2066 && c <= 0x2069) {
    2
  } else {
    0
  }
}

///|
fn advance(p : Policy, k : Int32, column : Int32, cells : Int32) -> Int32 {
  if k == 1 {
    let col = if column == p.width { 0 } else { column }
    (p.tab - col % p.tab).min(p.width - col)
  } else if k == 2 || cells > p.width {
    1
  } else {
    cells
  }
}

///|
fn Wrap::feed(self : Wrap, text : String) -> Unit {
  if self.plain {
    if text.is_empty() {
      return
    }
    if self.size == 0 || printable_ascii(text) {
      ignore(self.scanner.push(text.get_char(text.length() - 1).unwrap()))
      self.size += text.length()
      self.cluster = self.size - 1
      return
    }
    self.promote()
  }
  if self.projection is Some(_) && self.size > 2_097_152 - text.length() {
    self.projection = None
  }
  for ch in text {
    let fresh = self.scanner.push(ch)
    if fresh {
      self.before = self.widths[self.widths.length() - 1]
      self.cluster = self.size
      self.kind = kind(ch)
    } else if self.broke {
      // Reconsider the provisional last cluster, keeping the previous row.
      ignore(self.starts.pop())
      ignore(self.widths.pop())
    }
    let raw = self.scanner.width()
    if self.kind != 0 || raw > self.policy.width {
      self.special = true
    }
    let n = advance(self.policy, self.kind, self.before, raw)
    self.broke = self.before > 0 && self.before + n > self.policy.width
    if self.broke {
      // A VS16 or second regional indicator can move a previously fitting cluster.
      self.widths[self.widths.length() - 1] = self.before
      self.starts.push(self.cluster)
      self.widths.push(n)
    } else {
      self.widths[self.widths.length() - 1] = self.before + n
    }
    self.size += ch.utf16_len()
    if self.projection is Some(tape) {
      if self.kind != 0 || raw > 2 {
        self.projection = None
      } else {
        tape.record(fresh, self.cluster, self.size, raw)
      }
    }
  }
}

///|
fn Wrap::end(self : Wrap, i : Int32) -> Int32 {
  if i + 1 == self.count() {
    self.size
  } else {
    self.start(i + 1)
  }
}

///|
fn paint(raw : String, p : Policy) -> (String, Bool) {
  let out = StringBuilder()
  let mut col = 0
  let mut changed = false
  let ends = @cells.boundaries(raw)
  for i in 1..<ends.length() {
    let start = ends[i - 1]
    let unit = raw[start:ends[i]]
    let first = raw.get_char(start).unwrap()
    let k = kind(first)
    let w = @cells.columns(unit.to_owned(), ambiguous_wide=p.wide)
    let n = advance(p, k, col, w)
    if k == 1 {
      out.write_string(String::make(n, ' '))
    } else if k == 2 || w > p.width {
      out.write_char('?')
      changed = true
    } else {
      out.write_view(unit)
    }
    col += n
  }
  (out.to_string(), changed)
}

///|
fn Wrap::materialize(self : Wrap, line : Int32, i : Int32, raw : String) -> Row {
  let (text, substituted) = if self.special {
    paint(raw, self.policy)
  } else {
    (raw, false)
  }
  {
    line,
    start: self.start(i),
    end: self.end(i),
    text,
    columns: if self.plain {
      raw.length()
    } else {
      self.widths[i]
    },
    substituted,
  }
}

///|
/// Split on CR, LF or CRLF and greedily pack whole graphemes by terminal
/// column. A final newline creates an empty hard line. This eager operation
/// also serves as the full-layout baseline. Width is clamped to 1..1048576,
/// tab stops to 1..256. An expansion ends at the current right margin.
pub fn wrap(
  text : String,
  width~ : Int32,
  tab_stop~ : Int32 = 8,
  ambiguous_wide~ : Bool = false,
) -> Array[Row] {
  let p = policy(width, tab_stop, ambiguous_wide)
  let rows = []
  let mut line = 0
  fn emit(raw : String) -> Unit {
    let index = Wrap::new(p)
    index.feed(raw)
    for i in 0..<index.starts.length() {
      let piece = raw[index.starts[i]:index.end(i)].to_owned()
      rows.push(index.materialize(line, i, piece))
    }
    line += 1
  }
  let mut start = 0
  let mut pos = 0
  while pos < text.length() {
    let c = text[pos].to_int()
    if c == 10 || c == 13 {
      emit(text[start:pos].to_owned())
      if c == 13 && pos + 1 < text.length() && text[pos + 1].to_int() == 10 {
        pos += 1
      }
      start = pos + 1
    }
    pos += 1
  }
  emit(text[start:].to_owned())
  rows
}
