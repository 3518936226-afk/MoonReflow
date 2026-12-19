// Metamorphic output checks across synthetic boundaries and arbitrary scalars.
import * as api from '../_build/js/release/build/bridge/bridge.js'
import {strict as assert} from 'node:assert'
import {writeFileSync} from 'node:fs'
const dest=process.argv[2], seed=731209
let state=seed, cases=0, rows=0, boxes=0, cells=0
function random(n) {
  state=(Math.imul(state,1664525)+1013904223)>>>0
  return state%n
}
const tricky=[...'\x1b\t\x9b\u202e\u0600\u0601\u200b\u200d\u0301\u093eﾞﾟ🏻🏿a1#⌚✈\ufe0e\ufe0f\u20e3\u1160\ud7b0你🇨🇳👨🥑', '\u{110bd}']
const sample=()=>tricky[random(tricky.length)]
function check(text,width,wide){
  const v=api.create(width,128,128,3,4,wide)
  for(const c of text)api.append(v,c)
  assert(api.measure(v,1))
  const result=JSON.parse(api.frame(v)).rows
  assert.deepEqual(result,JSON.parse(api.wrap(text,width,4,wide)))
  let end=0
  for(const [y,r] of result.entries()){
    assert.equal(r.start,end)
    end=r.end
    assert.equal(api.columns(r.text,wide),r.columns)
    const boundaries=new Set(JSON.parse(api.segments(r.text)))
    let x=0
    for(let i=r.start;i<r.end;){
      const b=JSON.parse(api.locate(v,0,i))
      assert(b && b.start===i && b.end>i && b.row===y && b.column===x)
      assert(boundaries.has(b.textStart)&&boundaries.has(b.textEnd))
      assert.equal(api.columns(r.text.slice(b.textStart,b.textEnd),wide),b.columns)
      for(let j=0;j<b.columns;j++){
        assert.equal(JSON.parse(api.hit(v,y,x++)).offset,i)
        cells++
      }
      i=b.end
      boxes++
    }
    assert.equal(x,r.columns)
    rows++
  }
  assert.equal(end,text.length)
  cases++
}
const report=(status,extra={})=>writeFileSync(dest,JSON.stringify({status,seed,cases,rows,boxes,cells,...extra},null,2)+'\n')
for(let i=0;i<12000;i++){
  const width=1+random(14), wide=i%2===0
  let text=sample()+['\t','\x1b','\u202e','\x9b'][i%4]+sample()
  for(let j=0;j<8;j++){
    let u=random(0x110000)
    if(u===10||u===13||(u>=0xd800&&u<=0xdfff))u=32
    text+=random(3)===0?String.fromCodePoint(u):sample()
  }
  try{check(text,width,wide)}catch(err){
    report('FAIL',{text,width,wide,codepoints:Array.from(text,c=>c.codePointAt(0)),error:err.message})
    throw err
  }
}
report('PASS')
console.log({seed,cases,rows,boxes,cells})
