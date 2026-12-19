// Independent of cached heights. Rewrap every retained source line from scratch,
// then compare every physical row and every forward and inverse boundary.
import {strict as assert} from 'node:assert'
import {writeFileSync,readFileSync} from 'node:fs'
import {createHash} from 'node:crypto'
import {pathToFileURL} from 'node:url'
import {resolve} from 'node:path'
const [kit,output]=process.argv.slice(2)
const {Transcript,wrap,styleId}=await import(pathToFileURL(resolve(kit)))
const trace=createHash('sha256')
const groups=[]
function history(capacity,cache){
  const s={capacity,cache,rounds:0,seeks:0,rankChecks:0,edits:0,rotations:0}
  const v=new Transcript({width:80,height:1,keepLines:capacity,cacheLines:cache,tabStop:4})
  const lines=[]
  function add(count){
    const start=lines.length
    for(let j=0;j<count;j++){
      const i=lines.length
      const text=(i%19===0?'\t':'')+'甲a\u1160'.repeat(7+i%5)+'你AB'.repeat(i%4)+i
      lines.push(text)
    }
    v.append((start?'\n':'')+lines.slice(start).join('\n'))
  }
  function finish(phase){
    let calls=0
    while(!(phase%2===0?v.measure([1,5,129][calls%3]):v.measureSlice([1,2,63,129][calls%4]))){
      assert.equal(v.totalRows,null)
      assert.equal(v.seek(0),false)
      assert(++calls<40000)
    }
  }
  function compare(width){
    const first=lines.length-capacity
    let expected=0
    const rows=[]
    for(let line=first;line<lines.length;line++){
      assert.equal(v.source(line),lines[line])
      const baseline=wrap(lines[line],{width,tabStop:4})
      for(const row of baseline){
        assert.equal(v.rank(line,row.start),expected++,'rank '+line+'@'+row.start)
        s.rankChecks++
        rows.push({...row,line})
      }
      assert.equal(v.rank(line,lines[line].length),expected-1)
      s.rankChecks++
    }
    assert.equal(v.totalRows,expected)
    if(first>0)assert.equal(v.rank(first-1),null)
    for(let n=0;n<expected;n++){
      assert(v.seek(n))
      const frame=v.frame()
      assert.equal(frame.first,first)
      assert.deepEqual(frame.rows,[rows[n]],'inverse '+n)
      trace.update(JSON.stringify([width,first,n,frame.rows]))
      s.seeks++
    }
    assert(!v.seek(expected))
    v.follow()
  }
  // Establish epoch zero before wrapping physical slot zero.
  add(capacity)
  finish(0)
  add(10)
  finish(1)
  compare(80)
  for(const [round,width] of [13,32,7,22,41,2,17,31,8].entries()){
    const first=lines.length-capacity
    const wrapped=Math.ceil((first+5)/capacity)*capacity
    assert(wrapped>=first+5&&wrapped<lines.length-1)
    v.resize(width,1)
    assert.equal(v.measure(5),false)
    assert.equal(v.measuredLines,5)
    assert.equal(v.totalRows,null)
    const ids=[first+3,wrapped,wrapped-1]
    for(const id of ids){
      const body=lines[id],text=round%2===0?'a中\u1160'.repeat(6+round)+'📎':'x'.repeat(3+round)
      assert(v.edit(id,0,body.length,text))
      lines[id]=text
      s.edits++
    }
    add(1)
    finish(round)
    compare(width)
    // After the first case force a different wrap offset for the next case.
    if(round!==8){
      add(capacity-1+(round%2?2:3))
      finish(round+1)
      s.rotations++
    }
    s.rounds++
  }
  groups.push(s)
}
for(const capacity of [129,130,257])for(const cache of [1,17])history(capacity,cache)
// Same-text edit keeps the host color. A separate restyle changes it.
const t=new Transcript({width:5,height:1})
t.append('a')
const current=t.styledFrame().rows
assert(t.edit(0,0,1,'a',styleId(1)))
assert.deepEqual(t.styledFrame().rows,current)
assert(t.restyle(0,0,1,styleId(1)))
assert.notDeepEqual(t.styledFrame().rows,current)
// Reuse the projected prefix. VS16 widens the last glyph. A following
// supplementary scalar must consume both UTF-16 units, even at budget 1.
let continuations=0
for(const budget of [1,2])for(const width of [2,3,4,5,8,29]){
  for(const suffix of ['\ufe0f','📎','\ufe0f📎a','x📎\ufe0f','\ufe0f1\ufe0f📎\u0301']){
    const view=new Transcript({width:10,height:1})
    const prefix='中'.repeat(1200)+'1'
    view.append(prefix)
    view.frame()
    view.resize(7,1)
    const hot=view.frame()
    view.resize(width,1)
    assert(view.measureSlice(1))
    assert.equal(view.frame().units,hot.units)
    view.append(suffix)
    let iterations=1
    while(!view.measureSlice(budget)){
      assert(++iterations<=suffix.length)
      assert.equal(view.totalRows,null)
    }
    const actual=view.frame()
    assert.equal(actual.units-hot.units,suffix.length)
    const expected=wrap(prefix+suffix,{width})
    assert.equal(view.totalRows,expected.length)
    for(let n=Math.max(0,expected.length-7);n<expected.length;n++){
      assert.equal(view.rank(0,expected[n].start),n)
      assert(view.seek(n))
      assert.deepEqual(view.frame().rows,[{...expected[n],line:0}])
    }
    continuations++
  }
}
const report={continuations,status:'PASS',node:process.version,groups,semanticSHA256:trace.digest('hex'),
  librarySHA256:createHash('sha256').update(readFileSync(kit)).digest('hex')}
for(const key of ['rankChecks','edits','rotations','rounds','seeks'])
  report[key]=groups.reduce((n,item)=>n+item[key],0)
console.log(report.rankChecks,report.seeks,report.edits,report.rounds)
if(output)writeFileSync(output,JSON.stringify(report,null,2)+'\n')
