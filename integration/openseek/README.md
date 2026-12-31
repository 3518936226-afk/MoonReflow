# OpenSeek transcript integration

Run `python -B tools/openseek.py --out work/open-first` from this repository with the MoonBit 1.0 RC3 toolchain pinned in this checkout. Use a fresh directory on each run. All source inputs are local and hash-checked before use.

The adapter projects a MoonReflow viewport onto the real [OpenSeek terminal Surface](https://github.com/moonbitlang/openseek/tree/9b5f058a1642527a545d9e676281800f63c2ddab/openseek_tui/tui/internal/surface). All three render paths constrain the surface width to the viewport range of 1 through 1,048,576 cells. A caller can provide a per-source-line style. It preserves the old frame when a later frame is rendered. It compiles inside the same module because OpenSeek correctly keeps Surface internal.

The test workspace contains unchanged implementation files and tests from the OpenSeek doc, style, text and surface packages. It includes only the color, display width and segmentation dependencies required by those packages. The harness creates local module manifests and excludes unrelated dependency tests. It does not run a live agent or attach to a terminal. The bundled sources have their original notices, hashes and revisions in [lock.json](lock.json). See [provenance](../../THIRD_PARTY_NOTICES.md). The adapters and their tests are local additions. Upstream has not adopted them.

### Comparison contract

The overlapping domain is unstyled text at widths 2 through 42, including lines with CJK, CRLF, emoji and combining marks. We compare the **actual surface text**, row by row. The 17 inputs give 697 comparisons. The ten upstream tests run too. Tabs spanning a margin, control display, unsupported emoji or a one-cell window may differ by design. Reflow clips tab expansion at the current edge and represents terminal controls visibly. OpenSeek can carry spaces into another row and discard controls. These cases do not contribute to the agreement count.

### Inline colors and width fallback

[RichRenderer](rich.mbt.in) maps styled rows to real Surface spans. Call `frame(view, width=..., height=..., palette=..., cursor=...)` with the application's current cursor. The default cursor is at the origin. Preserve the renderer across updates and use `rebuilt()` to observe reuse. A prior line survives only while source ranges, rendered text, styles and the resolved palette still agree. Spans exposed to the host live in separate arrays. Decorating a previous Surface cannot mutate the renderer's stored line.

OpenSeek measures text with displaytext. A synthetic U+200B boundary between U+0600 and a substituted escape was sufficient to expose a width mismatch. The adapter now supplies a measurement callback to `Viewport::fit_paint`. The default limit is 259 measurements per span including the final fallback. If the repaired text still disagrees, the adapter tries a full span of question marks. When even that fails, it drops the complete row, including any earlier spans on it, to avoid moving later text into the wrong cells. It continues with the next row. Inspect `fallback_spans()` after rendering. This contract preserves the total span width, while cluster widths and glyphs may still differ across physical terminals.

The suite has ten upstream tests and nine adapter tests. [Five focused cases](rich_test.mbt.in) exercise inline color, synthetic separators, cursor movement and ownership of old snapshots. The 697 plain comparisons have the narrower scope described above. See the [cost comparison](../../docs/BENCHMARK.md) for unchanged rows, color changes and full repaints.
