///|
/// Locate one UTF-16 unit without materializing a fragmented tail.
fn Store::unit(self : Store, line : Int32, pos : Int32) -> Int32 {
  if line != self.last {
    return self.lines[line % self.capacity][pos].to_int()
  }
  let i = floor_index(self.tail.starts, pos)
  self.tail.parts[i][pos - self.tail.starts[i]].to_int()
}

///|
fn Directory::ready(self : Directory, last : Int32) -> Bool {
  !self.slicing && self.next == last
}

///|
/// Number of committed lines with validated heights. The live line is excluded.
pub fn Viewport::measured_lines(self : Viewport) -> Int32 {
  match self.directory {
    Some(d) if d.next >= 0 => d.next - self.first_line()
    _ => 0
  }
}

///|
/// Resumable indexing including the live line. Charge one per UTF-16 unit
/// scanned and at least one per visited or reused line. A budget of one
/// may take a whole surrogate pair. A nonpositive budget does no work.
/// This bounds scanner input, not allocations, caller edits or wall time.
pub fn Viewport::measure_slice(self : Viewport, budget~ : Int32) -> Bool {
  if budget <= 0 {
    return false
  }
  let d = self.prepare_directory()
  d.slicing = true
  let mut left = budget
  while left > 0 {
    let line = d.next
    let tail = line == self.last_line()
    if !tail && d.pending is None {
      let skip = d.reuse(self.policy.width, left)
      if skip > 0 {
        d.next += skip
        left -= skip
        continue
      }
    }
    let slot = line % self.cache.length()
    let length = self.store.length(line)
    // An incomplete wrap is private to the measuring cursor. Another
    // reader using the same cache slot cannot evict its progress.
    let mut from_cache = false
    let entry = match d.pending {
      Some(item) => item
      None =>
        match self.cache[slot] {
          Some(c) if c.id == line && c.index.project(self.policy) => {
            from_cache = true
            c
          }
          _ => {
            self.builds += 1L
            Slot::{ id: line, index: Wrap::new(self.policy), }
          }
        }
    }
    let index = entry.index
    let start = index.size
    if start < length {
      let mut end = start + left.min(length - start)
      if end < length {
        let unit = self.store.unit(line, end - 1)
        if unit >= 0xd800 && unit <= 0xdbff {
          // A fresh one-unit call must still make progress. When only
          // a remainder is available, defer the pair until the next call.
          if budget == 1 {
            end += 1
          } else {
            end -= 1
          }
        }
      }
      if end == start {
        if !from_cache {
          d.pending = Some(entry)
        }
        return false
      }
      if end < length {
        // Detach before mutating so pending progress stays private and
        // never retains a projection alongside another cache entry.
        if from_cache {
          self.cache[slot] = None
        }
        index.projection = None
      }
      let part = self.store.range(line, start, end)
      if start == 0 && length >= 256 && printable_ascii(part) {
        index.plain = true
      }
      self.scanned += (end - start).to_int64()
      index.feed(part)
      if end < length {
        d.pending = Some(entry)
        return false
      }
      left -= end - start
    } else {
      left -= 1
    }
    self.cache[slot] = Some(entry)
    d.pending = None
    if tail {
      d.slicing = false
      return true
    }
    d.put(line, fit_code(index))
    d.next += 1
  }
  false
}
