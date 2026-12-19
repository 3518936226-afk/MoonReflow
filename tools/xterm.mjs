// Reconstruct the actual terminal stream with a second, independent grid.
import {strict as assert} from 'node:assert';
import {readFileSync,writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const [library,trace,result]=process.argv.slice(2);
const {Terminal}=await import(pathToFileURL(resolve(library)));
const frames=readFileSync(trace,'utf8').trim().split(/\r?\n/).map(line=>JSON.parse(line));
assert.deepEqual(frames.map(f=>f.widget+' '+f.event),[
  'RichLog open','RichLog narrow','ReflowLog (plain) open','ReflowLog (plain) narrow',
  'ReflowLog open','ReflowLog narrow','ReflowLog pinned append',
  'ReflowLog widen','ReflowLog recolor','ReflowLog edit','ReflowLog end','ReflowLog page up','ReflowLog evict'
]);
const observed=[];
let term,widget;
try {
  for(const {widget:name,event,stream,rows,width} of frames){
    if(name!==widget){
      term?.dispose();
      widget=name;
      term=new Terminal({allowProposedApi:true,cols:width,rows:rows.length,scrollback:0});
    }else if(term.cols!==width)term.resize(width,rows.length);
    // A split can occur inside a CSI, inside a wide scalar or at a reset.
    const data=Buffer.from(stream);
    for(let i=0;i<data.length;i+=7){
      await new Promise(done=>term.write(data.subarray(i,i+7),done));
    }
    const line=y=>term.buffer.active.getLine(term.buffer.active.viewportY+y);
    // xterm keeps offscreen cells on the alternate screen after a shrink.
    // Verify exactly the visible grid, including right-edge spaces.
    assert.equal(term.cols,width);
    assert.equal(term.rows,rows.length);
    assert.equal(term.buffer.active.type,'alternate');
    const grid=Array.from({length:term.rows},(_,y)=>line(y).translateToString(false,0,term.cols));
    assert.deepEqual(grid,rows,widget+' '+event);
    if(name==='ReflowLog (plain)'){
      if(event==='open')assert.deepEqual(grid,observed[0].grid);
      assert.equal(grid.map(s=>s.trimEnd()).join(''),'abcdefghijkl');
    }
    let accent=null;
    if(name==='ReflowLog'&&event!=='evict'){
      const y=grid.findIndex(row=>row.includes('gh')),x=grid[y].indexOf('gh');
      const c=line(y).getCell(x);
      accent={fg:c.getFgColor(),bold:!!c.isBold(),x,y};
      const green=['recolor','edit','end','page up'].includes(event);
      assert.equal(accent.fg,green?2:1,event);
      assert.equal(accent.bold,!green,event);
      if(event==='pinned append')assert.equal(data.length,0);
    }
    observed.push({widget,event,grid,accent,bytes:data.length});
  }
} finally { term?.dispose(); }
const report={status:'PASS',node:process.version,frames:observed.length,observed};
writeFileSync(result,JSON.stringify(report,null,2)+'\n');
console.log('Independent xterm.js frames:',observed.length);
