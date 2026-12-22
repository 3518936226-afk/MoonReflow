///|
/// Thin Node.js host bindings. All parsing, streaming decode, anchoring,
/// navigation, JSON encoding, and safe TTY rendering live in `@reader`.
extern "js" fn arg_count() -> Int32 =
  #| () => Math.max(0, process.argv.length - 2)

///|
extern "js" fn arg_at(index : Int32) -> String =
  #| (i) => String(process.argv[i + 2] ?? "")

///|
extern "js" fn bundled_cli() -> Bool =
  #| () => /(?:^|[\\/])LogReader\.cjs$/i.test(process.argv[1])

///|
extern "js" fn stdin_is_tty() -> Bool =
  #| () => Boolean(process.stdin.isTTY)

///|
extern "js" fn stdout_is_tty() -> Bool =
  #| () => Boolean(process.stdout.isTTY)

///|
extern "js" fn term_cols() -> Int32 =
  #| () => (Number.isInteger(process.stdout.columns) && process.stdout.columns > 0) ? process.stdout.columns : 80

///|
extern "js" fn term_rows() -> Int32 =
  #| () => (Number.isInteger(process.stdout.rows) && process.stdout.rows > 0) ? process.stdout.rows : 24

///|
extern "js" fn write_stdout(text : String) -> Unit =
  #| (text) => { try { process.stdout.write(text); } catch (_) {} }

///|
extern "js" fn write_stderr(text : String) -> Unit =
  #| (text) => { try { process.stderr.write(text); } catch (_) {} }

///|
extern "js" fn set_exit_code(code : Int32) -> Unit =
  #| (code) => { process.exitCode = code; }

///|
extern "js" fn install_epipe_guard() -> Unit =
  #| () => {
  #|   process.stdout.on("error", (e) => {
  #|     if (e && e.code === "EPIPE") process.exit(0);
  #|     process.exitCode = 2;
  #|   });
  #| }

///|
extern "js" fn read_file_chunks_sync(
  path : String,
  on_chunk : (Bytes) -> Bool,
  on_error : (String) -> Unit,
) -> Bool =
  #| (path, onChunk, onError) => {
  #|   const fs = require("node:fs");
  #|   const BUF_SIZE = 65536;
  #|   let fd = -1;
  #|   try {
  #|     fd = fs.openSync(path, "r");
  #|     const buf = Buffer.allocUnsafe(BUF_SIZE);
  #|     while (true) {
  #|       const n = fs.readSync(fd, buf, 0, BUF_SIZE, null);
  #|       if (n === 0) break;
  #|       const owned = new Uint8Array(buf.buffer.slice(buf.byteOffset, buf.byteOffset + n));
  #|       if (!onChunk(owned)) return false;
  #|     }
  #|     return true;
  #|   } catch (err) {
  #|     onError(err && err.message ? String(err.message) : String(err));
  #|     return false;
  #|   } finally {
  #|     if (fd >= 0) {
  #|       try { fs.closeSync(fd); } catch (_) {}
  #|     }
  #|   }
  #| }

///|
extern "js" fn read_stdin_chunks(
  on_chunk : (Bytes) -> Bool,
  on_end : () -> Unit,
  on_error : (String) -> Unit,
) -> Unit =
  #| (onChunk, onEnd, onError) => {
  #|   let stopped = false;
  #|   process.stdin.on("data", (chunk) => {
  #|     if (stopped) return;
  #|     const u8 = new Uint8Array(chunk.buffer.slice(chunk.byteOffset, chunk.byteOffset + chunk.byteLength));
  #|     if (!onChunk(u8)) {
  #|       stopped = true;
  #|       try { process.stdin.destroy(); } catch (_) {}
  #|     }
  #|   });
  #|   process.stdin.on("end", () => {
  #|     if (!stopped) onEnd();
  #|   });
  #|   process.stdin.on("error", (err) => {
  #|     if (!stopped) {
  #|       stopped = true;
  #|       onError(err && err.message ? String(err.message) : String(err));
  #|     }
  #|   });
  #|   process.stdin.resume();
  #| }

