# A MoonetUI log that can be read while new output arrives

[ReflowLog](log.mbt) is a MoonetUI 0.6.1 Widget. Keep the transcript in a MoonReflow `Viewport` and give the same instance to the widget. The host retains control of the input source, event loop and focus. This optional example has its own `moon.mod`. Installing the core does not pull in a TUI.

Use the [local comparison](pilot/README.md) to check a record in your own UTF-8 log against a RichLog host that saves and rewrites the source. The [measurements](../../docs/ECOSYSTEM.md) also cover fixed-width appends and prebuilt views for static data.

## Read a clipped log in a terminal

Open a terminal and run `node ReadLogs.cjs` from the offline kit, or `node work/widget/ReadLogs.cjs` after the build below. No npm install is needed. In a 36-column window the original list clips record 200 after `job 8412`. Press Enter to read its time, level and full message, including `sent in 240ms`. Change the width. Use arrows, Page Up/Down, Home or End to navigate the wrapped rows. Enter or Esc returns to the original selection. Press q to quit.

At 80 columns, type `/8412` and press Enter to apply the filter. Move up in the list, then press Enter again. The marker `>` identifies that match in a snapshot of the filtered records. The host owns the filter and caret. Its filter bar can clip in narrow windows. The reader follows the last record on open and pins an earlier selection. If space runs out below a pin, press Down to finish the record. The reader uses one hard line per sample and does not stream changes to the snapshot.

