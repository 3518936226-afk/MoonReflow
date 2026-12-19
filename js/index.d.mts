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
}
export interface Span { line: number; start: number; end: number }
export interface Row extends Span { text: string; columns: number; substituted: boolean }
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
export interface Frame extends Status { rows: Row[] }
export interface Patch extends Status {
  shift: number;
  length: number;
  updates: [number,Row][];
}
export interface Reader { read(): Patch; reset(): void }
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
export function applyPatch(previous: readonly Row[], patch: Patch): Row[];
export class Transcript {
  constructor(options?: Options);
  /** Accepted bytes, excluding strings passed directly to append. */
  readonly bytePosition: number;
  /** null until the entire retained prefix has been measured. */
  readonly totalRows: number | null;
  push(bytes: Uint8Array): void;
  finish(): void;
  append(value: string): void;
  resize(width: number, height: number): void;
  frame(): Frame;
  reader(options?: {allowShift?: boolean}): Reader;
  source(line: number): string | null;
  find(needle: string, options?: Search): Span | null;
  pin(line: number, offset?: number, at?: number): boolean;
  hit(row: number, column: number): Anchor | null;
  locate(line: number, offset: number): CellBox | null;
  follow(): void;
  scroll(delta: number): void;
  edit(line: number, start: number, end: number, insert: string): boolean;
  measure(budget?: number): boolean;
  /** UTF-16 scan budget including the live line. One unit may admit a pair. */
  measureSlice(budget?: number): boolean;
  readonly measuredLines: number;
  rank(line: number, offset?: number): number | null;
  seek(position: number): boolean;
}
