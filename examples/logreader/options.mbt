///|
pub let version_string : String = "0.1.2"

///|
pub fn version_text() -> String {
  "logreader \{version_string} (MoonReflow 0.4.0)\n"
}

///|
pub fn help_text(bundled~ : Bool = false) -> String {
  let entry = if bundled { "LogReader.cjs" } else { "cli.js" }
  "logreader \{version_string} · MoonReflow streaming build-log reader\n" +
  "Usage: node \{entry} [options] [file | -]\n" +
  "\n" +
  "Read UTF-8 (and common 7-bit SGR color) logs in bounded chunks without\n" +
  "loading the whole file into memory. File input stops at EOF (no tail -f).\n" +
  "By default the viewport follows the latest records in the input.\n" +
  "With --find TEXT, locks onto the first matching source position so later\n" +
  "appends, duplicate matches, and window resizes never swap the target.\n" +
  "\n" +
  "Options:\n" +
  "  -w, --width N            viewport width in cells (default: TTY cols or 80)\n" +
  "  -h, --height N           visible rows (default: TTY rows-1 or 24)\n" +
  "      --keep-lines N       retained hard lines including open line (10000)\n" +
  "      --max-line-units N   max UTF-16 code units per hard line (131072)\n" +
  "      --find TEXT          lock onto first literal occurrence of TEXT\n" +
  "      --plain              disable SGR stripping (treat ESC literally as '?')\n" +
  "      --json               emit a single machine-verifiable JSON result\n" +
  "      --help               show this help\n" +
  "      --version            show version\n" +
  "\n" +
  "Modes:\n" +
  "  File + interactive TTY (without --json): interactive viewer with resize.\n" +
  "  TTY size options are caps. The last row is reserved for status.\n" +
  "  Pipe/stdin, non-TTY stdout, or --json:   single JSON frame on stdout.\n" +
  "\n" +
  "Interactive keys:\n" +
  "  n               jump to next match\n" +
  "  m               jump back to locked match\n" +
  "  j / Down        scroll down 1 row\n" +
  "  k / Up          scroll up 1 row\n" +
  "  Space / PgDn    page down\n" +
  "  b / PgUp        page up\n" +
  "  g / Home        jump to oldest retained line\n" +
  "  f / G / End     follow tail (clears eviction notice)\n" +
  "  q / Q / Esc / Ctrl-C   quit and restore terminal\n" +
  "\n" +
  "Exit codes:\n" +
  "  0  ok\n" +
  "  1  JSON mode: --find query not found or locked match evicted\n" +
  "  2  invalid arguments, invalid/incomplete UTF-8, line limit, or I/O error\n"
}

///|
/// Parsed command-line options for the logreader CLI.
#derive(Eq, Debug)
pub(all) struct Options {
  width : Int32?
  height : Int32?
  keep_lines : Int32
  max_line_units : Int32
  find_query : String?
  ansi : Bool
  json : Bool
  show_help : Bool
  show_version : Bool
  file : String?
}

///|
fn parse_bounded_uint(
  raw : String,
  name : String,
  min_val : Int32,
  max_val : Int32,
) -> Result[Int32, String] {
  if raw.is_empty() {
    return Err("invalid --\{name}: empty value")
  }
  let mut acc : Int64 = 0L
  let limit = max_val.to_int64()
  for ch in raw {
    let c = ch.to_int()
    if c < 48 || c > 57 {
      return Err("invalid --\{name}: expected non-negative integer")
    }
    acc = acc * 10L + (c - 48).to_int64()
    if acc > limit {
      return Err("invalid --\{name}: must be in \{min_val}..\{max_val}")
    }
  }
  let value = acc.to_int()
  if value < min_val {
    return Err("invalid --\{name}: must be in \{min_val}..\{max_val}")
  }
  Ok(value)
}

///|
fn take_value(
  args : ArrayView[String],
  idx : Int32,
  inline : String?,
  flag : String,
) -> Result[(String, Int32), String] {
  match inline {
    Some(v) => Ok((v, idx + 1))
    None =>
      if idx + 1 >= args.length() {
        Err("missing value for \{flag}")
      } else {
        Ok((args[idx + 1], idx + 2))
      }
  }
}

///|
/// Split `--key=value` into `("--key", Some("value"))`, otherwise `(arg, None)`.
fn split_long_option(arg : String) -> (String, String?) {
  match arg[:].find("="[:]) {
    Some(eq) => (arg[0:eq].to_owned(), Some(arg[eq + 1:].to_owned()))
    None => (arg, None)
  }
}

