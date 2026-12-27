export interface Layout {
  width?: number;
  tabStop?: number;
  ambiguousWide?: boolean;
}
export interface Options extends Layout {
  height?: number;
  keepLines?: number;
  cacheLines?: number;
  maxLineUnits?: number;
  /** Strip supported SGR and retain its palette IDs. Defaults to false. */
  ansi?: boolean;
}
export interface Span { line: number; start: number; end: number }
export interface Row extends Span { text: string; columns: number; substituted: boolean }
export interface StyleSpan {
  style: number;
  start: number;
  end: number;
  textStart: number;
  textEnd: number;
  column: number;
  columns: number;
}
export interface StyledRow extends Row { spans: StyleSpan[] }
export interface PaletteEntry { fg: number; bold: boolean }
export function palette(id: number): PaletteEntry | null;
export function styleId(fg?: number, bold?: boolean): number;
export interface Anchor { line: number; offset: number; at: number }
export interface CellBox {
  row: number;
  column: number;
  columns: number;
  start: number;
  end: number;
  textStart: number;
  textEnd: number;
}
export interface Status {
  first: number;
  last: number;
  evicted: boolean;
  anchor: Anchor | null;
  units: number;
  builds: number;
}
export interface Frame<R extends Row = Row> extends Status { rows: R[] }
export interface Patch<R extends Row = Row> extends Status {
  shift: number;
  length: number;
  updates: [number,R][];
}
export interface Reader<R extends Row = Row> { read(): Patch<R>; reset(): void }
export interface Search { line?: number; offset?: number; maxLines?: number }
export interface Failure { error: 'invalid'|'truncated'|'limit'; offset: number; need?: number }
export class StreamError extends Error {
  constructor(failure: Failure);
  readonly code: Failure['error'];
  readonly offset: number;
  readonly need: number | undefined;
}
export function wrap(value: string, options?: Layout): Row[];
export function columns(value: string, ambiguousWide?: boolean): number;
export function boundaries(value: string): number[];
/**
 * Apply every patch from a single reader in order. Gaps are not detected.
 * After a drop, reset that reader and apply its next patch to [].
 */
export function applyPatch<R extends Row>(previous: readonly R[], patch: Patch<R>): R[];
export class Transcript {
  constructor(options?: Options);
  /** Accepted bytes, excluding strings passed directly to append. */
  readonly bytePosition: number;
  /** null until the entire retained prefix has been measured. */
  readonly totalRows: number | null;
  push(bytes: Uint8Array): void;
  finish(): void;
  /** Supply a style ID only in plain input mode. ANSI mode carries styles across calls. */
  append(value: string, style?: number): void;
  resize(width: number, height: number): void;
  frame(): Frame;
  styledFrame(): Frame<StyledRow>;
  styledReader(options?: {allowShift?: boolean}): Reader<StyledRow>;
  reader(options?: {allowShift?: boolean}): Reader;
  source(line: number): string | null;
  /** Include both hit graphemes in source order. LF separates hard lines.
   * Raw retained text may contain control characters. Invalid or evicted endpoints return null. */
  selectedText(a: Pick<Anchor, 'line' | 'offset'>, b: Pick<Anchor, 'line' | 'offset'>): string | null;
  find(needle: string, options?: Search): Span | null;
  pin(line: number, offset?: number, at?: number): boolean;
  hit(row: number, column: number): Anchor | null;
  locate(line: number, offset: number): CellBox | null;
  follow(): void;
  scroll(delta: number): void;
  /** Insert literal source, including when ANSI input mode is enabled. */
  edit(line: number, start: number, end: number, insert: string, style?: number): boolean;
  restyle(line: number, start: number, end: number, style: number): boolean;
  measure(budget?: number): boolean;
  /** UTF-16 scan budget including the live line. One unit may admit a pair. */
  measureSlice(budget?: number): boolean;
  readonly measuredLines: number;
  rank(line: number, offset?: number): number | null;
  seek(position: number): boolean;
}
