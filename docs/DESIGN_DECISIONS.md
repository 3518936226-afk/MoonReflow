# Decisions

## 2026-12-18 • What a reader observes

* A reader identifies a position by hard line ID and a UTF-16 offset. This preserves a phrase through a resize even if the row start changes. Offsets refer to input, not the expanded display text.
* Test the same interfaces the application calls. Check segment boundaries against Unicode, rows against an independently implemented full layout, and a changing view against the position the reader saved. Separately measure how much work each operation triggers.
* A host controls its viewport. Terminal scrollback owned by the operating terminal cannot provide this guarantee. No terminal I/O belongs inside the layout module.
* The initial scope is an append-oriented transcript of decoded Unicode, with local line corrections. Keep line IDs stable and fail explicitly when retention evicts an ID. Whole-document editing and font shaping require separate contracts.
