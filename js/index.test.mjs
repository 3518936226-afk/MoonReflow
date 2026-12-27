import {strict as assert} from 'node:assert';
import {test} from 'node:test';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const entry=process.argv[2] ? pathToFileURL(resolve(process.argv[2])) : new URL('./index.mjs',import.meta.url);
const {Transcript,StreamError,wrap,columns,boundaries,applyPatch,palette,styleId} = await import(entry);
const {orderedReader} = await import(new URL('./ordered-example.mjs',entry));
const bytes = s => new TextEncoder().encode(s);

test('two screen hits select the underlying text across resize, duplicates and retention',()=>{
  const v=new Transcript({width:5,height:8,keepLines:4,ansi:true});
  const line='A中\u{1f469}\u200d\u{1f4bb} file.mbt:136:24  ';
  v.push(bytes('\x1b[31m'+line+'\x1b[0m\r\n\r\nZ'));
  assert.ok(v.pin(0,1));
  const a=v.hit(0,2), b=v.locate(2,0);
  assert.ok(a&&b);
  const end=v.hit(b.row,b.column);
  const want=line.slice(1)+'\n\nZ';
  assert.equal(v.selectedText(end,a),want);
  v.resize(2,2);
  v.append('\n'+line);
  assert.equal(v.selectedText(a,end),want);
  v.append('\nnew');
  assert.equal(v.selectedText(a,end),null);
  assert.equal(v.selectedText(end,{line:3,offset:100}),null);
  assert.throws(()=>v.selectedText(end,{line:3,offset:0.5}),RangeError);
});

test('every UTF-16 endpoint pair agrees with Intl.Segmenter on a mixed source',()=>{
  const lines=['e\u0301👩🏽‍💻\t','', '🇨🇳中\x1b\x00  ',''];
  const v=new Transcript({width:1,height:2});
  v.append(lines.join('\r\n'));
  const seg=new Intl.Segmenter('en',{granularity:'grapheme'});
  const points=[];
  let base=0;
  for(const [line,s] of lines.entries()){
    for(const {segment,index} of seg.segment(s)){
      const start=base+index, end=start+segment.length;
      for(let k=0;k<segment.length;k++)points.push({line,offset:index+k,start,end});
    }
    base+=s.length;
    points.push({line,offset:s.length,start:base,end:base});
    base++;
  }
  const raw=lines.join('\n');
  for(const a of points)for(const b of points){
    assert.equal(v.selectedText(a,b),raw.slice(Math.min(a.start,b.start),Math.max(a.end,b.end)));
  }
});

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

test('SGR is opt-in and changes only the styled frame contract',()=>{
  const raw='\x1b[31mA你\x1b[m!\n📎';
  const p=new Transcript();
  p.append(raw);
  assert.equal(p.source(0),raw.split('\n')[0]);
  assert.equal(p.frame().rows[0].text,'?[31mA你?[m!');
  const v=new Transcript({width:3,height:4,ansi:true});
  const read=v.styledReader(),plain=v.reader();
  let rows=[];
  for(const b of bytes(raw)){
    v.push(Uint8Array.of(b));
    rows=applyPatch(rows,read.read());
    assert.deepEqual(rows,v.styledFrame().rows);
  }
  v.finish();
  assert.equal(v.bytePosition,bytes(raw).length);
  assert.equal(v.source(0),'A你!');
  assert.deepEqual(v.find('你!'),{line:0,start:1,end:3});
  assert.deepEqual(rows.map(r=>r.text),['A你','!','📎']);
  assert.deepEqual(rows[0].spans,[{style:2,start:0,end:2,textStart:0,textEnd:2,column:0,columns:3}]);
  assert.deepEqual(rows.map(({spans,...r})=>r),v.frame().rows);
  plain.read();
  assert.equal(v.restyle(0,0,2,styleId(2,true)),true);
  assert.equal(plain.read().updates.length,0);
  const patch=read.read();
  assert.deepEqual(patch.updates.map(([y])=>y),[0]);
  rows=applyPatch(rows,patch);
  assert.deepEqual(palette(rows[0].spans[0].style),{fg:2,bold:true});
  assert(v.edit(0,0,1,'e\u0301',-1));
  assert.equal(v.restyle(0,0,1,42),false);
  assert.equal(v.styledFrame().rows[0].spans[0].style,-1);
  assert.deepEqual(applyPatch(rows,read.read()),v.styledFrame().rows);
  read.reset();
  assert.deepEqual(applyPatch([],read.read()),v.styledFrame().rows);
});