///|
extern "js" fn start_tty_session(
  path : String,
  on_chunk : (Bytes) -> Unit,
  on_eof : () -> Unit,
  on_file_error : (String) -> Unit,
  on_key : (Bytes) -> Unit,
  on_resize : () -> Unit,
) -> Unit =
  #| (path, onChunk, onEof, onFileError, onKey, onResize) => {
  #|   const fs = require("node:fs");
  #|   const ESC_TIMEOUT_MS = 200;
  #|   let restored = false;
  #|   let stream = null;
  #|   let pending = null;
  #|   let escTimer = null;
  #|   const clearEscTimer = () => { if (escTimer !== null) { clearTimeout(escTimer); escTimer = null; } };
  #|   const onData = (chunk) => {
  #|     if (restored || !chunk || chunk.length === 0) return;
  #|     clearEscTimer();
  #|     let buf = chunk;
  #|     if (pending) {
  #|       const prev = pending;
  #|       pending = null;
  #|       if (buf[0] === 3 || buf[0] === 113 || buf[0] === 81) {
  #|         onKey(prev);
  #|         if (restored) return;
  #|       } else {
  #|         buf = Buffer.concat([prev, buf]);
  #|       }
  #|     }
  #|     const esc = buf.lastIndexOf(27);
  #|     const tail = esc >= 0 ? buf.length - esc : 0;
  #|     const hold = tail === 1
  #|       || (tail === 2 && (buf[esc + 1] === 91 || buf[esc + 1] === 79))
  #|       || (tail === 3 && buf[esc + 1] === 91 && (buf[esc + 2] === 49 || (buf[esc + 2] >= 52 && buf[esc + 2] <= 56)));
  #|     if (!hold) {
  #|       onKey(buf);
  #|       return;
  #|     }
  #|     if (esc > 0) {
  #|       onKey(buf.subarray(0, esc));
  #|       if (restored) return;
  #|     }
  #|     pending = new Uint8Array(buf.subarray(esc));
  #|     escTimer = setTimeout(() => {
  #|       escTimer = null;
  #|       const prev = pending;
  #|       pending = null;
  #|       if (!restored && prev) onKey(prev);
  #|     }, ESC_TIMEOUT_MS);
  #|   };
  #|   const handleResize = () => {
  #|     if (!restored) onResize();
  #|   };
  #|   const restore = () => {
  #|     if (restored) return;
  #|     restored = true;
  #|     clearEscTimer();
  #|     pending = null;
  #|     globalThis.__logreaderStopTty = null;
  #|     if (stream) {
  #|       try { stream.destroy(); } catch (_) {}
  #|       stream = null;
  #|     }
  #|     process.stdin.removeListener("data", onData);
  #|     process.stdout.removeListener("resize", handleResize);
  #|     process.removeListener("exit", restore);
  #|     process.removeListener("SIGINT", onSignal);
  #|     process.removeListener("SIGTERM", onSignal);
  #|     try {
  #|       if (typeof process.stdin.setRawMode === "function") {
  #|         process.stdin.setRawMode(false);
  #|       }
  #|     } catch (_) {}
  #|     try { process.stdin.pause(); } catch (_) {}
  #|     try { process.stdout.write("\x1b[0m\x1b[?25h\x1b[?1049l"); } catch (_) {}
  #|   };
  #|   const onSignal = () => {
  #|     restore();
  #|     process.exitCode = 0;
  #|   };
  #|   globalThis.__logreaderStopTty = restore;
  #|   process.on("exit", restore);
  #|   process.on("SIGINT", onSignal);
  #|   process.on("SIGTERM", onSignal);
  #|   try { process.stdout.write("\x1b[?1049h\x1b[?25l"); } catch (_) {}
  #|   try {
  #|     if (typeof process.stdin.setRawMode === "function") {
  #|       process.stdin.setRawMode(true);
  #|     }
  #|   } catch (_) {}
  #|   process.stdin.on("data", onData);
  #|   process.stdout.on("resize", handleResize);
  #|   process.stdin.resume();
  #|   stream = fs.createReadStream(path, { highWaterMark: 65536 });
  #|   stream.on("data", (chunk) => {
  #|     if (restored) return;
  #|     const u8 = new Uint8Array(chunk.buffer.slice(chunk.byteOffset, chunk.byteOffset + chunk.byteLength));
  #|     onChunk(u8);
  #|   });
  #|   stream.on("end", () => {
  #|     if (!restored) onEof();
  #|   });
  #|   stream.on("error", (err) => {
  #|     if (!restored) {
  #|       onFileError(err && err.message ? String(err.message) : String(err));
  #|     }
  #|   });
  #| }

///|
extern "js" fn stop_tty_session() -> Unit =
  #| () => {
  #|   const stop = globalThis.__logreaderStopTty;
  #|   if (typeof stop === "function") stop();
  #| }

///|
fn collect_args() -> Array[String] {
  let n = arg_count()
  let out : Array[String] = []
  for i in 0..<n {
    out.push(arg_at(i))
  }
  out
}

///|
fn fail(message : String) -> Unit {
  let safe = @reader.sanitize_inline(message)
  write_stderr("logreader: \{safe}\n")
  set_exit_code(2)
}

