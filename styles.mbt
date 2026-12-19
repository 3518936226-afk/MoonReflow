///|
/// Half-open source and painted UTF-16 ranges plus the covered screen cells.
/// Style IDs are opaque to the engine. Zero means the host's default.
#derive(Eq, Debug)
pub struct Span {
  style : Int32
  start : Int32
  end : Int32
  text_start : Int32
  text_end : Int32
  column : Int32
  columns : Int32
}

///|
/// Empty rows have no spans. Otherwise the spans partition row.text.
#derive(Eq, Debug)
pub struct StyledRow {
  row : Row
  spans : Array[Span]
}

///|
/// Replay exactly like Patch, including style-only invalidations.
#derive(Eq, Debug)
pub struct StyledPatch {
  shift : Int32
  length : Int32
  updates : Array[(Int32, StyledRow)]
}

///|
/// Sparse, ordered source intervals. Zero is represented by a gap.
priv struct Band {
  start : Int32
  end : Int32
  style : Int32
}

///|
fn add_band(
  bands : Array[Band],
  start : Int32,
  end : Int32,
  style : Int32,
) -> Unit {
  if start >= end || style == 0 {
    return
  }
  if bands.last() is Some(b) && b.end == start && b.style == style {
    bands[bands.length() - 1] = { start: b.start, end, style, }
  } else {
    bands.push({ start, end, style, })
  }
}

///|
fn Store::color_tail(self : Store, n : Int32, style : Int32) -> Unit {
  if style == 0 || n == 0 {
    return
  }
  let bands = match self.colors.get(self.last) {
    Some(existing) => existing
    None => {
      let out = []
      self.colors[self.last] = out
      out
    }
  }
  add_band(bands, self.tail.size, self.tail.size + n, style)
}

///|
/// Splice once, outside the layout cache. Rebuild only this line's runs.
fn Store::splice_style(
  self : Store,
  line : Int32,
  start : Int32,
  end : Int32,
  n : Int32,
  style : Int32,
) -> Unit {
  if style == 0 && !self.colors.contains(line) {
    return
  }
  let old = self.colors.get_or_default(line, [])
  let out = []
  let shift = n - (end - start)
  for b in old {
    if b.start >= start {
      break
    }
    add_band(out, b.start, b.end.min(start), b.style)
  }
  add_band(out, start, start + n, style)
  for b in old {
    if b.end > end {
      add_band(out, b.start.max(end) + shift, b.end + shift, b.style)
    }
  }
  if out.is_empty() {
    self.colors.remove(line)
  } else {
    self.colors[line] = out
  }
}

///|
/// Change the style of a whole-grapheme interval without relayout.
/// Invalid ranges leave text, colors and anchors intact.
pub fn Viewport::restyle(
  self : Viewport,
  line~ : Int32,
  start~ : Int32,
  end~ : Int32,
  style~ : Int32,
) -> Bool {
  guard start >= 0 &&
    end >= start &&
    self.source(line) is Some(src) &&
    end <= src.length() &&
    edit_boundaries(src, start, end) else {
    return false
  }
  if start < end {
    self.generation += 1L
    self.store.splice_style(line, start, end, end - start, style)
  }
  true
}

///|
fn Viewport::spans(self : Viewport, row : Row) -> Array[Span] {
  if row.start == row.end {
    return []
  }
  guard self.store.colors.get(row.line) is Some(bands) else {
    return [
      {
        style: 0,
        start: row.start,
        end: row.end,
        text_start: 0,
        text_end: row.text.length(),
        column: 0,
        columns: row.columns,
      },
    ]
  }
  let mut lo = 0
  let mut hi = bands.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    if bands[mid].end <= row.start {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  let raw = self.store.range(row.line, row.start, row.end)
  let out : Array[Span] = []
  let mut shown = 0
  let mut first = row.start
  let mut begin = 0
  let mut column = 0
  let mut active = 0
  fn close(end : Int32, right : Int32) -> Unit {
    out.push({
      style: active,
      start: first,
      end,
      text_start: begin,
      text_end: shown,
      column,
      columns: right - column,
    })
  }
  each_cell(raw, self.policy, (a, b, x, n, mode, separate) => {
    let pos = row.start + a
    while lo < bands.length() && bands[lo].end <= pos {
      lo += 1
    }
    let style = if lo < bands.length() && bands[lo].start <= pos {
      bands[lo].style
    } else {
      0
    }
    if style != active {
      if pos > first {
        close(pos, x)
      }
      first = pos
      begin = shown
      column = x
      active = style
    }
    // Attach a display-only separator to the following paint span.
    if separate {
      shown += 1
    }
    shown += if mode == 0 { b - a } else { n }
    true
  })
  close(row.end, row.columns)
  out
}

///|
/// Each cluster takes the style on its first scalar, even across chunks.
/// The style table is retained with the source and recycled on eviction.
pub fn Viewport::styled_rows(self : Viewport) -> Array[StyledRow] {
  self.rows().map(row => { row, spans: self.spans(row), })
}

///|
/// Optimize one vertical translation over equal text, geometry and style.
pub fn diff_styled(
  previous : ArrayView[StyledRow],
  current : ArrayView[StyledRow],
  allow_shift~ : Bool = true,
) -> StyledPatch {
  let (shift, updates) = frame_changes(previous, current, allow_shift, r => {
    r.row
  })
  { shift, length: current.length(), updates, }
}
