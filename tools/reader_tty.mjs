// Simulate TTY sizes and keys but let the shipped CLI read the real log.
// Check the final cells, not just whether both strings appeared in the stream.
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { PassThrough } from 'node:stream';
import { pathToFileURL } from 'node:url';

const [xterm, directory] = process.argv.slice(2);
const { Terminal } = await import(pathToFileURL(resolve(xterm)));
const input = new PassThrough();
const output = new PassThrough();
const screen = new Terminal({ allowProposedApi: true, cols: 80, rows: 10 });
const stdout = process.stdout;
Object.assign(input, { isTTY: true });
Object.assign(output, { isTTY: true, columns: 80, rows: 10 });
Object.defineProperties(process, { stdin: { value: input }, stdout: { value: output } });
const cli = resolve(directory, 'LogReader.cjs');
process.argv = [process.execPath, cli, '--find', '136:24', '--width', '100',
  '--height', '24', resolve(directory, 'compile.txt')];
let pending = '';
const ready = new Promise(resolve => {
  output.on('data', bytes => {
    pending += bytes.toString('utf8');
    if (bytes.includes('HIT L29:40') && !bytes.includes('[loading]')) resolve();
  });
});
const timer = setTimeout(() => { throw new Error('No complete frame'); }, 8000);
createRequire(import.meta.url)(cli);
await ready;
clearTimeout(timer);

async function flush() {
  const data = pending;
  pending = '';
  assert.ok(data.length > 0, 'expected a redraw');
  await new Promise(done => screen.write(data, done));
}
function line(n) {
  const grid = screen.buffer.active;
  return grid.getLine(grid.viewportY + n);
}
async function hit(id) {
  await flush();
  const col = 40 % Math.min(100, output.columns);
  const bar = line(Math.min(24, output.rows - 1)).translateToString(true);
  assert.ok(bar.startsWith('[HIT L' + id + ':40@R1:C' + col + ']'), bar);
  assert.equal(line(1).translateToString(false, col, col + 6), '136:24');
  assert.ok(line(1).getCell(col).isInverse(), 'highlight is off target');
}
function resize(columns, rows) {
  screen.resize(columns, rows);
  Object.assign(output, { columns, rows });
  output.emit('resize');
}
await hit(29);
resize(36, 8);
await hit(29);
input.write(' ');
await flush();
assert.match(line(7).translateToString(), /\(off\)/);
input.write('m');
await hit(29);
input.write('n');
await hit(36);
resize(36, 1);
await flush();
assert.equal(line(0).translateToString(true, 0, output.columns), '', 'stale hit on one row');
resize(110, 30);
await hit(36);
assert.match(line(24).translateToString(true), / W100 /);
resize(80, 10);
await hit(36);
input.write('q');
await flush();
assert.equal(screen.buffer.active.type, 'normal');
screen.dispose();
stdout.write('PASS CLI inline hit, resize, page away, return, duplicate, restored screen\n');