///|
fn run_json_result(reader : @reader.LogReader) -> Unit {
  match reader.finish() {
    Ok(_) => {
      write_stdout(reader.snapshot_json() + "\n")
      set_exit_code(reader.exit_code())
    }
    Err(e) => fail(@reader.format_stream_error(e))
  }
}

///|
fn dimensions(opts : @reader.Options, tty : Bool) -> (Int32, Int32) {
  if tty {
    let w = term_cols()
    let h = (term_rows() - 1).max(1)
    (w.min(opts.width.unwrap_or(w)), h.min(opts.height.unwrap_or(h)))
  } else {
    (
      opts.width.unwrap_or(@reader.default_width),
      opts.height.unwrap_or(@reader.default_height),
    )
  }
}

///|
fn run_tty(
  reader : @reader.LogReader,
  path : String,
  opts : @reader.Options,
) -> Unit {
  let mut loading = true
  let mut closed = false
  let render = () => {
    if !closed && term_rows() > 1 {
      write_stdout(reader.render_tty(loading~))
    }
  }
  let quit = (code : Int32, err_msg : String?) => {
    if closed {
      return
    }
    closed = true
    stop_tty_session()
    match err_msg {
      Some(msg) => fail(msg)
      None => set_exit_code(code)
    }
  }
  let on_chunk = (chunk : Bytes) => {
    if closed {
      return
    }
    match reader.push_bytes(chunk) {
      Ok(_) => render()
      Err(e) => quit(2, Some(@reader.format_stream_error(e)))
    }
  }
  let on_eof = () => {
    if closed {
      return
    }
    match reader.finish() {
      Ok(_) => {
        loading = false
        render()
      }
      Err(e) => quit(2, Some(@reader.format_stream_error(e)))
    }
  }
  let on_file_error = (msg : String) => quit(2, Some(msg))
  let on_key = (raw : Bytes) => {
    if closed {
      return
    }
    let keys = @reader.decode_keys(raw)
    let mut dirty = false
    for k in keys {
      if !reader.handle_key(k) {
        quit(0, None)
        return
      }
      dirty = true
    }
    if dirty {
      render()
    }
  }
  let on_resize = () => {
    if closed {
      return
    }
    if term_rows() < 2 {
      // There is no space for both a hit and its status. Erase the old hit.
      write_stdout("\u{1b}[0m\u{1b}[2J\u{1b}[H")
      return
    }
    let (cols, rows) = dimensions(opts, true)
    reader.resize(width=cols, height=rows)
    render()
  }
  start_tty_session(path, on_chunk, on_eof, on_file_error, on_key, on_resize)
  render()
}

///|
fn main {
  install_epipe_guard()
  let opts = match @reader.parse_args(collect_args()[:]) {
    Ok(o) => o
    Err(msg) => {
      fail(msg)
      return
    }
  }
  if opts.show_help {
    write_stdout(@reader.help_text(bundled=bundled_cli()))
    return
  }
  if opts.show_version {
    write_stdout(@reader.version_text())
    return
  }
  let stdin_tty = stdin_is_tty()
  let stdout_tty = stdout_is_tty()
  let file_path = match opts.file {
    Some("-") => None
    Some(p) => Some(p)
    None => None
  }
  if file_path is None && stdin_tty {
    write_stdout(@reader.help_text(bundled=bundled_cli()))
    return
  }
  let use_tty = match file_path {
    Some(_) => stdin_tty && stdout_tty && !opts.json
    None => false
  }
  let (width, height) = dimensions(opts, use_tty)
  let reader = match
    @reader.LogReader::new(
      width~,
      height~,
      keep_lines=opts.keep_lines,
      max_line_units=opts.max_line_units,
      find_query=opts.find_query,
      ansi=opts.ansi,
    ) {
    Ok(r) => r
    Err(msg) => {
      fail(msg)
      return
    }
  }
  match file_path {
    Some(path) =>
      if use_tty {
        run_tty(reader, path, opts)
      } else {
        let ok = read_file_chunks_sync(
          path,
          chunk => {
            match reader.push_bytes(chunk) {
              Ok(_) => true
              Err(e) => {
                fail(@reader.format_stream_error(e))
                false
              }
            }
          },
          msg => fail(msg),
        )
        if ok {
          run_json_result(reader)
        }
      }
    None =>
      read_stdin_chunks(
        chunk => {
          match reader.push_bytes(chunk) {
            Ok(_) => true
            Err(e) => {
              fail(@reader.format_stream_error(e))
              false
            }
          }
        },
        () => run_json_result(reader),
        msg => fail(msg),
      )
  }
}
