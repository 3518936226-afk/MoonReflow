import {strict as assert} from 'node:assert';
import {test} from 'node:test';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const {Transcript,StreamError,wrap,columns,boundaries,applyPatch} = await import(
  process.argv[2] ? pathToFileURL(resolve(process.argv[2])) : new URL('./index.mjs',import.meta.url));
const bytes = s => new TextEncoder().encode(s);

test('pin, resize, locate, search and exact seek preserve source identity',()=>{
  const v = new Transcript({width:5,height:3});
  v.append('A📎\nx1\nline is long\n中文👋\nend');
  const match=v.find('is long');
  assert.deepEqual(match,{line:2,start:5,end:12});
  assert.ok(v.pin(match.line,match.start,1));
  assert.equal(v.frame().rows[1].text,'is lo');
  v.resize(3,4);
  const box=v.locate(2,5);
  assert.deepEqual(v.hit(box.row,box.column),{line:2,offset:5,at:1});
  assert.equal(v.totalRows,null);
  assert.equal(v.measure(1),false);
  assert.ok(v.measure(100));
  assert.ok(v.seek(v.rank(3)));
  assert.equal(v.frame().rows[0].text,'中');
  v.follow();
  assert.equal(v.frame().anchor,null);
});

test('bytes and text may mix only between scalars, with rollback on a line limit',()=>{
  const v=new Transcript({maxLineUnits:2});
  const b=bytes('👋');
  v.push(b.subarray(0,2));
  assert.throws(()=>v.finish(),e=>e instanceof StreamError&&e.code==='truncated'&&e.offset===0&&e.need===2);
  assert.throws(()=>v.append('hi'), StreamError);
  assert.throws(()=>v.push(Uint8Array.of(0x41)),e=>e.code==='invalid'&&e.offset===2);
  assert.equal(v.bytePosition,2);
  v.push(b.subarray(2)); v.finish();
  assert.throws(()=>v.push(bytes('!')),e=>e.code==='limit'&&e.offset===4);
  assert.equal(v.source(0),'👋'); assert.equal(v.bytePosition,4);
  assert.equal(v.edit(0,0,0,'!'),false);
  v.append('\nok'); assert.equal(v.source(1),'ok');
  assert.equal(v.bytePosition,4);
});

test('JS host never approximates a coordinate or accepts broken UTF-16',()=>{
  assert.throws(()=>new Transcript({width:0}),RangeError);
  assert.throws(()=>new Transcript({keepLines:Infinity}),RangeError);
  assert.throws(()=>new Transcript({ambiguousWide:1}),TypeError);
  const v=new Transcript({width:2,height:4});
  v.append('abc\ndef');
  assert.throws(()=>v.append('\ud800'),TypeError);
  assert.throws(()=>v.resize(3.25,1),RangeError);
  assert.throws(()=>v.seek(2**53),RangeError);
  assert.throws(()=>v.edit(NaN,0,1,'!'),RangeError);
  assert.throws(()=>v.push([1,2]),TypeError);
  assert.equal(v.source(0),'abc');
  assert.equal(v.hit(30,0),null);assert.equal(v.source(20),null);
  assert.equal(v.pin(0,999),false);
});

test('two live readers replay independently, including a lost-frame reset',()=>{
  const v=new Transcript({width:5,height:3,keepLines:10});
  const a=v.reader(),b=v.reader({allowShift:false});
  let first=[],second=[];
  for(let i=0;i<64;i++){
    v.append('行'+i+'\n');
    if(i===40)a.reset();
    const p=a.read();
    if(i===40)assert.equal(p.updates.length,p.length);
    first=applyPatch(first,p);
    assert.deepEqual(first,v.frame().rows);
    if(i%3===0){const q=b.read();assert.equal(q.shift,0);
      second=applyPatch(second,q);assert.deepEqual(first,second)}
  }
});

test('policy helpers include wide ambiguous characters and no terminal actions',()=>{
  assert.equal(columns('·'),1);assert.equal(columns('·',true),2);
  assert.deepEqual(boundaries('👩🏽‍💻é'),[0,7,9]);
  assert.equal(wrap('a\u001b\t!',{width:5,tabStop:4})[0].text,'a?  !');
});

test('cooperative indexing includes the tail and withholds partial ranks',()=>{
const v=new Transcript({width:6,height:2})
v.append('abc\n'+'🧩abc'.repeat(9000))
assert.equal(v.measureSlice(5),false)
assert.equal(v.measuredLines,1)
assert.equal(v.totalRows,null)
assert.equal(v.rank(1,0),null)
assert.equal(v.seek(0),false)
let i=0
while(!v.measureSlice(511))assert(++i<100)
assert(i>80)
assert.equal(v.totalRows,wrap('abc\n'+'🧩abc'.repeat(9000),{width:6}).length)
})
