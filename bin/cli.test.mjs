import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {spawnSync} from 'node:child_process';
import {strict as assert} from 'node:assert';
import {fileURLToPath} from 'node:url';
import {applyPatch, Transcript} from '../js/index.mjs';
const entry=process.argv[2]??fileURLToPath(new URL('./moonreflow.mjs',import.meta.url));
const run=(args,input='')=>spawnSync(process.execPath,[entry,...args],{input,encoding:'utf8',maxBuffer:8388608});

test('show the last rows, expanding tabs and neutralizing control characters',()=>{
  const p=run(['-w','4','-h','2'],'开场\nA\tB\u001b!');
  assert.equal(p.status,0,p.stderr);
  assert.equal(p.stdout,'A   \nB?!\n');
});
test('source line is zero-based, seek and match use separate coordinate systems',()=>{
  const src='123456\n中文A\nlast';
  const get=args=>{
    const p=run(['-w','3','-h','2','--json',...args],src);
    assert.equal(p.status,0,p.stderr);return JSON.parse(p.stdout);
  };
  assert.deepEqual(get(['--find','文A']).anchor,{line:1,offset:1,at:0});
  assert.equal(get(['--line','0','--offset','4']).rows[0].text,'456');
  assert.equal(get(['--row','2']).rows[0].text,'中');
  assert.equal(run(['--find','absent'],src).status,1);
  assert.equal(run(['--line','0','--keep','1'],src).status,1);
});
test('invalid options, malformed input and truncated streams never produce a final frame',()=>{
  for(const [args,input] of [
    [['--width','3.5'],'a'],[['--max-line','2'],'123'],[['--offset','0'],'abc'],[['--patches','--row','1'],'test'],
    [['--json'],Buffer.from([0x61,0xc1,0x80])],[[],Buffer.from([0xe4,0xb9])],
  ]) {
    const p=run(args,input);
    assert.equal(p.status,2,p.stderr);assert.equal(p.stdout,'');assert.ok(p.stderr.startsWith('moonreflow: '));
  }
  assert.match(run([],Buffer.from([65,0xf4,0x90])).stderr,/byte 2/);
});
test('multiple binary writes produce replayable JSON-lines and an explicit EOF',()=>{
  const src='中文📌 1234567890\n'.repeat(12500);
  const p=run(['--patches','--keep','150','-h','8'],src);
  assert.equal(p.status,0,p.stderr);
  const data=p.stdout.trim().split('\n').map(line=>JSON.parse(line));
  assert.equal(data.at(-1).type,'end');assert.equal(data.at(-1).bytes,Buffer.byteLength(src));
  const expected=new Transcript({height:8,keepLines:150});expected.append(src);
  let rows=[];
  for(const [i,msg] of data.slice(0,-1).entries()){
    assert.equal(msg.type,'patch');assert.equal(msg.sequence,i);
    rows=applyPatch(rows,msg);
  }
  assert.deepEqual(rows,expected.frame().rows);
});
test('self description and a real file input',()=>{
  const p=run(['--json','-h','5',fileURLToPath(new URL('../LICENSE',import.meta.url))]);
  assert.equal(p.status,0,p.stderr);
  assert.equal(JSON.parse(p.stdout).rows.length,5);
  assert.match(run(['--help']).stdout,/--find/);
  const version=readFileSync(new URL('../moon.mod',import.meta.url),'utf8').match(/^version\s*=\s*"([^"]+)"/m)[1];
  assert.equal(run(['--version']).stdout.trim(),version);
});
