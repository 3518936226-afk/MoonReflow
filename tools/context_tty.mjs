import {strict as assert} from 'node:assert';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {createRequire} from 'node:module';
import {PassThrough} from 'node:stream';
import {setTimeout as sleep} from 'node:timers/promises';
const [xterm,cli]=process.argv.slice(2);
const {Terminal}=await import(pathToFileURL(resolve(xterm)));
const screen=new Terminal({allowProposedApi:true, cols:80, rows:10});
const input=new PassThrough(),output=new PassThrough();
const stdout=process.stdout;
Object.assign(input,{isTTY:true,setRawMode(on){this.isRaw=on;}});
Object.assign(output,{isTTY:true,columns:80,rows:10});
Object.defineProperties(process,{stdin:{value:input},stdout:{value:output}});
output.on('data',chunk=>screen.write(chunk));
// A resized xterm line can have storage beyond the visible columns.
const grid=()=>Array.from({length:output.rows},(_,i)=>
  screen.buffer.active.getLine(screen.buffer.active.viewportY+i).translateToString(true,0,output.columns));
async function waitFor(predicate){
  const deadline=Date.now()+5000;
  while(!predicate(grid())){
    if(Date.now()>deadline)throw Error('Unexpected terminal grid:\n'+grid().join('\n'));
    await sleep(20);
  }
}
function resize(columns){
  screen.resize(columns,output.rows);
  output.columns=columns;
  output.emit('resize');
}
const timeout=setTimeout(()=>{throw Error('ReadLogs did not terminate');},20000);
timeout.unref();
let restored=false;
process.on('exit',()=>{if(!restored)process.exitCode=1;});
createRequire(import.meta.url)(resolve(cli));
await waitFor(rows=>rows[9].includes('context'));
input.write('/8412');
await waitFor(rows=>rows[7].includes('/8412'));
input.write('\r');
await waitFor(rows=>rows.some(r=>r.includes('▎ 200'))&&rows[7].includes('24 shown'));
input.write('\x1b[A');
await waitFor(rows=>rows[5].includes('▎ 193'));
const filtered=grid();
assert.ok(filtered.every(line=>!line.includes('8414')));
input.write('c');
await waitFor(rows=>rows[4].startsWith('> 193')&&rows[3].includes('8414'));
resize(36);
await waitFor(rows=>rows[4].startsWith('> 193')&&rows[5].trim()==='240ms');
assert.ok(grid()[2].includes('8414'));
resize(80);
await waitFor(rows=>rows[4].startsWith('> 193')&&rows[4].trimEnd().endsWith('240ms'));
input.write('\x1b');
await waitFor(rows=>rows[5].includes('▎ 193')&&rows[7].includes('/8412'));
assert.deepEqual(grid(),filtered);
restored=true;
stdout.write('PASS ReadLogs /8412, original neighbor 8414, 80/36/80, Esc restores filtered grid and record 193\n');
input.write('q');
