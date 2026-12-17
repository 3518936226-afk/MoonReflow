// Differential decoder checks. Node's fatal TextDecoder uses a different
// implementation. ignoreBOM=true asks it to return U+FEFF unchanged.
import * as flow from '../_build/js/release/build/bridge/bridge.js';
import {writeFileSync} from 'node:fs';
import {strict as assert} from 'node:assert';
const dest=process.argv[2];
const encoder=new TextEncoder();
const native=()=>new TextDecoder('utf-8',{fatal:true,ignoreBOM:true});
const seed=0xd3c0de;
let state=seed;
function rand(n){
  state ^= state<<13;state ^= state>>>17;state ^= state<<5;
  return (state>>>0)%n;
}
let checks=0,scalars=0,batches=0,rejected=0,truncated=0;
function check(chunks) {
  checks++;
  const m=flow.decoder(),ref=native();
  let pos=0;
  for(const input of chunks) {
    const result=JSON.parse(flow.decode(m,input));
    let v,invalid=false;
    try {v=ref.decode(input,{stream:true})}catch(e){if(!(e instanceof TypeError))throw e;invalid=true}
    if(invalid) {
      assert.equal(result.error,'invalid');
      assert.equal(flow.position(m),pos);
      assert.ok(result.offset>=pos&&result.offset<pos+input.length);
      rejected++;return;
    }
    assert.equal(result,v);
    pos+=input.length;
    assert.equal(flow.position(m),pos);
  }
  const tail=JSON.parse(flow.finish(m));
  let invalid=false;
  try {assert.equal(ref.decode(),'')}catch(e){if(!(e instanceof TypeError))throw e;invalid=true}
  if(invalid) {
    assert.equal(tail.error,'truncated');
    assert.ok(tail.offset>=pos-3&&tail.offset<pos&&tail.need>=1&&tail.need<=3);
    truncated++;
  } else assert.equal(tail,null);
}
try {
  for(let i=0;i<65536;i++){
    const b=new Uint8Array([i>>8,i&255]);
    check([b]);check([b.subarray(0,1),b.subarray(1)]);
  }
  let code=[];
  for(let i=0;i<=0x10ffff;i++){
    if(i>=0xd800&&i<=0xdfff)continue;
    scalars++;code.push(i);
    if(code.length===2048||i===0x10ffff) {
      const input=encoder.encode(String.fromCodePoint(...code));code=[];batches++;
      const slices=[];
      for(let p=0;p<input.length;){
        const n=p+1+rand(79);
        slices.push(input.subarray(p,n));p=n;
      }
      check(slices);
    }
  }
  for(let i=0;i<12000;i++) {
    const valid=encoder.encode('\uFEFF'+String.fromCodePoint(0x10000+rand(0x100000))+'👩🏽‍💻 令á\u0000');
    const offset=rand(valid.length);
    if(i%2===0)valid[offset]=rand(256);
    const buf=i%2?valid.subarray(0,offset):valid;
    check(Array.from(buf,b=>Uint8Array.of(b)));
  }
  const report={status:"PASS",runtime:process.version,icu:process.versions.icu,reference:"TextDecoder(utf-8, fatal, ignoreBOM)",seed,
    bytePairs:65536,partitionsPerPair:2,scalars,batches,random:12000,checks,rejected,truncated};
  if(dest)writeFileSync(dest,JSON.stringify(report,null,2)+'\n');
  console.log(JSON.stringify(report));
} catch(e) {
  console.error('Failed at case',checks,'seed',seed,'state',state);throw e;
}
