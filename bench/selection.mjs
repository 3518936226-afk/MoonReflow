// Check source identity before timing. Run against a standalone kit.
import {strict as assert} from 'node:assert';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const entry=resolve(process.argv[2]);
const {Transcript}=await import(pathToFileURL(entry));
const file=new URL('../examples/moonetui/pilot/compile.txt',import.meta.url);
const lines=readFileSync(file,'utf8').replaceAll('\r\n','\n').split('\n');
const matches=lines.flatMap((s,i)=>s.includes(':136:24')?[i]:[]);
assert.equal(matches.length,2);
const doc=new Transcript({width:80,height:10});
doc.append(lines.join('\n'));
const cases=[];
for(const line of matches){
  const prev=line-1;
  assert.ok(doc.pin(prev,0,0));
  const offset=lines[line].indexOf(':136:24')+6;
  const cell=doc.locate(line,offset);
  const a=doc.hit(0,0),b=doc.hit(cell.row,cell.column);
  assert.equal(b.line,line);
  const expected=lines[prev]+'\n'+lines[line].slice(0,offset+1);
  doc.append('\n'+expected);
  for(const width of [36,20,80]){
    doc.resize(width,10);
    assert.equal(doc.selectedText(b,a),expected);
  }
  cases.push({line,code:lines[prev],widths:[36,20,80]});
}
assert.notEqual(cases[0].code,cases[1].code);

// The two paths return identical text. The baseline already knows valid
// grapheme boundaries and copies the whole line through the JS bridge.
const samples=[];
for(const units of [1024,65536,1048576]){
  const t=new Transcript({maxLineUnits:units});
  t.append('A'.repeat(units-2)+'中B\n');
  for(const pos of [0,units-2]){
    const p={line:0,offset:pos}, expected=pos===0?'A':'中';
    const paths={
      sourceSlice:()=>t.source(0).slice(pos,pos+1),
      selectedText:()=>t.selectedText(p,p)
    };
    const ms={sourceSlice:[],selectedText:[]};
    for(let i=-3;i<15;i++){
      const order=Object.keys(paths);
      if(i%2)order.reverse();
      for(const name of order){
        const start=performance.now();
        const answer=paths[name]();
        const elapsed=performance.now()-start;
        assert.equal(answer,expected);
        if(i>=0)ms[name].push(elapsed);
      }
    }
    samples.push({units,pos,ms});
  }
}
console.log(JSON.stringify({
  node:process.version,librarySHA256:createHash('sha256').update(readFileSync(entry)).digest('hex'),
  cases,samples
},null,2));
