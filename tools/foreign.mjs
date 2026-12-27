// Call the low-level ABI directly. No TypeScript or public wrapper guards.
import * as m from '../_build/js/release/build/bridge/bridge.js';
import {strict as assert} from 'node:assert';
const tests=[];
function run(label,fn) {
  try {fn();tests.push([label,true])}catch(e){tests.push([label,false,e.message.slice(0,180)])}
}
const make=()=>m.create(2,5,10,4,8,false);
run('split surrogate before commit',()=>{
  const v=make();
  const accepted=m.tryAppend(v,'\ud83d',80);
  m.frame(v);
  const second=m.tryAppend(v,'\ude00',80);
  const source=JSON.parse(m.source(v,0));
  const row=JSON.parse(m.frame(v)).rows[0];
  assert.deepEqual({accepted,second,source,end:row.end,text:row.text},{accepted:false,second:false,source:'',end:0,text:''});
});
run('NaN cannot mutate text or corrupt measured height',()=>{
  const v=make();m.append(v,'abc\ndef');m.measure(v,10);m.frame(v);
  const accepted=m.edit(v,NaN,0,1,'ZZZ');
  assert.deepEqual([accepted,JSON.parse(m.source(v,0)),JSON.parse(m.frame(v)).rows.length,m.totalRows(v)],[false,'abc',4,4]);
});
run('fractional cell and line',()=>{
  const v=make();m.append(v,'abc');
  assert.equal(JSON.parse(m.hit(v,0.5,0)),null);
  assert.equal(m.pin(v,0.5,0,0),false);
  assert.equal(m.tryAppend(v,'xyz',3.5),false);
});
run('all foreign coordinate calls reject non-Int32',()=>{
  const v=make();m.append(v,'abc\ndef');m.measure(v,10);
  const initial=m.frame(v);
  assert.equal(JSON.parse(m.selectedText(v,1,1,0,1)),'bc\nde');
  for(const n of [0.5,NaN,Infinity,-Infinity,2147483648,-2147483649,"0",true,null,undefined]) {
    assert.equal(m.edit(v,n,0,1,'Z'),false);assert.equal(m.edit(v,0,n,1,'Z'),false);
    assert.equal(m.pin(v,0,0,n),false);assert.equal(m.rank(v,n,0),-1);
    assert.equal(m.source(v,n),'null');assert.equal(m.sourceLength(v,n),-1);
    assert.equal(m.locate(v,0,n),'null');
    for(let i=0;i<4;i++) {
      const ends=[0,0,1,1];
      ends[i]=n;
      assert.equal(m.selectedText(v,...ends),'null');
    }
    assert.equal(m.measure(v,n),false);assert.equal(m.tryAppend(v,'x',n),false);
    assert.throws(()=>m.resize(v,n,3));assert.throws(()=>m.scroll(v,n));
    assert.throws(()=>m.create(8,n,8,8,8,true));
    assert.equal(m.frame(v),initial);
  }
});
run('well-formed strings and bytes only',()=>{
  const v=make(),d=m.decoder();
  for(const bad of ['\ud83d','q\udfff','\ud83d\t',null,undefined,1,{}]) {
    assert.equal(m.tryAppend(v,bad,80),false);assert.equal(m.edit(v,0,0,0,bad),false);
    assert.throws(()=>m.append(v,bad));assert.throws(()=>m.wrap(bad,4,8,false));
    assert.throws(()=>m.segments(bad));assert.throws(()=>m.columns(bad,false));
  }
  assert.throws(()=>m.ingest(d,v,[256],12));assert.throws(()=>m.decode(d,{}));
  assert.equal(m.position(d),0);assert.equal(m.tryAppend(v,'😀',8),true);
  assert.equal(JSON.parse(m.source(v,0)),'😀');
  assert.equal(m.sourceLength(v,0),2);
  assert.equal(m.sourceLength(v,99),-1);
  assert.equal(m.sourceLength(v,-1),-1);
});
run('styled calls validate scalar text, signed IDs and transaction parameters',()=>{
  const v=make(),r=m.ansiReader();
  m.append(v,'abc');
  const initial=m.styledFrame(v);
  for(const x of [NaN,-2147483649,2147483648,'0',.5,null]){
    assert.equal(m.restyle(v,0,0,1,x),false);
    assert.equal(m.appendStyled(v,'a',x,20),false);
    assert.equal(m.editStyled(v,0,0,1,'y',x),false);
    assert.throws(()=>m.palette(x));
    assert.throws(()=>m.ansiIngest(r,v,Uint8Array.of(65),x));
  }
  assert.equal(m.styleId(511,false),-1);
  assert.throws(()=>m.styleId(1,1));
  assert.throws(()=>m.ansiIngest(r,v,[],12));
  assert.throws(()=>m.ansiAppend(r,v,'\ud800',12));
  assert.equal(m.editStyled(v,0,0,1,'\ud800',0),false);
  assert.throws(()=>m.styledUpdate(m.styledScreen(),v,1));
  assert.equal(m.ansiPosition(r),0);
  assert.equal(m.styledFrame(v),initial);
});
for(const test of tests)console.log(JSON.stringify(test));
if(tests.some(([,ok])=>!ok))process.exitCode=1;
