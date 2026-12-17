// Independent tiny alphabet: ZERO WIDTH SPACE, 'a', '中'. For width 1
// the local fallback replaces a 2-cell glyph with a 1-cell question mark.
import * as m from '../_build/js/release/build/bridge/bridge.js';
import {strict as assert} from 'node:assert';
import {writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';

const glyphs=['\u200B','a','中'];
const all=new Set();
function generate(s,left,alphabet) {
  all.add(s);
  if(left)for(const ch of alphabet)generate(s+ch,left-1,alphabet);
}
generate('',8,glyphs);
generate('',12,glyphs.slice(1));
const lines=[...all];
const widths=[16,11,9,14,6,7,5,4,3,2,1,2,5,7,9,6,10,12,16,17,21,24,25,32];
function starts(raw,w){
  const a=[0];let used=0;
  for(let i=0;i<raw.length;i++){
    const n=raw[i]==='a'?1:raw[i]==='中'?Math.min(2,w):0;
    if(used+n>w){a.push(i);used=0}
    used+=n;
  }
  return a;
}
const v=m.create(16,2,lines.length+1,64,4,false);
m.append(v,lines.join('\n'));
const trace=createHash('sha256').update(lines.join('\n'));
let probes=0,seeks=0;
const stats=[];
for(const w of widths) {
  m.resize(v,w,2);
  const before=JSON.parse(m.frame(v));
  let steps=0;
  while(!m.measure(v,[128,21,7,513,1][steps++%5])){
    if(steps>lines.length)throw Error('measurement made no progress');
    assert.equal(m.totalRows(v),-1);
  }
  const n=m.totalRows(v);
  const after=JSON.parse(m.frame(v));
  let expected=0;
  for(let i=0;i<lines.length;i++){
    const rows=starts(lines[i],w);
    const rank=m.rank(v,i,0);
    assert.equal(rank,expected,'width '+w+' prefix '+i);
    probes++;
    if((i*323+17)%137===0){
      const inner=(w+i)%rows.length;
      assert.ok(m.seek(v,expected+inner));
      const top=JSON.parse(m.frame(v)).rows[0];
      assert.equal(top.line,i);
      assert.equal(top.start,rows[inner]);
      seeks++;
    }
    expected+=rows.length;
  }
  assert.equal(n,expected);
  trace.update(w+':'+n+'\n');
  stats.push({width:w,rows:n,builds:after.builds-before.builds,steps});
  m.follow(v);
}
const report={status:'PASS',strings:lines.length,probes,seeks,node:process.version,
  corpus:'all lengths 0..8 over {0,1,2}, 0..12 over {1,2}, deduplicated',
  sha256:trace.digest('hex'),stats};
if(process.argv[2])writeFileSync(process.argv[2],JSON.stringify(report,null,2)+'\n');
console.log(report.status,report.strings,probes,seeks);
