// Single version per process. Run through bench/interactive.py.
import {strict as assert} from 'node:assert'
import {performance} from 'node:perf_hooks'
import {pathToFileURL} from 'node:url'
import {resolve} from 'node:path'
import {readFileSync,writeFileSync} from 'node:fs'
import {createHash} from 'node:crypto'
import os from 'node:os'
const [file,dest,size]=process.argv.slice(2)
const {Transcript}=await import(pathToFileURL(resolve(file)))
const quick=size==='quick', warmup=quick?1:3,repetitions=quick?3:9
const round=x=>Math.round(x*1e6)/1e6
const groups={}
const digest=value=>createHash('sha256').update(value).digest('hex')
function measure(name,setup){
  const samples=groups[name]=[]
  for(let i=0;i<=warmup+repetitions;i++){
    const action=setup()
    // Setup, frame checks and semantic hashing are outside the timed loop.
    const {timers,output,work}=action()
    samples.push({phase:i===0?'first':i<=warmup?'warmup':'measured',
      timers:Object.fromEntries(Object.entries(timers).map(([k,v])=>[k,round(v)])),
      work,digest:digest(JSON.stringify(output))})
  }
  assert.equal(new Set(samples.map(s=>s.digest)).size,1,name)
}
for(const height of [24,5000])for(const cache of [512,8]){
  measure('hitLocate-h'+height+'-cache'+cache,()=>{
    const v=new Transcript({width:16,height,...(cache===512?{}:{cacheLines:cache})})
    v.append("xy你\n".repeat(12000))
    assert(v.measure(12000))
    const points=Array.from({length:25},(_,i)=>height===24?i%23:4000+i)
    const hits=Array(points.length),boxes=Array(points.length)
    return ()=>{
      const start=performance.now()
      for(let i=0;i<points.length;i++){
        const h=hits[i]=v.hit(points[i],3)
        boxes[i]=v.locate(h.line,h.offset)
      }
      const ms=performance.now()-start
      for(const [i,y] of points.entries()){
        assert.equal(hits[i].line,12001-height+y)
        assert.equal(boxes[i].row,y)
      }
      return {timers:{pairs:ms},output:[hits,boxes],work:{pairs:points.length}}
    }
  })
}
const n=quick?25000:500000, delta=Math.floor(n*.4)
measure('scroll-'+delta,()=>{
  const v=new Transcript({width:8,height:3})
  v.append("a\n".repeat(n))
  assert(v.measure(n))
  const before=v.frame()
  return ()=>{
    const start=performance.now()
    v.scroll(-delta)
    const ms=performance.now()-start
    const after=v.frame(),from=n-2-delta
    assert.equal(after.anchor.line,from)
    assert.deepEqual(after.rows.map(r=>r.line),[from,from+1,from+2])
    const work={buildsWithFrame:after.builds-before.builds,unitsWithFrame:after.units-before.units}
    assert(work.buildsWithFrame<=4)
    return {timers:{scroll:ms},output:[after.anchor,after.rows],work}
  }
})
const length=quick?16384:262144
for(const kind of ['ascii','mixed'])for(const mode of ['sliced','whole']){
  const input=kind==='ascii'?'x'.repeat(length):'中文ab🧩'.repeat(Math.ceil(length/6))
  const cells=kind==='ascii'?input.length:input.length/6*8
  measure(kind+'-'+mode,()=>{
    const v=new Transcript({width:80,height:3})
    v.append(input)
    // measure() only counts committed lines. The first totalRows read may
    // materialize the live tail and belongs inside both timers.
    let total
    function ready(){
      let calls=0
      do{
        calls++
        assert(calls<=Math.ceil(input.length/4093)+1)
        if(mode==='sliced'?v.measureSlice(4093):v.measure(1)){
          total=v.totalRows
          return calls
        }
        assert.equal(v.totalRows,null)
      }while(true)
    }
    return ()=>{
      const a=performance.now()
      const firstCalls=ready()
      const first=performance.now()-a
      assert.equal(total,Math.ceil(cells/80))
      const before=v.frame()
      const b=performance.now()
      v.resize(64,3)
      const resizeCalls=ready()
      const resize=performance.now()-b
      const after=v.frame()
      assert.equal(total,Math.ceil(cells/64))
      const work={firstCalls,resizeCalls,buildsWithFrame:after.builds-before.builds,
        unitsWithFrame:after.units-before.units,sourceUnits:input.length}
      return {timers:{first,resize},output:[before.rows,after.rows,v.totalRows],work}
    }
  })
  if(mode==='whole')assert.equal(groups[kind+'-sliced'][0].digest,groups[kind+'-whole'][0].digest)
}
writeFileSync(dest,JSON.stringify({node:process.version,cpu:os.cpus()[0].model,
  os:os.release(),warmup,repetitions,sha256:digest(readFileSync(file)),groups},null,2)+'\n')
