///|
priv struct Slot {
  id : Int32
  index : Wrap
}

///|
/// A terminal transcript. The view starts at the live tail. Input is
/// retained as source lines. Wrapping is demand-driven and cache-bounded.
struct Viewport {
  store : Store
  mut policy : Policy
  mut height : Int32
  cache : FixedArray[Slot?]
  mut directory : Directory?
  mut hot_id : Int32
  mut focus : Anchor?
  mut evicted : Bool
  mut generation : Int64
  mut scanned : Int64
  mut builds : Int64
}

///|
/// Width and height are clamped to 1..1048576. The retention limit
/// includes the active line. Cache entries count hard lines.
pub fn Viewport::Viewport(
  width~ : Int32,
  height~ : Int32,
  tab_stop~ : Int32 = 8,
  ambiguous_wide~ : Bool = false,
  keep_lines~ : Int32 = 2147483647,
  cache_lines~ : Int32 = 512,
) -> Viewport {
  {
    store: Store::new(keep_lines.max(1)),
    policy: policy(width, tab_stop, ambiguous_wide),
    height: height.clamp(min=1, max=1_048_576),
    cache: FixedArray::make(cache_lines.clamp(min=1, max=65536), None),
    hot_id: -1,
    directory: None,
    focus: None,
    evicted: false,
    generation: 0L,
    scanned: 0L,
    builds: 0L,
  }
}

///|
/// Append decoded Unicode. CRLF is one break even across calls. Empty
/// appends have no effect. No layout is computed until it is requested.
pub fn Viewport::append(self : Viewport, text : String) -> Unit {
  // The infallible convenience call requires representable source IDs.
  // Hosts processing an unbounded feed should use try_append.
  guard self.try_append(text) else {
    abort("MoonReflow: input exceeds Int32 coordinates")
  }
}

///|
/// Preflight and atomically append untrusted decoded input. A rejected
/// chunk changes neither history, CR state, cache nor reading position.
/// The limit is measured on the current line and any lines extended or
/// opened by this call, including incomplete final graphemes.
pub fn Viewport::try_append(
  self : Viewport,
  text : String,
  style~ : Int32 = 0,
  max_line_units~ : Int32 = 2147483646,
) -> Bool {
  if !self.store.fits(text, max_line_units.min(2147483646)) {
    return false
  }
  if text.is_empty() {
    return true
  }
  let old = self.first_line()
  self.store.append(text, style)
  self.after_append(old)
  true
}

///|
/// A decoded source fragment and a host-owned style ID. Runs may split
/// a grapheme or a CRLF pair. A grapheme keeps the first scalar's ID.
pub(all) struct Run {
  text : String
  style : Int32
}

///|
/// Apply all runs or none, even when early runs would evict old lines.
/// Limits apply to decoded text, not the size of a transport envelope.
pub fn Viewport::try_append_runs(
  self : Viewport,
  runs : ArrayView[Run],
  max_line_units~ : Int32 = 2147483646,
) -> Bool {
  let cap = max_line_units.min(2147483646)
  if self.store.tail.size > cap {
    return false
  }
  if runs.length() == 1 {
    return self.try_append(
      runs[0].text,
      style=runs[0].style,
      max_line_units=cap,
    )
  }
  if runs.is_empty() {
    return true
  }
  let cursor = self.store.admission()
  for run in runs {
    if !cursor.accept(run.text, cap) {
      return false
    }
  }
  let old = self.first_line()
  for run in runs {
    self.store.append(run.text, run.style)
  }
  self.after_append(old)
  true
}

///|
/// Compare this token for equality only on the same viewport. A changed
/// value means visible rows, styles or navigation state may have changed.
/// Pinning the same anchor again only advances it to acknowledge eviction.
/// Layout work and indexing alone do not advance the token. Host theme
/// changes and work counters are outside this contract.
pub fn Viewport::revision(self : Viewport) -> Int64 {
  self.generation
}

///|
fn Viewport::after_append(self : Viewport, old : Int32) -> Unit {
  self.generation += 1L
  let first = self.first_line()
  if self.directory is Some(d) && first > old && first >= d.next {
    self.directory = None
  }
  let removed = first - old
  if removed >= self.cache.length() {
    for i in 0..<self.cache.length() {
      if self.cache[i] is Some(entry) && entry.id < first {
        self.cache[i] = None
      }
    }
  } else if removed > 0 {
    for id in old..<first {
      let i = id % self.cache.length()
      if self.cache[i] is Some(entry) && entry.id < first {
        self.cache[i] = None
      }
    }
  }
  if self.focus is Some(a) && a.line < self.first_line() {
    self.focus = Some({ line: self.first_line(), offset: 0, at: 0, })
    self.evicted = true
  }
}

///|
/// The first retained hard line ID, initially zero.
pub fn Viewport::first_line(self : Viewport) -> Int32 {
  self.store.first()
}

///|
/// The active hard line ID, including an empty line after a trailing break.
pub fn Viewport::last_line(self : Viewport) -> Int32 {
  self.store.last
}

///|
/// Original text without the line terminator, or None for an absent ID.
pub fn Viewport::source(self : Viewport, line : Int32) -> String? {
  if line < self.first_line() || line > self.last_line() {
    return None
  }
  if line == self.last_line() {
    Some(self.store.tail.all())
  } else {
    Some(self.store.lines[line % self.store.capacity])
  }
}

///|
/// Cumulative UTF-16 units passed into wrapping and number of fresh
/// hard-line layouts. Frame construction and ingestion are separate costs.
pub fn Viewport::work(self : Viewport) -> (Int64, Int64) {
  (self.scanned, self.builds)
}

///|
fn Viewport::index(self : Viewport, line : Int32) -> Wrap {
  let slot = line % self.cache.length()
  let mut eligible_prefix = -1
  let result = match self.cache[slot] {
    Some(entry) if entry.id == line && entry.index.project(self.policy) =>
      entry.index
    _ => {
      if self.cache[slot] is Some(old) && old.id == line && old.index.portable {
        eligible_prefix = old.index.size
      }
      let index = Wrap::new(self.policy)
      self.cache[slot] = Some({ id: line, index, })
      self.builds += 1L
      index
    }
  }
  let size = self.store.length(line)
  if result.size < size {
    let text = self.store.range(line, result.size, size)
    if result.size == 0 && size >= 256 {
      if printable_ascii(text) {
        result.plain = true
      } else if eligible_prefix >= 0 {
        self.consider(line, result, size, eligible_prefix == size)
      }
    }
    self.scanned += text.length().to_int64()
    result.feed(text)
  }
  result
}

///|
fn Viewport::row(self : Viewport, line : Int32, index : Wrap, i : Int32) -> Row {
  index.materialize(
    line,
    i,
    self.store.range(line, index.start(i), index.end(i)),
  )
}

///|
/// Resolve only the lines needed for the visible frame, oldest first.
pub fn Viewport::rows(self : Viewport) -> Array[Row] {
  if self.focus is Some(a) {
    let top = self.top_for(a)
    return self.from_top(top)
  }
  let out = []
  let mut line = self.last_line()
  while line >= self.first_line() && out.length() < self.height {
    let index = self.index(line)
    let mut i = index.count() - 1
    while i >= 0 && out.length() < self.height {
      out.push(self.row(line, index, i))
      i -= 1
    }
    line -= 1
  }
  out.rev_in_place()
  out
}
