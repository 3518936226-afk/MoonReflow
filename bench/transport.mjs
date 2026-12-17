// Logical wire size, UTF-8 JSON, without compression, framing or retries.
// Replay uses the PREVIOUS frame, never a buffer overwritten in place.
import * as flow from '../_build/js/release/build/bridge/bridge.js';
import {strict as assert} from 'node:assert';
import {writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const v=flow.create(72,32,4096,256,4,false);
const line=i=>String(i).padStart(6,'0')+'  '+['打开索引 · 正在核对模型的回答 📖','db/query.mbt   读取本地文档 · 13 rows','👩🏽‍💻  状态保持中  ·  unchanged','等待新消息   123 ms'][i%4];
flow.append(v,Array.from({length:512},(_,i)=>line(i)).join('\n'));
const receivers=[false,true].map(shift=>({s:flow.screen(),rows:[],shift}));
const digest=createHash('sha256');
const modes={};
function read(mode){
  const bytes=flow.frame(v);
  const frame=JSON.parse(bytes);
  digest.update(bytes+'\n');
  const totals=modes[mode]??={frames:0,fullRows:0,fullBytes:0,fixedRows:0,fixedBytes:0,shiftRows:0,shiftBytes:0};
  totals.frames++;totals.fullRows+=frame.rows.length;totals.fullBytes+=Buffer.byteLength(bytes);
  for(const r of receivers){
    const data=flow.update(r.s,v,r.shift);
    const {shift,length,updates,...other}=JSON.parse(data);
    if(!r.shift)assert.equal(shift,0);
    const rows=Array.from({length},(_,y)=>r.rows[y+shift]);
    for(const [y,row] of updates)rows[y]=row;
    assert.deepStrictEqual({rows,...other},frame);
    r.rows=rows;
    totals[r.shift?'shiftRows':'fixedRows']+=updates.length;
    totals[r.shift?'shiftBytes':'fixedBytes']+=Buffer.byteLength(data);
  }
}
read('reset');
for(let i=0;i<200;i++){flow.scroll(v,-1);read('scrollUp')}
for(let i=0;i<200;i++){flow.append(v,'\n'+line(i+512));read('held')}
flow.follow(v);read('follow');
for(let i=0;i<200;i++){flow.append(v,'\n'+line(i+712));read('tail')}
for(let i=0;i<200;i++){flow.append(v,['读','x','中','👩🏽‍💻'][i%4]);read('token')}
for(let i=0;i<200;i++){flow.resize(v,[22,34,72,50,80][i%5],32);read('resize')}
for(const r of receivers)r.s=flow.screen();
read('resync');
assert.equal(modes.held.shiftRows,0);
assert.equal(modes.scrollUp.shiftRows,200);
assert.equal(modes.tail.shiftRows,200);
const result={status:'PASS',encoding:'uncompressed UTF-8 JSON',node:process.version,modes,sha256:digest.digest('hex')};
if(process.argv[2])writeFileSync(process.argv[2],JSON.stringify(result,null,2)+'\n');
console.table(modes);
