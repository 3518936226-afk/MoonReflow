// Replay the actual OpenSeek build log using the packaged CLI and JS entry.
// Output contains only aggregate measurements and the public test summary.
import {readFileSync, writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {createHash} from 'node:crypto';
import {spawnSync} from 'node:child_process';
import {isDeepStrictEqual} from 'node:util';

const [suite, output] = process.argv.slice(2);
if (!suite || !output) throw Error('Usage: node tools/build_log.mjs <full verification directory> <new report.json>');
const log = resolve(suite, 'openseek.log');
const lib = resolve(suite, 'kit/lib/index.mjs');
const cli = resolve(suite, 'kit/moonreflow.mjs');
const {Transcript, applyPatch} = await import(pathToFileURL(lib));
const sha = path => createHash('sha256').update(readFileSync(path)).digest('hex');
const check = (ok, what) => { if (!ok) throw Error(what); };
const data = readFileSync(log);
const text = new TextDecoder('utf-8', {fatal: true}).decode(data);
const lines = text.split(/\r\n?|\n/);
const summary = 'Total tests: 19, passed: 19, failed: 0.';
const index = lines.findIndex(line => line.includes(summary));
check(index > 0 && lines.filter(line => line.includes(summary)).length === 1, 'Expected the OpenSeek test summary once');
const widths = [80, 27, 13, 7, 40];
const height = width => 1 + Math.ceil(summary.length / width);
function inspect(frame, width) {
  check(frame.anchor?.line === index && frame.anchor.offset === 0 && frame.anchor.at === 1, 'Incorrect source position');
  const rows = frame.rows.slice(1);
  check(rows.length === height(width) - 1, 'Incomplete summary');
  for (const [i, row] of rows.entries()) {
    const start = i * width;
    const expected = summary.slice(start, start + width);
    check(row.line === index && row.start === start && row.end === start + expected.length &&
      row.columns === expected.length && row.text === expected, 'Summary differs from plain ASCII slicing');
  }
}
function command(width, pipe) {
  const args = [cli, '--ansi', '--width', String(width), '--height', String(height(width)),
    '--find', summary, '--at', '1', '--json', pipe ? '-' : log];
  const p = spawnSync(process.execPath, args, {input: pipe ? data : undefined, encoding: 'utf8', timeout: 30000});
  check(p.status === 0, 'CLI invocation failed');
  return JSON.parse(p.stdout);
}
const results = [];
for (const width of widths) {
  const file = command(width, false);
  const pipe = command(width, true);
  inspect(file, width);
  inspect(pipe, width);
  check(isDeepStrictEqual(file.rows, pipe.rows), 'File and stdin differ');
  results.push({width, summaryRows: file.rows.length - 1});
}
const streaming = [];
for (const size of [1, 7, 97]) {
  const v = new Transcript({width: 80, height: height(80), ansi: true});
  const reader = v.styledReader({allowShift: true});
  let rows = [];
  let checks = 0;
  function replay() {
    rows = applyPatch(rows, reader.read());
    check(isDeepStrictEqual(rows, v.styledFrame().rows), 'Patch reconstruction failed');
    checks++;
  }
  for (let i = 0; i < data.length; i += size) {
    v.push(data.subarray(i, i + size));
    replay();
  }
  v.finish();
  replay();
  check(v.bytePosition === data.length && v.source(index) === summary, 'Decoded summary differs');
  check(v.pin(index, 0, 1), 'Cannot pin summary');
  for (const width of widths) {
    v.resize(width, height(width));
    replay();
    inspect(v.styledFrame(), width);
  }
  streaming.push({chunkBytes:size, checks});
}
const result = {status:'PASS', module:sha(lib), cli:sha(cli), logSHA256:sha(log), bytes:data.length, sourceLine:index,
  summary, results, streaming};
writeFileSync(output, JSON.stringify(result,null,2)+'\n',{flag:'wx'});
console.log('PASS file and pipe at', widths.length, 'widths,', streaming.reduce((s,r)=>s+r.checks,0), 'patch checks');