test('mixed string and byte ingestion preserve parser state, rollback and finish',()=>{
  const v=new Transcript({ansi:true,maxLineUnits:3,height:4,keepLines:2});
  v.append('a\r\x1b[');
  v.push(bytes('3'));
  const check=v.styledFrame();
  assert.throws(()=>v.push(bytes('1m\nx\n\x1b[mxxxx')),e=>e instanceof StreamError&&e.code==='limit'&&e.offset===1);
  assert.deepEqual(v.styledFrame(),check);
  v.append('2m\n');
  v.push(Uint8Array.of(0xf0));
  for (const f of [()=>v.finish(),()=>v.append('x'),()=>v.edit(1,0,0,'x')]){
    assert.throws(f,e=>e.code==='truncated'&&e.offset===1&&e.need===3);
  }
  v.push(bytes('📎').subarray(1));
  v.append('\x1b[');
  assert.throws(()=>v.finish(),e=>e.code==='limit'&&e.offset===5);
  assert(v.edit(0,0,1,'b'));
  v.append('1mz');
  v.finish();
  v.append('\nc');
  assert.deepEqual(v.styledFrame().rows.map(r=>r.spans.map(s=>s.style)),[[3,515],[0]]);
  assert.equal(v.bytePosition,5);
  assert.equal(v.source(1),'📎z');
});

test('palette, custom IDs and invalid arguments are explicit',()=>{
  for(let n=-1;n<=255;n++)for(const strong of [true,false]){
    const id=styleId(n,strong);
    assert.equal(id,n+1+(strong?512:0));
    assert.deepEqual(palette(id),{fg:n,bold:strong});
  }
  for(const id of [-1,257,511,769,2147483647])assert.equal(palette(id),null);
  for(const fg of [-2,256,511,Infinity])assert.throws(()=>styleId(fg),RangeError);
  assert.throws(()=>styleId(0,1),TypeError);
  assert.throws(()=>new Transcript({ansi:'yes'}),TypeError);
  const v=new Transcript();
  v.append('hi',-2147483648);
  const before=v.styledFrame();
  assert.equal(before.rows[0].spans[0].style,-2147483648);
  assert.throws(()=>v.restyle(0,0,1,0.1),RangeError);
  assert.throws(()=>v.edit(0,0,1,'x',2147483648),RangeError);
  assert.throws(()=>v.append('x',true),RangeError);
  assert.throws(()=>v.styledReader({allowShift:2}),TypeError);
  assert.deepEqual(v.styledFrame(),before);
  const a=new Transcript({ansi:true});
  assert.throws(()=>a.append('a',1),TypeError);
  a.append('\x1b');
  a.finish();
  assert.equal(a.source(0),'\x1b');
});

test('local callbacks resync at a gap and ignore callbacks queued before that sync',()=>{
  for(const styled of [false,true]){
    const v=new Transcript({width:8,height:3});
    v.append('a\nb\nc');
    const open=()=>orderedReader(styled?v.styledReader():v.reader());
    const live=open(), delayed=open();
    const expected=()=> (styled?v.styledFrame():v.frame()).rows;
    const change=(line,text,id)=>assert.ok(styled?v.restyle(line,0,1,id):v.edit(line,0,1,text));
    assert.deepEqual(live.send()(),expected());
    assert.deepEqual(delayed.send()(),expected());
    change(0,'X',7);
    const late=delayed.send();
    assert.deepEqual(live.send()(),expected());
    change(2,'Z',9);
    const gap=delayed.send();
    change(1,'Y',5);
    const queued=delayed.send();
    assert.deepEqual(gap(),expected());
    change(1,'B',1);
    assert.deepEqual(delayed.send()(),expected());
    for(const deliver of [late,queued,gap]) assert.deepEqual(deliver(),expected());
    const stale=live.send();
    v.append('\nd');
    assert.deepEqual(live.reset(),expected());
    assert.deepEqual(stale(),expected());
  }
});

test('edit enforces maxLineUnits against true source length when source is overridden',()=>{
  class Abbreviated extends Transcript {
    source(line) { return super.source(line)?.slice(0,1) ?? null; }
  }
  const v=new Abbreviated({maxLineUnits:3});
  v.append('abc');
  assert.equal(v.edit(0,0,0,'X'),false);
  assert.equal(v.frame().rows[0].text,'abc');
  assert.ok(v.edit(0,2,3,''));
  assert.equal(v.edit(0,0,0,'😀'),false);
  assert.ok(v.edit(0,0,0,'X'));
  assert.equal(v.frame().rows[0].text,'Xab');
  assert.equal(v.edit(99,0,0,'X'),false);
});
