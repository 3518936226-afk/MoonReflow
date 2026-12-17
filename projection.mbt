///|
/// The end offset at every legal cumulative cell count. -1 marks the
/// interior of a two-cell grapheme. Zero-width units extend the preceding
/// offset. Only one long mixed line per view can own this extra table.
priv struct Projection {
  ends : Array[Int32]
  mut base : Int32
}

///|
fn Projection::record(
  self : Projection,
  fresh : Bool,
  first : Int32,
  last : Int32,
  width : Int32,
) -> Unit {
  if fresh {
    self.base = self.ends.length() - 1
  } else {
    self.ends.truncate(self.base + 1)
    self.ends[self.base] = first
  }
  if width == 0 {
    self.ends[self.base] = last
  } else {
    if width == 2 {
      self.ends.push(-1)
    }
    self.ends.push(last)
  }
}

///|
fn printable_ascii(s : String) -> Bool {
  for i in 0..<s.length() {
    let c = s[i].to_int()
    if c < 32 || c > 126 {
      return false
    }
  }
  true
}

///|
fn Wrap::count(self : Wrap) -> Int32 {
  if self.plain {
    1 + (self.size - 1) / self.policy.width
  } else {
    self.starts.length()
  }
}

///|
fn Wrap::start(self : Wrap, i : Int32) -> Int32 {
  if self.plain {
    i * self.policy.width
  } else {
    self.starts[i]
  }
}

///|
fn Wrap::locate(self : Wrap, offset : Int32) -> Int32 {
  if self.plain {
    (offset / self.policy.width).min(self.count() - 1)
  } else {
    floor_index(self.starts, offset)
  }
}

///|
/// Promote an ASCII prefix to explicit rows at most once when a later
/// chunk introduces non-ASCII content. Retain the last digit/selector state.
fn Wrap::promote(self : Wrap) -> Unit {
  let w = self.policy.width
  let n = self.count()
  self.starts.clear()
  self.widths.clear()
  for j in 0..<n {
    self.starts.push(j * w)
    self.widths.push(w.min(self.size - j * w))
  }
  let used = self.widths[n - 1]
  self.broke = used == 1 && n > 1
  self.before = if self.broke { w } else { used - 1 }
  self.plain = false
}

///|
/// A cold scan is required for column-dependent tabs, one-column
/// replacement, or lines outside our accelerator's memory budget.
fn Wrap::project(self : Wrap, p : Policy) -> Bool {
  if self.policy.width == p.width {
    return true
  }
  if self.plain {
    self.policy = p
    return true
  }
  guard self.projection is Some(tape) && p.width >= 2 else { return false }
  self.policy = p
  self.widths.clear()
  self.starts.truncate(1)
  let total = tape.ends.length() - 1
  let mut col = 0
  while total - col > p.width {
    let limit = col + p.width
    let edge = if tape.ends[limit] < 0 { limit - 1 } else { limit }
    self.widths.push(edge - col)
    self.starts.push(tape.ends[edge])
    col = edge
  }
  self.widths.push(total - col)
  let i = self.starts.length() - 1
  self.broke = i > 0 && self.cluster == self.starts[i]
  self.before = if self.broke {
    self.widths[i - 1]
  } else {
    self.widths[i] - self.scanner.width()
  }
  true
}

///|
/// Retain the largest eligible line. The map is bounded by two extra
/// Int32 entries per UTF-16 unit and drops on a width-dependent unit.
fn Viewport::consider(
  self : Viewport,
  id : Int32,
  current : Wrap,
  n : Int32,
) -> Unit {
  if n < 1024 || n > 2_097_152 || self.policy.width == 1 {
    return
  }
  if self.hot_id >= 0 && self.hot_id != id {
    if self.cache[self.hot_id % self.cache.length()] is Some(slot) &&
      slot.id == self.hot_id &&
      slot.index.projection is Some(_) {
      if slot.index.size > n {
        return
      }
      slot.index.projection = None
    }
  }
  self.hot_id = id
  current.projection = Some({ ends: [0], base: 0, })
}
