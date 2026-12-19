///|
/// A streaming extended grapheme segmenter. Feed complete Unicode scalars
/// in logical order. A boundary is reported *before* the current scalar.
struct Scanner {
  mut prev : Int32
  mut ri_odd : Bool
  mut pict : Int32
  mut indic : Int32
  mut cells : Int32
  mut variant : Bool
  ambiguous_wide : Bool
}

///|
/// Begin at the start of text (UAX #29 GB1).
pub fn Scanner::Scanner(ambiguous_wide~ : Bool = false) -> Scanner {
  {
    prev: -1,
    ri_odd: false,
    pict: 0,
    indic: 0,
    cells: 0,
    variant: false,
    ambiguous_wide,
  }
}

///|
fn property(code : Int32) -> Int32 {
  if code >= 32 && code <= 126 {
    return if code == 35 || code == 42 || (code >= 48 && code <= 57) {
      1024
    } else {
      0
    }
  }
  let page = page_map[code >> 16][(code >> 8) & 255].to_int()
  masks[pages[page][code & 255].to_int()]
}

///|
/// GB3..GB999. The three history summaries suffice for the non-local
/// rules. Pict tracks EP Extend* (1) and that prefix followed by ZWJ (2).
/// Indic tracks a consonant (1) and whether a linker has occurred (2).
pub fn Scanner::push(self : Scanner, ch : Char) -> Bool {
  let prop = property(ch.to_int())
  let g = prop & 15
  let p = self.prev
  let incb = (prop >> 4) & 3
  let ep = (prop & 64) != 0
  let boundary = if p < 0 {
    true
  } else if p == 1 && g == 2 {
    false
  } else if (p >= 1 && p <= 3) || (g >= 1 && g <= 3) {
    true
  } else if p == 9 && (g == 9 || g == 10 || g == 12 || g == 13) {
    false
  } else if (p == 12 || p == 10) && (g == 10 || g == 11) {
    false
  } else if (p == 13 || p == 11) && g == 11 {
    false
  } else if g == 4 || g == 5 || g == 8 || p == 7 {
    false
  } else if incb == 1 && self.indic == 2 {
    false
  } else if ep && self.pict == 2 {
    false
  } else {
    !(g == 6 && self.ri_odd)
  }
  if boundary {
    self.cells = 0
  }
  let code = ch.to_int()
  if code == 0xfe0f && self.variant {
    self.cells = 2
  } else if code >= 0x1f3fb && code <= 0x1f3ff {
    self.cells = 2
  } else if code == 0xff9e || code == 0xff9f {
    self.cells += 1
  } else if g == 6 {
    self.cells = if self.ri_odd { 2 } else { 1 }
  } else if (prop & 128) == 0 &&
    g != 4 &&
    g != 5 &&
    !(code >= 0x1160 && code <= 0x11ff) &&
    !(code >= 0xd7b0 && code <= 0xd7c6) &&
    !(code >= 0xd7cb && code <= 0xd7fb) {
    let double = (prop & 256) != 0 || (self.ambiguous_wide && (prop & 512) != 0)
    self.cells = self.cells.max(if double { 2 } else { 1 })
  }
  self.variant = (prop & 1024) != 0
  self.prev = g
  self.ri_odd = g == 6 && !self.ri_odd
  self.pict = if ep {
    1
  } else if self.pict == 1 && g == 4 {
    1
  } else if self.pict == 1 && g == 5 {
    2
  } else {
    0
  }
  self.indic = if incb == 1 {
    1
  } else if incb == 3 && self.indic != 0 {
    2
  } else if incb == 2 {
    self.indic
  } else {
    0
  }
  boundary
}

///|
/// All valid extended grapheme boundaries, expressed as UTF-16 offsets.
/// Empty text has exactly one boundary.
pub fn boundaries(text : String) -> Array[Int32] {
  let out = []
  let scanner = Scanner()
  let mut offset = 0
  for ch in text {
    if scanner.push(ch) {
      out.push(offset)
    }
    offset += ch.utf16_len()
  }
  out.push(offset)
  out
}

///|
/// Provisional width of the last cluster in terminal cells. A following
/// variation selector can still change it. Controls contribute zero here.
pub fn Scanner::width(self : Scanner) -> Int32 {
  self.cells
}

///|
/// Sum cluster widths. Tab expansion and visible control replacement
/// belong to the viewport, which knows the current column.
pub fn columns(text : String, ambiguous_wide~ : Bool = false) -> Int32 {
  let scanner = Scanner(ambiguous_wide~)
  let mut count = 0
  for ch in text {
    let last = scanner.width()
    if scanner.push(ch) {
      count += last
    }
  }
  count + scanner.width()
}
