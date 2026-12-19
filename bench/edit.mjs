// Run in a fresh Node process for each bundled library. No absolute speed target.
import {strict as assert} from 'node:assert';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {performance} from 'node:perf_hooks';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const path=resolve(process.argv[2]);
const {Transcript}=await import(pathToFileURL(path));
const samples=[];
for(const units of [1024,65536,1048576]){
  const t=new Transcript({maxLineUnits:units});
  t.append('A'.repeat(units)+'\n');
  let first='A';
  const checks={
    reversed:()=>assert.equal(t.edit(0,1,0,'X'),false),
    overflow:()=>assert.equal(t.edit(0,0,0,'X'),false),
    replace:()=>assert.equal(t.edit(0,0,1,first=first==='A'?'B':'A'),true),
    source:()=>assert.equal(t.source(0).length,units)
  };
  for(const [op,run] of Object.entries(checks)){
    const ms=[];
    for(let i=-3;i<11;i++){
      const start=performance.now();
      run();
      if(i>=0)ms.push(performance.now()-start);
    }
    assert.equal(t.source(0),first+'A'.repeat(units-1));
    samples.push({units,op,ms});
  }
}
console.log(JSON.stringify({node:process.version,warmups:3,sha256:createHash('sha256').update(readFileSync(path)).digest('hex'),samples}));
