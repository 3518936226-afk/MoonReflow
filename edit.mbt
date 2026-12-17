///|
/// Replace a grapheme-aligned interval within one retained hard line.
/// A pin follows the original text across insertion and clamps to the
/// left edge of deleted text. Invalid IDs, ranges and line breaks reject
/// the whole edit. For a live line the stream continues after the new end.
pub fn Viewport::edit(
  self : Viewport,
  line~ : Int32,
  start~ : Int32,
  end~ : Int32,
  insert~ : String,
) -> Bool {
  if start < 0 || end < start || insert.contains("\r") || insert.contains("\n") {
    return false
  }
  guard self.source(line) is Some(src) else { return false }
  if end > src.length() ||
    src.length() - (end - start) > 2147483646 - insert.length() {
    return false
  }
  let breaks = @cells.boundaries(src)
  if breaks.binary_search(start) is Err(_) ||
    breaks.binary_search(end) is Err(_) {
    return false
  }
  if src[start:end] == insert[:] {
    return true
  }
  let next = src[:start].to_owned() + insert + src[end:].to_owned()
  if line == self.last_line() {
    // A real edit of the open line interrupts any pending CR/LF pair.
    self.store.cr = false
    self.store.tail.parts.clear()
    self.store.tail.starts.clear()
    self.store.tail.size = 0
    self.store.tail.add(next)
  } else {
    self.store.lines[line % self.store.capacity] = next
  }
  let index = line % self.cache.length()
  if self.cache[index] is Some(old) && old.id == line {
    self.cache[index] = None
  }
  if self.directory is Some(d) {
    if line < d.next {
      d.put(line, fit_code(self.index(line)))
    } else {
      d.invalidate(line)
    }
  }
  if self.focus is Some(a) && a.line == line && a.offset >= start {
    let offset = if a.offset < end {
      start
    } else {
      a.offset - (end - start) + insert.length()
    }
    self.focus = Some({ line, offset, at: a.at, })
  }
  true
}
