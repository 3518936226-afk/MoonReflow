import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const {Transcript,StreamError}=await import(pathToFileURL(resolve(process.argv[2])));
const seg=new Intl.Segmenter('en',{granularity:'grapheme'});
const original=(t,n=0)=>Transcript.prototype.source.call(t,n);
const cases={accepted:0,rejected:0,errors:0,previews:0};
class Summary extends Transcript{ source(k){return super.source(k)?.slice(0,1)??null} }
for (const preview of (process.argv[3]==='plain'?[false]:[false,true])) {
 const Type=preview?Summary:Transcript;
 for(const line of ['','aba','A🐉B','e\u0301x','🇨🇳','家\t中','👨‍👧a','“'+'\\'+'"']){
  const ends=new Set([line.length,...[...seg.segment(line)].map(e=>e.index)]);
  for (const closed of [false,true]) for(const extra of [0,1,4]) {
   const cap=line.length+extra;
   for(let a=0;a<=line.length+1;a++) for(let b=0;b<=line.length+1;b++) for(const ins of ['','X','😀','bb','\r','\n','c\u0301']){
    const t=new Type({maxLineUnits:cap,width:5,height:7});
    for(const c of line)t.append(c,1);
    if (closed)t.append('\n');
    const before=t.styledFrame();
    const next=line.slice(0,a)+ins+line.slice(b);
    const ok=a<=b&&ends.has(a)&&ends.has(b)&&!/[\r\n]/.test(ins)&&next.length<=cap;
    assert.equal(t.edit(0,a,b,ins,9),ok,JSON.stringify({line,cap,a,b,ins,preview}));
    assert.equal(original(t),ok?next:line);
    if(!ok)assert.deepEqual(t.styledFrame(),before);
    cases[ok?'accepted':'rejected']++;
    if (preview)cases.previews++;
   }
  }
 }
 for(const ansi of [true,false]){
  const t=new Type({keepLines:1,maxLineUnits:3,ansi});
  t.append('abc\nxyz');
  for(const id of [0,2,2147483647])assert.equal(t.edit(id,0,0,'X'),false);
  for(const bad of [NaN,1.5,Infinity,-1,2147483648]){
   assert.throws(()=>t.edit(bad,1,0,''),RangeError);cases.errors++;
  }
  t.push(Uint8Array.of(0xf0,0x9f));
  assert.throws(()=>t.edit(-1,1,0,'X'),StreamError);cases.errors++;
  assert.equal(original(t,1),'xyz');
 }
}
console.log(JSON.stringify(cases));