///|
/// Parse CLI arguments (excluding argv[0] and script path).
/// Pure MoonBit so it can be unit-tested on js, wasm-gc, and wasm.
pub fn parse_args(args : ArrayView[String]) -> Result[Options, String] {
  let mut width : Int32? = None
  let mut height : Int32? = None
  let mut keep_lines : Int32 = default_keep_lines
  let mut max_line_units : Int32 = default_max_line_units
  let mut find_query : String? = None
  let mut ansi : Bool = true
  let mut json : Bool = false
  let mut show_help : Bool = false
  let mut show_version : Bool = false
  let mut file : String? = None
  let mut end_of_flags : Bool = false
  let mut i : Int32 = 0
  while i < args.length() {
    let arg = args[i]
    if end_of_flags {
      if file is Some(_) {
        return Err("expected at most one input file")
      }
      file = Some(arg)
      i += 1
      continue
    }
    if arg == "--" {
      end_of_flags = true
      i += 1
      continue
    }
    if arg == "--help" {
      show_help = true
      i += 1
      continue
    }
    if arg == "--version" {
      show_version = true
      i += 1
      continue
    }
    if arg == "--json" {
      json = true
      i += 1
      continue
    }
    if arg == "--plain" {
      ansi = false
      i += 1
      continue
    }
    if arg == "-w" {
      let (v, next) = match take_value(args, i, None, "-w") {
        Ok(pair) => pair
        Err(msg) => return Err(msg)
      }
      width = match parse_bounded_uint(v, "width", 1, 1_048_576) {
        Ok(n) => Some(n)
        Err(msg) => return Err(msg)
      }
      i = next
      continue
    }
    if arg == "-h" {
      let (v, next) = match take_value(args, i, None, "-h") {
        Ok(pair) => pair
        Err(msg) => return Err(msg)
      }
      height = match parse_bounded_uint(v, "height", 1, 1_048_576) {
        Ok(n) => Some(n)
        Err(msg) => return Err(msg)
      }
      i = next
      continue
    }
    if arg.length() >= 2 && arg[0].to_int() == 45 && arg[1].to_int() == 45 {
      let (flag, inline) = split_long_option(arg)
      if flag == "--width" {
        let (v, next) = match take_value(args, i, inline, "--width") {
          Ok(pair) => pair
          Err(msg) => return Err(msg)
        }
        width = match parse_bounded_uint(v, "width", 1, 1_048_576) {
          Ok(n) => Some(n)
          Err(msg) => return Err(msg)
        }
        i = next
        continue
      }
      if flag == "--height" {
        let (v, next) = match take_value(args, i, inline, "--height") {
          Ok(pair) => pair
          Err(msg) => return Err(msg)
        }
        height = match parse_bounded_uint(v, "height", 1, 1_048_576) {
          Ok(n) => Some(n)
          Err(msg) => return Err(msg)
        }
        i = next
        continue
      }
      if flag == "--keep-lines" {
        let (v, next) = match take_value(args, i, inline, "--keep-lines") {
          Ok(pair) => pair
          Err(msg) => return Err(msg)
        }
        keep_lines = match
          parse_bounded_uint(v, "keep-lines", 1, 2_147_483_646) {
          Ok(n) => n
          Err(msg) => return Err(msg)
        }
        i = next
        continue
      }
      if flag == "--max-line-units" {
        let (v, next) = match take_value(args, i, inline, "--max-line-units") {
          Ok(pair) => pair
          Err(msg) => return Err(msg)
        }
        max_line_units = match
          parse_bounded_uint(v, "max-line-units", 1, 2_147_483_646) {
          Ok(n) => n
          Err(msg) => return Err(msg)
        }
        i = next
        continue
      }
      if flag == "--find" {
        let (v, next) = match take_value(args, i, inline, "--find") {
          Ok(pair) => pair
          Err(msg) => return Err(msg)
        }
        match validate_query(Some(v)) {
          Ok(q) => find_query = q
          Err(msg) => return Err(msg)
        }
        i = next
        continue
      }
      if flag == "--help" ||
        flag == "--version" ||
        flag == "--json" ||
        flag == "--plain" {
        return Err("option \{flag} does not take a value")
      }
      return Err("unknown option: \{sanitize_inline(flag)}")
    }
    if arg != "-" && arg.length() >= 1 && arg[0].to_int() == 45 {
      return Err("unknown option: \{sanitize_inline(arg)}")
    }
    if file is Some(_) {
      return Err("expected at most one input file")
    }
    file = Some(arg)
    i += 1
  }
  Ok({
    width,
    height,
    keep_lines,
    max_line_units,
    find_query,
    ansi,
    json,
    show_help,
    show_version,
    file,
  })
}

