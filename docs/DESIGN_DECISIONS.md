# Decisions

## 2026-12-18 • What a reader observes

* A reader identifies a position by hard line ID and a UTF-16 offset. This preserves a phrase through a resize even if the row start changes. Offsets refer to input, not the expanded display text.
* Test the same interfaces the application calls. Check segment boundaries against Unicode, rows against an independently implemented full layout, and a changing view against the position the reader saved. Separately measure how much work each operation triggers.
* A host controls its viewport. Terminal scrollback owned by the operating terminal cannot provide this guarantee. No terminal I/O belongs inside the layout module.
* The initial scope is an append-oriented transcript of decoded Unicode, with local line corrections. Keep line IDs stable and fail explicitly when retention evicts an ID. Whole-document editing and font shaping require separate contracts.

## 2026-12-19 • When to trust a result

* An input packet may end in the middle of a UTF-8 scalar and of a color escape at different times. A single public call must either advance the decoder, the parser and the transcript together or leave all three unchanged. Speculate on a private snapshot and validate all resulting text runs before committing. Keep the byte position independent of decoded string appends.
* Reuse a row count only under a sufficient condition. A mixed line may have changed height but still admit a unique height at the new width. [The proof](ARCHITECTURE.md) bounds the unused column at every soft wrap. Tabs and uncertain cases go back to the scanner. The [three-version comparison](BENCHMARK.md) keeps a failing workload visible.
* A cached projection can service a completed line or be detached to continue a partial scan. Sharing a mutable partial scan with the display cache lets a repaint evict unfinished work. The public directory remains unavailable until all retained heights are known.
* Host widths belong to the host. Give the adapter a way to measure its actual object and count degraded spans. A discrepancy affects painting only. The original source and its anchor stay available to search and copy. Host code owns returned arrays.
* Keep both host adapters outside the package. A core user can compile without the optional framework or its transitive dependencies. A TUI maintainer can try the public Widget independently from the version-specific OpenSeek example.
