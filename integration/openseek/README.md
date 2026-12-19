# OpenSeek transcript integration

Run `python -B tools/openseek.py --out work/open-first` from this repository with MoonBit 1.0 RC2. Use a fresh directory on each run. All source inputs are local and hash-checked before use.

The adapter projects a MoonReflow viewport onto the real [OpenSeek terminal Surface](https://github.com/moonbitlang/openseek/tree/9b5f058a1642527a545d9e676281800f63c2ddab/openseek_tui/tui/internal/surface). A caller can provide a per-source-line style. It preserves the old frame when a later frame is rendered. It compiles inside the same module because OpenSeek correctly keeps Surface internal.

The test workspace contains unchanged implementation files and tests from the OpenSeek doc, style, text and surface packages. It includes only the color, display width and segmentation dependencies required by those packages. The harness creates local module manifests and excludes unrelated dependency tests. It does not run a live agent or attach to a terminal. The bundled sources have their original notices, hashes and revisions in [lock.json](lock.json). See [provenance](../../THIRD_PARTY_NOTICES.md). The adapters and their tests are local additions. Upstream has not adopted them.

### Comparison contract

The overlapping domain is unstyled text at widths 2 through 42, including lines with CJK, CRLF, emoji and combining marks. We compare the **actual surface text**, row by row. The 17 inputs give 697 comparisons. The ten upstream tests run too. Tabs spanning a margin, control display, unsupported emoji or a one-cell window may differ by design. Reflow clips tab expansion at the current edge and represents terminal controls visibly. OpenSeek can carry spaces into another row and discard controls. These cases do not contribute to the agreement count.

### Inline colors in 0.2.0

[RichRenderer](rich.mbt.in) maps a styled viewport to multiple real Surface spans per display line. A cached line survives only if the source, painted ranges and resolved theme still agree. [Two tests](rich_test.mbt.in) feed fragmented SGR, resize CJK text, expand a tab, neutralize a control and exercise theme changes, frame reuse and old snapshots. The harness now runs ten upstream tests and five adapter tests. The 697 overlap cases still measure plain layout. No upstream files were changed.
