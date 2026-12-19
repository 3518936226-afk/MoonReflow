import { Transcript, applyPatch, wrap, type Row, type Anchor } from './index.mjs';

const view = new Transcript({ width: 32, height: 5 });
view.push(new Uint8Array([65]));
view.finish();
view.append('Hello, 台北');
const reader = view.reader();
const hit: Anchor | null = view.hit(0, 1);
if (hit) view.pin(hit.line, hit.offset, hit.at);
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
