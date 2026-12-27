import { Transcript, applyPatch, wrap, type Row, type Anchor, type StyledRow, palette, styleId } from './index.mjs';

const view = new Transcript({ width: 32, height: 5 });
view.push(new Uint8Array([65]));
view.finish();
view.append('Hello, 台北');
const reader = view.reader();
const hit: Anchor | null = view.hit(0, 1);
if (hit) view.pin(hit.line, hit.offset, hit.at);
const selected: string | null = hit && view.selectedText(hit, {line: 0, offset: 0});
// @ts-expect-error a missing source offset does not identify a grapheme
view.selectedText({line: 0}, {line: 0, offset: 1});
const rows: Row[] = applyPatch([], reader.read());
console.log(rows.map(row => row.text), wrap('测试'));
if(view.measure(512)) {
  const height: number | null = view.totalRows;
  if (height) view.seek(height - 1);
}
// @ts-expect-error arbitrary decoded fragments are not byte buffers
view.push('中文');
// @ts-expect-error callers must handle evicted lines
const stale: string = view.source(123);

if (!view.measureSlice(4096)) console.log(view.measuredLines);

const color = new Transcript({ ansi: true });
color.append('abc');
color.restyle(0, 1, 2, styleId(255, true));
const styled: StyledRow[] = applyPatch([], color.styledReader().read());
console.log(palette(styled[0].spans[0].style)?.fg, color.styledFrame().rows[0].spans);
// @ts-expect-error a plain row carries no style spans
view.frame().rows[0].spans;
// @ts-expect-error an ID must be an integer
color.restyle(0,0,1,'red');
