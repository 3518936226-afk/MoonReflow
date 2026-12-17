import {createHash} from 'node:crypto';
import {writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import {strict as assert} from 'node:assert';
import os from 'node:os';
import {performance} from 'node:perf_hooks';
const [src,dest,size]=process.argv.slice(2);
const api=await import(pathToFileURL(resolve(src)));
const round=x=>Math.round(x*1e4)/1e4;
const build=(mode,n)=>{
  const line=i=>{
    const id=String(i).padStart(7,'0')+' | ';
    if(mode==='sparse'&&i%257===0)return id+'异常记录'.repeat(22)+'\tend';
    if(mode==='wrapped')return id+'观察滚动位置和布局稳定性。'.repeat(4);
    return id+['src/trace.mbt  foo(bar, 200) ok','写入索引时仍可继续阅读 👩🏽‍💻','传输进度  445 / 448 records','校验日志，保留原文 📎'][i%4];
  };
  const hash=createHash('sha256');
  const v=api.create(80,24,2147483647,128,4,false);
  for(let i=0;i<n;i+=5000){
    const part=Array.from({length:Math.min(5000,n-i)},(_,j)=>line(i+j));
    api.append(v,(i?'\n':'')+part.join('\n'));
  }
  const actions=[];
  for(const w of [80,64,88,72,60,79]){
    const before=JSON.parse(api.frame(v));
    const start=performance.now();
    api.resize(v,w,24);
    let calls=1;
    while(!api.measure(v,2048)) {
      if(++calls>n/2048+2)throw new Error('No progress');
    }
    const total=api.totalRows(v);
    const ready=performance.now()-start;
    const after=JSON.parse(api.frame(v));
    const record={width:w,total,calls,directory_ms:round(ready),builds_with_frame:after.builds-before.builds,
      units_with_frame:after.units-before.units};
    if(mode==='flat')assert.equal(total,n);
    if(mode==='wrapped')assert.ok(total>n);
    for(const id of [0,257,Math.floor(n/2),n-24,n-1]) {
      const rank=api.rank(v,id,0);
      assert.ok(rank>=0&&rank<total&&api.seek(v,rank));
      const page=JSON.parse(api.frame(v));
      assert.equal(page.rows[0].line,id);
      assert.equal(page.rows[0].start,0);
      hash.update(JSON.stringify([rank,total,page.rows]));
    }
    api.follow(v);actions.push(record);
  }
  return {mode,lines:n,actions,sha256:hash.digest('hex')};
};
const n=Number(size);
const result={runtime:process.version,cpu:os.cpus()[0].model,platform:os.release(),
  profiles:[build('flat',n),build('sparse',n),build('wrapped',Math.min(30000,n))]};
result.maxRSS_KiB=process.resourceUsage().maxRSS;
writeFileSync(dest,JSON.stringify(result,null,2)+'\n');