///|
/// Logical navigation actions decoded from raw terminal input bytes.
#derive(Eq, Debug)
pub(all) enum KeyEvent {
  Quit
  NextMatch
  JumpMatch
  ScrollUp
  ScrollDown
  PageUp
  PageDown
  JumpOldest
  FollowTail
  Ignore
}

///|
/// Decode one raw stdin chunk (which may hold coalesced keystrokes) into
/// logical navigation actions. Unknown sequences are safely ignored.
pub fn decode_keys(data : BytesView) -> Array[KeyEvent] {
  let out : Array[KeyEvent] = []
  let len = data.length()
  let mut i : Int32 = 0
  while i < len {
    let b = data[i].to_int()
    if b == 3 {
      out.push(Quit)
      i += 1
    } else if b == 27 {
      if i + 1 >= len {
        out.push(Quit)
        i += 1
      } else {
        let next = data[i + 1].to_int()
        if next == 91 && i + 2 < len {
          // CSI sequence: ESC [ ...
          let c = data[i + 2].to_int()
          if c == 65 {
            out.push(ScrollUp)
            i += 3
          } else if c == 66 {
            out.push(ScrollDown)
            i += 3
          } else if c == 72 {
            out.push(JumpOldest)
            i += 3
          } else if c == 70 {
            out.push(FollowTail)
            i += 3
          } else if i + 3 < len && data[i + 3].to_int() == 126 {
            if c == 53 {
              out.push(PageUp)
            } else if c == 54 {
              out.push(PageDown)
            } else if c == 49 || c == 55 {
              out.push(JumpOldest)
            } else if c == 52 || c == 56 {
              out.push(FollowTail)
            } else {
              out.push(Ignore)
            }
            i += 4
          } else {
            // Skip unrecognized CSI sequence up to final byte (0x40..0x7e).
            let mut j = i + 2
            while j < len {
              let fb = data[j].to_int()
              j += 1
              if fb >= 64 && fb <= 126 {
                break
              }
            }
            out.push(Ignore)
            i = j
          }
        } else if next == 79 && i + 2 < len {
          // SS3 sequence: ESC O ...
          let c = data[i + 2].to_int()
          if c == 65 {
            out.push(ScrollUp)
          } else if c == 66 {
            out.push(ScrollDown)
          } else if c == 72 {
            out.push(JumpOldest)
          } else if c == 70 {
            out.push(FollowTail)
          } else {
            out.push(Ignore)
          }
          i += 3
        } else {
          out.push(Ignore)
          i += 2
        }
      }
    } else if b == 113 || b == 81 {
      // 'q' / 'Q'
      out.push(Quit)
      i += 1
    } else if b == 110 {
      // 'n'
      out.push(NextMatch)
      i += 1
    } else if b == 109 {
      // 'm'
      out.push(JumpMatch)
      i += 1
    } else if b == 107 {
      // 'k'
      out.push(ScrollUp)
      i += 1
    } else if b == 106 {
      // 'j'
      out.push(ScrollDown)
      i += 1
    } else if b == 98 {
      // 'b'
      out.push(PageUp)
      i += 1
    } else if b == 32 {
      // Space
      out.push(PageDown)
      i += 1
    } else if b == 103 {
      // 'g'
      out.push(JumpOldest)
      i += 1
    } else if b == 71 || b == 102 {
      // 'G' / 'f'
      out.push(FollowTail)
      i += 1
    } else {
      out.push(Ignore)
      i += 1
    }
  }
  out
}

///|
/// Dispatch a single decoded key event onto a `LogReader`.
/// Returns `false` when the user requested quit.
pub fn LogReader::handle_key(self : LogReader, key : KeyEvent) -> Bool {
  match key {
    Quit => return false
    NextMatch => ignore(self.next_match())
    JumpMatch => ignore(self.jump_to_target())
    ScrollUp => self.scroll_lines(-1)
    ScrollDown => self.scroll_lines(1)
    PageUp => self.page_up()
    PageDown => self.page_down()
    JumpOldest => self.jump_to_oldest()
    FollowTail => self.follow()
    Ignore => ()
  }
  true
}
