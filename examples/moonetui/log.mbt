///|
/// Map MoonReflow's `@ansi` style IDs to MoonetUI foreground colours and bold.
/// Unknown style IDs fall back to `@style.default`.
fn default_palette(id : Int32) -> @style.Style {
  match @ansi.style_of(id) {
    Some(s) => {
      let fg = if s.fg < 0 {
        @style.Colour::Default
      } else if s.fg < 16 {
        @style.Colour::Ansi(s.fg)
      } else {
        @style.Colour::Ansi256(s.fg)
      }
      @style.Style::new(fg~, bold=s.bold)
    }
    None => @style.default
  }
}

///|
/// Scrollable MoonetUI widget backed by a MoonReflow `@flow.Viewport`.
///
/// The host owns the viewport and requests an App repaint after writes.
/// Each render checks a revision in O(1). Cached segment arrays remain
/// private so the compositor can call rows in any order or edit a result.
struct ReflowLog {
  view : @flow.Viewport
  palette : (Int32) -> @style.Style
  mut revision : Int64?
  mut width : Int32
  mut height : Int32
  mut frame : Array[Array[@strip.Seg]]
  mut fallbacks : Int32
}

///|
/// Create a `ReflowLog` wrapping a host-owned `view`.
pub fn ReflowLog::new(
  view : @flow.Viewport,
  palette~ : (Int32) -> @style.Style = default_palette,
) -> ReflowLog {
  {
    view,
    palette,
    width: 0,
    height: 0,
    revision: None,
    frame: [],
    fallbacks: 0,
  }
}

///|
/// Use when a palette callback changes independently of the source.
pub fn ReflowLog::invalidate(self : ReflowLog) -> Unit {
  self.revision = None
  self.frame.clear()
  self.fallbacks = 0
}

///|
/// Number of spans in the current cached frame that had to be degraded
/// (cluster `?` replacement or whole-span fallback) to preserve grid width.
pub fn ReflowLog::fallback_spans(self : ReflowLog) -> Int32 {
  self.fallbacks
}

///|
fn write_q(buf : StringBuilder, count : Int32) -> Unit {
  for _ in 0..<count {
    buf.write_char('?')
  }
}

///|
/// Rebuild `slice` along MoonReflow grapheme boundaries, replacing only the
/// clusters whose MoonetUI width disagrees with `@cells.columns`.
fn repair_with_mode(
  slice : String,
  style : @style.Style,
  target : Int32,
  bounds : Array[Int32],
  ambiguous_wide : Bool,
) -> @strip.Seg? {
  let buf = StringBuilder(capacity=slice.length())
  let mut sum : Int32 = 0
  let count = bounds.length() - 1
  for i in 0..<count {
    let start = bounds[i]
    let end = bounds[i + 1]
    if end <= start {
      continue
    }
    let view = slice[start:end]
    let cluster = view.to_owned()
    let expected = @cells.columns(cluster, ambiguous_wide~)
    sum += expected
    let measured = @strip.Seg::new(cluster, style)
    if measured.cells == expected {
      buf.write_view(view)
    } else {
      write_q(buf, expected)
    }
  }
  if sum != target {
    return None
  }
  let seg = @strip.Seg::new(buf.to_string(), style)
  if seg.cells == target {
    Some(seg)
  } else {
    None
  }
}

///|
/// Measure `slice` with MoonetUI honestly; degrade to `?` if its cell width
/// disagrees with MoonReflow's `target`. Returns `(seg, degraded)`.
fn fit_span(
  slice : String,
  style : @style.Style,
  target : Int32,
) -> (@strip.Seg, Bool) {
  let seg = @strip.Seg::new(slice, style)
  if seg.cells == target {
    return (seg, false)
  }
  let bounds = @cells.boundaries(slice)
  if bounds.length() >= 2 {
    match repair_with_mode(slice, style, target, bounds, false) {
      Some(repaired) => return (repaired, true)
      None =>
        match repair_with_mode(slice, style, target, bounds, true) {
          Some(repaired) => return (repaired, true)
          None => ()
        }
    }
  }
  (@strip.Seg::new("?".repeat(target), style), true)
}

