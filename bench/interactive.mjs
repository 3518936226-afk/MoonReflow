// node bench/interactive.mjs PATH_TO_0.1.0_INDEX PATH_TO_CURRENT_INDEX OUTPUT
import {strict as assert} from 'node:assert'
import {performance} from 'node:perf_hooks'
import {pathToFileURL} from 'node:url'
import {resolve} from 'node:path'
import {readFileSync,writeFileSync} from 'node:fs'
import {createHash} from 'node:crypto'
const [base,current,dest]=process.argv.slice(2)
const hash=p=>createHash('sha256').update(readFileSync(p)).digest('hex')
const modules=await Promise.all([base,current].map(p=>import(pathToFileURL(resolve(p)))))
const round=n=>Math.round(n*10000)/10000
function jump({Transcript}){
  const v=new Transcript({width:8,height:3,cacheLines:512})
  v.append("a\n".repeat(500000))
  assert(v.measure(500000))
  const old=v.frame()
  const start=performance.now()
  v.scroll(-200000)
  const ms=performance.now()-start
  const frame=v.frame()
  assert.equal(frame.anchor.line,299998)
  assert.deepEqual(frame.rows.map(r=>r.line),[299998,299999,300000])
  return {ms:round(ms),buildsIncludingFrame:frame.builds-old.builds,scannedIncludingFrame:frame.units-old.units}
}
function point({Transcript}){
  const v=new Transcript({width:16,height:5000,cacheLines:8})
  v.append("xy你\n".repeat(12000))
  assert(v.measure(12000))
  const t=performance.now()
  for(let i=0;i<25;i++){
    const y=4000+i
    const hit=v.hit(y,3)
    assert.equal(hit.line,7001+y)
    assert.equal(v.locate(hit.line,hit.offset).row,y)
  }
  return round(performance.now()-t)
}
function budget({Transcript},term){
  const v=new Transcript({width:80,height:2})
  v.append('中文ab🧩'.repeat(100000)+term)
  const elapsed=[]
  let done=false
  while(!done){
    const t=performance.now()
    done=v.measureSlice(4093)
    elapsed.push(performance.now()-t)
    if(!done)assert.equal(v.totalRows,null)
    assert(elapsed.length<180)
  }
  const t=performance.now(),rows=v.totalRows
  const readMs=performance.now()-t
  assert.equal(rows,10000+term.length)
  const times=elapsed.sort((a,b)=>a-b)
  return {rows,calls:times.length,p50:round(times[Math.floor(times.length*.5)]),
    p95:round(times[Math.floor(times.length*.95)]),max:round(times.at(-1)),readMs:round(readMs)}
}
const samples=[]
for(let rep=0;rep<5;rep++){
  for(const version of rep%2?[1,0]:[0,1]){
    const lib=modules[version]
    const move=jump(lib),pairMs=point(lib)
    if(version)assert(move.buildsIncludingFrame<=4)
    samples.push({rep,version,move,pairMs})
  }
}
const result={node:process.version,hashes:[hash(base),hash(current)],samples,
  sliced:[budget(modules[1],''),budget(modules[1],'\n')]}
result.summary=modules.map((_,version)=>{
  const rows=samples.filter(r=>r.version===version)
  const median=fn=>rows.map(fn).sort((a,b)=>a-b)[2]
  return {version,scrollMs:median(r=>r.move.ms),buildsWithFrame:median(r=>r.move.buildsIncludingFrame),twentyFiveHitLocatePairsMs:median(r=>r.pairMs)}
})
console.log(result.summary,result.sliced)
writeFileSync(dest,JSON.stringify(result,null,2)+'\n')