Press **c** in the list to see up to ten original records before and after the selected match, including records hidden by the filter. Try `/8412`, Enter, Page Up, then **c**. Check the number next to `>`, resize the terminal, and press Esc or Enter to return to the same filtered selection. While typing a query, **c** remains ordinary text. Like the Enter view, context is a snapshot. It uses the selected record's original index so repeated messages stay distinct. This behavior was inspired by [Grafana's log context view](https://grafana.com/docs/grafana/latest/datasources/loki/query-editor/#show-log-context).

This is a local integration with the [MoonetUI logs example](https://github.com/moonbitstack/moonetui/tree/0a1f67c535a1b45ed4f5f2655f33d8c3825a9d88/src/examples/logs). The host generates 200 sample records. [InspectLog](inspect/inspect.mbt) wraps the existing list widget. [The Node entry point](readlogs/main.mbt) supplies the terminal and a one-row key guide. To remove the reader, mount the upstream `screen.root` directly. The pinned source files in `integration/moonetui/logs.zip` supplement the registry package, which excludes the examples.

## Run the comparison

This directory serves two local workflows:

- **Widget-only (`--widget-only`)**: builds and tests only the `ReflowLog` adapter (`log.mbt`, `moon.mod`, `moon.pkg`, and `checks/`) against the packaged MoonReflow core and locked Mooncakes modules on `js`, `wasm-gc`, and `wasm`. It skips `integration/moonetui/logs.zip`, `inspect/`, `readlogs/`, `demo/`, `@xterm/headless`, and Node terminal replay. Its `result.json` sets `"mode": "widget-only"` and does not claim the full demo or replay ran.
- **Full comparison (default)**: also runs `inspect/`, the `demo/` App/VT comparison, the upstream logs snapshot from `integration/moonetui/logs.zip`, the xterm.js replay check, and the `ReadLogs.cjs` build.

From the source checkout with the [pinned tools](../../docs/VERIFICATION.md), run the `--fetch` command for your chosen workflow once with network access. The remaining commands run offline. Choose a fresh output directory each time.

Widget-only (also works offline after a full `--fetch`):

```sh
python -B tools/moonetui.py --fetch --widget-only
python -B tools/moonetui.py --widget-only --out work/widget-only
```

Full comparison:

```sh
python -B tools/moonetui.py --fetch
python -B tools/moonetui.py --out work/widget
python -B tools/replay.py work/widget work/TerminalReplay.html
```

Open the HTML file or examine `work/widget/xterm.json`. The [driver](demo/main.mbt) starts three MoonetUI applications using the real Headless driver. For each frame it checks `App.screen()` and feeds the emitted bytes to MoonetUI's VT grid. An [independent reader](../../tools/xterm.mjs) sends those bytes to xterm.js in seven-byte chunks and inspects the resulting cells. Both libraries and the optional dependency closure are [pinned](../../integration/moonetui/lock.json).

| Experiment | What to check |
|---|---|
| Plain RichLog and plain ReflowLog | Write `abcdefghijkl` at width 12, then resize to 4. RichLog with `min_width=1` and `wrap=true` shows `abcd` with two empty rows. ReflowLog also shows `efgh` and `ijkl`. Each narrow frame used 56 bytes. |
| Colored ReflowLog | Split an SGR sequence between packets. Pin the g, append two more lines, widen, recolor, edit, follow the end, page up, and finally evict the pin. The pinned append emits zero bytes. Changing just the color emits 44. |

These observations apply to this sequence and configuration. They establish a difference in resize behavior and say nothing about which implementation is faster. See the [captured grids](../../evidence/0.3.2/moonetui/xterm.json).

## Can RichLog show the same three rows?

Yes. In a [separate MoonetUI-only module](../richlog/main.mbt), restoring the original width reveals all 12 characters. Clearing and rewriting at width 4 produces three complete rows. Expanding again leaves three stored strips. Clearing and rewriting at width 12 restores one strip. [All six observations](../../evidence/0.3.2/richlog.json) agree on JS, Wasm-GC and Wasm. Use this option when the host already keeps its own source and can rebuild on resize.

## Use the widget

Minimal copy checklist for adopting `ReflowLog` directly:

- Copy `log.mbt`, `moon.mod`, and `moon.pkg` from this directory (plus `checks/` if you want the adapter tests).
- Do not copy `inspect/`, `readlogs/`, `demo/`, `integration/moonetui/logs.zip`, or `@xterm/headless`.
- Keep the MoonReflow core package and the locked Mooncakes modules listed in [lock.json](../../integration/moonetui/lock.json) in your workspace.

1. Include this adapter, MoonReflow and MoonetUI in a workspace. Use [moon.mod](moon.mod) and [moon.pkg](moon.pkg) for package names. The generated `work/widget-only/moon.work` (or `work/widget/moon.work` from the full run) is a complete local example.
2. Choose `keep_lines` for your history. Create one `@ansi.Reader()` per input stream if it contains SGR. Call `push_to` with a source-line limit, handle rejection before accepting another packet, and call `finish_to` at EOF.
3. Construct `@adapter.ReflowLog::new(view)` and mount it with `@app.leaf`. Call `ui.repaint(id)` after host writes. The widget uses the allocated size and viewport revision. If a palette callback changes independently, call `log.invalidate()` before requesting a repaint.
4. A focused widget accepts Up, Down, PageUp, PageDown, Home and End. Wheel events move three rows. A handled navigation event still belongs to the widget at a scroll boundary. If the frame is current, it causes no repaint. Ctrl and Alt combinations pass through. An ignored key, a non-wheel mouse event, or a size with either dimension outside 1 to 1,048,576 cannot resize the viewport or request a repaint. Host code can also use `view.find`, `view.pin` and `view.follow`.
5. Inspect `fallback_spans()` if symbols differ across terminals. When a segment would change the host's measured width the widget may replace characters for display. Each span has a separate probe budget. If even the question marks fail the width check, the widget blanks that row and counts the rejection. The original text remains in the viewport.

To back out, replace the widget leaf, remove the copied adapter files (`log.mbt`, `moon.mod`, `moon.pkg`, and `checks/` if copied) along with the workspace member entry, and retain your input stream. A viewport may already have evicted history, so keep original logs separately if you need lossless replay. The tests exercise an application with a headless driver (and `--widget-only` runs only `checks/` on `js`, `wasm-gc`, and `wasm`). No public release, upstream adoption, or physical terminal session is implied.