///|
fn ReflowLog::build_row(
  self : ReflowLog,
  styled : @flow.StyledRow,
) -> Array[@strip.Seg] {
  let text = styled.row.text
  let segs : Array[@strip.Seg] = []
  for span in styled.spans {
    let part = text[span.text_start:span.text_end].to_owned()
    let (seg, degraded) = fit_span(
      part,
      (self.palette)(span.style),
      span.columns,
    )
    if degraded {
      self.fallbacks += 1
    }
    if !seg.text.is_empty() {
      segs.push(seg)
    }
  }
  segs
}

///|
fn ReflowLog::sync_size(self : ReflowLog, size : @geom.Size) -> Unit {
  if size.width <= 0 || size.height <= 0 {
    return
  }
  if size.width != self.width ||
    size.height != self.height ||
    self.revision != Some(self.view.revision()) {
    self.view.resize(width=size.width, height=size.height)
    self.width = size.width
    self.height = size.height
    self.revision = None
  }
}

///|
fn ReflowLog::ensure_frame(self : ReflowLog, size : @geom.Size) -> Unit {
  self.sync_size(size)
  if self.revision is Some(_) {
    return
  }
  self.fallbacks = 0
  let revision = self.view.revision()
  self.frame = self.view.styled_rows().map(row => self.build_row(row))
  self.revision = Some(revision)
}

///|
pub impl @widget.Widget for ReflowLog with fn render_line(
  self,
  row : Int32,
  size : @geom.Size,
) -> @strip.Strip {
  if size.width <= 0 ||
    size.height <= 0 ||
    size.width > 1_048_576 ||
    size.height > 1_048_576 {
    self.invalidate()
    return @strip.Strip::empty()
  }
  if row < 0 || row >= size.height {
    return @strip.Strip::empty()
  }
  self.ensure_frame(size)
  let base = if row < self.frame.length() {
    @strip.Strip::from_segs(self.frame[row].copy())
  } else {
    @strip.Strip::empty()
  }
  base.pad_to(size.width, @style.default)
}

///|
/// Return the available size (clamped non-negative) without triggering
/// full-document measurement on the underlying viewport.
pub impl @widget.Widget for ReflowLog with fn hint(_self, avail : @geom.Size) -> @geom.Size {
  let w = if avail.width > 0 { avail.width } else { 0 }
  let h = if avail.height > 0 { avail.height } else { 0 }
  @geom.Size::new(w, h)
}

///|
pub impl @widget.Widget for ReflowLog with fn handle(
  self,
  ctx : @widget.Ctx,
  msg : @widget.Msg,
) -> Bool {
  match msg {
    Key(key) => {
      if !ctx.focused || key.mods.ctrl || key.mods.alt {
        return false
      }
      self.sync_size(ctx.size)
      let page = (self.height - 1).max(1)
      match key.code {
        Up => self.view.scroll(-1)
        Down => self.view.scroll(1)
        PageUp => self.view.scroll(-page)
        PageDown => self.view.scroll(page)
        Home => {
          let _ = self.view.pin(line=self.view.first_line(), offset=0, at=0)
        }
        End => self.view.follow()
        _ => return false
      }
      self.invalidate()
      ctx.repaint()
      true
    }
    Mouse(mouse) => {
      if mouse.mods.ctrl || mouse.mods.alt {
        return false
      }
      self.sync_size(ctx.size)
      match mouse.kind {
        ScrollUp => self.view.scroll(-3)
        ScrollDown => self.view.scroll(3)
        _ => return false
      }
      self.invalidate()
      ctx.repaint()
      true
    }
    _ => false
  }
}

///|
pub impl @widget.Widget for ReflowLog with fn focusable(_self) -> Bool {
  true
}
