// Run in a fresh process per profile; pass --expose-gc. Writes raw samples.
import {performance} from 'node:perf_hooks';
import {writeFileSync,readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import os from 'node:os';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
const [mode,dest,bridge,revision="local"]=process.argv.slice(2);
const compiled=bridge?pathToFileURL(resolve(bridge)):new URL('../_build/js/release/build/bridge/bridge.js',import.meta.url);
const m=await import(compiled);
if(!global.gc)throw Error("node --expose-gc required");
const now=()=>performance.now();
const round=n=>Math.round(n*1000)/1000;
function summary(samples){
  const s=samples.toSorted((a,b)=>a-b);
  const q=p=>s[Math.max(0,Math.ceil(s.length*p)-1)];
  return {n:s.length,p50_ms:round(q(.50)),p95_ms:round(q(.95)),max_ms:round(q(1)),samples_ms:samples.map(round)};
}
const r={revision,mode,node:process.version,platform:[os.platform(),os.arch(),os.release()],cpu:os.cpus()[0].model,
  sha256:createHash('sha256').update(readFileSync(compiled)).digest('hex')};
function sample(){global.gc();global.gc();const {rss,heapUsed,external,arrayBuffers}=process.memoryUsage();return {rss,heapUsed,external,arrayBuffers,maxRSS_KiB:process.resourceUsage().maxRSS}}
function check(b){if(!b)throw Error("invariant failed")}
const frame=v=>JSON.parse(m.frame(v));
const line=i=>String(i).padStart(7,'0')+' | '+[
  'request 28 ms   completed • moon test --target wasm',
  '复核线程池中的回调。用户向上翻阅时，不打断阅读。',
  'src/render.mbt · delta = before + "📎"  // 👩🏽‍💻',
  'Ok(174)  GET /v1/events     21 ms / 25 requests',
][i%4];
const v=m.create(80,28,2147483647,256,8,false);
r.before=sample();
if(mode==='million'||mode==='small'||mode==='medium'){
  const n={small:1000,medium:100000,million:1000000}[mode];
  r.lines=n;
  let ingest=0,generate=0,units=0;
  const start=now();
  for(let i=0;i<n;i+=5000){
    const t=now();
    const part=Array.from({length:Math.min(5000,n-i)},(_,j)=>line(i+j)).join('\n')+(i+5000<n?'\n':'');
    units+=part.length;generate+=now()-t;
    const t1=now();m.append(v,part);ingest+=now()-t1;
  }
  const readAt=now(),f=frame(v);r.first_frame_ms=round(now()-readAt);
  r.ingest_ms=round(ingest);r.generation_ms=round(generate);r.wall_to_frame_ms=round(now()-start);
  r.units=units;r.coldStats={units:f.units,builds:f.builds};
  check(f.last===n-1&&f.rows.at(-1).text===line(n-1)&&f.rows.length===28&&f.builds===28);
  r.retained=sample();
  const times=[],resizes=[],held=[];
  for(let i=0;i<121;i++){
    const id=16+(i*65537)%(n-40);
    let t=now();check(m.pin(v,id,12,8));let view=frame(v);
    if(i>20)times.push(now()-t);
    check(view.rows[8].line===id&&view.rows[8].start<=12&&view.rows[8].end>12);
    t=now();m.resize(v,[33,57,93,80][i%4],28);view=frame(v);
    if(i>20)resizes.push(now()-t);
    check(view.rows[8].line===id&&view.rows[8].start<=12&&view.rows[8].end>12);
    t=now();const same=frame(v);if(i>20)held.push(now()-t);
    check(same.units===view.units&&same.builds===view.builds);
  }
  r.pin_and_frame=summary(times);r.resize_and_frame=summary(resizes);r.same_frame=summary(held);
  m.resize(v,80,28);let t=now(),steps=0;
  while(!m.measure(v,2048)){steps++;if(steps>n/2048+1)throw Error("index progress")}
  r.index_ms=round(now()-t);r.index_steps=steps+1;
  r.physicalRows=m.totalRows(v);check(r.physicalRows===n);
  const jumps=[];
  for(let i=0;i<121;i++){
    const target=(i*138131+69)%(n-28);t=now();
    check(m.seek(v,target));
    const view=frame(v);
    if(i>20)jumps.push(now()-t);
    check(view.rows[0].text===line(target)&&m.rank(v,target,3)===target);
  }
  r.seek_and_frame=summary(jumps);
  r.indexed=sample();
  r.cached=m.cached(v);
}else if(mode==='long'){
  const result={};
  for(const [name,chunk] of [['ascii','abcdefgh'.repeat(125000)],['mixed','中文ab🧩'.repeat(100000)]]){
    const doc=m.create(80,25,64,16,8,false);
    const t=now();m.append(doc,chunk);const f=frame(doc);
    const first=now()-t;
    const resizes=[],stream=[],initial=[];
    const afterFirst=sample();
    const integrity=createHash('sha256');
    for(let i=0;i<23;i++){
      let t1=now();m.resize(doc,[50,74,113,128][i%4],25);let current=frame(doc);
      (i>=3?resizes:initial).push(now()-t1);
      integrity.update(JSON.stringify(current.rows));
      check(current.rows.at(-1).end===chunk.length+i*2);
      t1=now();m.append(doc,'xy');const after=frame(doc);
      if(i>=3)stream.push(now()-t1);
      check(after.rows.at(-1).end===chunk.length+i*2+2);
      integrity.update(JSON.stringify(after.rows));
    }
    result[name]={units:chunk.length,first_ms:round(first),first_frame_memory:afterFirst,initial_resizes_ms:initial.map(round),frames_sha256:integrity.digest("hex"),resize:summary(resizes),append:summary(stream),memory:sample()};
  }
  r.line=result;
}else if(mode==='retention'){
  const doc=m.create(1,1,1,512,8,false);
  m.append(doc,'中'.repeat(1000000));frame(doc);
  r.atPeak=sample();r.entriesBefore=m.cached(doc);
  m.append(doc,'\nx');frame(doc);
  r.after=sample();r.entriesAfter=m.cached(doc);
  check(r.entriesAfter<=1);
}else{throw Error("small|medium|million|long|retention")}
r.status="PASS";
writeFileSync(dest,JSON.stringify(r,null,2)+'\n');
console.log(mode,r.ingest_ms,r.first_frame_ms,r.pin_and_frame?.p95_ms,r.resize_and_frame?.p95_ms,r.index_ms,r.retained?.rss,
            r.line?.ascii.resize.p50_ms,r.line?.mixed.resize.p50_ms,r.entriesAfter);
