// Compare incremental work against full hard-line measurement on an independent viewport.
import * as api from '../_build/js/release/build/bridge/bridge.js'
import {strict as assert} from 'node:assert'
import {writeFileSync} from 'node:fs'
const seed=61219, dest=process.argv[2]
let random=seed, finished=0, calls=0, seeks=0
function next(n){random=(Math.imul(random,1664525)+1013904223)>>>0;return (random>>>8)%n}
const atoms=['','a','🇺','🇸','✈','\ufe0f','\u0301','你','👩🏽‍💻','\t','\n','\r\n','\r','\x1b','🏻','串'.repeat(31)]
const atom=()=>atoms[next(atoms.length)]
const frames=v=>{const {units,builds,...f}=JSON.parse(api.frame(v));return f}
let trace=[]
const record=(status,extra={})=>writeFileSync(dest,JSON.stringify({status,seed,calls,finished,seeks,...extra},null,2)+'\n')
try {
  for(let trial=0;trial<128;trial++){
    const keep=1+next(14),cache=1+next(4)
    const [a,b]=[0,1].map(()=>api.create(7,4,keep,cache,4,false))
    trace=[[trial,keep,cache]]
    for(let step=0;step<100;step++){
      const q=next(10)
      if(q<6){
        const s=atom()+atom()+atom()
        trace.push(['append',s]);api.append(a,s);api.append(b,s)
      }else if(q===6){
        const w=1+next(12),h=1+next(7)
        trace.push(['resize',w,h]);api.resize(a,w,h);api.resize(b,w,h)
      }else if(q===7){
        const line=frames(a).last,s=atom()
        trace.push(['edit',line,s]);assert.equal(api.edit(a,line,0,0,s),api.edit(b,line,0,0,s))
      }else if(q===8){
        const n=next(11)-5;trace.push(['scroll',n]);api.scroll(a,n);api.scroll(b,n)
      }else{
        trace.push(['read']);assert.deepEqual(frames(a),frames(b))
      }
      const budget=1+next(13)
      let done=api.measureSlice(a,budget)
      trace.push(['slice',budget]);calls++
      if(step%11===10 || step===99){
        for(let n=0;!done;n++){
          assert(n<5000)
          done=api.measureSlice(a,7);calls++
        }
      }
      if(!done){assert.equal(api.totalRows(a),-1);continue}
      finished++
      assert(api.measure(b,keep))
      const total=api.totalRows(b)
      assert.equal(api.totalRows(a),total)
      assert.deepEqual(frames(a),frames(b))
      const y=next(total)
      trace.push(['seek',y])
      assert(api.seek(a,y)&&api.seek(b,y))
      assert.deepEqual(frames(a),frames(b));seeks++
    }
  }
}catch(err){record('FAIL',{trace,error:err.message});throw err}
record('PASS')
console.log({seed,calls,finished,seeks})
