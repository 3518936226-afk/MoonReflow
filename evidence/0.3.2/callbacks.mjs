import assert from 'node:assert/strict';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const base=pathToFileURL(resolve(process.argv[2])+'/');
const {Transcript}=await import(new URL('index.mjs',base));
const {orderedReader}=await import(new URL('ordered-example.mjs',base));
function* schedules(rest,trace=[]){
  yield trace;
  for(const id of rest)yield* schedules(rest.filter(i=>i!==id),[...trace,id]);
}
let count=0, checks=0;
for(const styled of [false,true]) for(const allowShift of [false,true]){
 for(const schedule of schedules([0,1,2,3,4])){
  const v=new Transcript({width:6,height:3,keepLines:4});
  v.append('a\nb\nc');
  const frame=()=>(styled?v.styledFrame():v.frame()).rows;
  const q=orderedReader(styled?v.styledReader({allowShift}):v.reader({allowShift}));
  const send=[], frames=[];
  function snap(){send.push(q.send());frames.push(frame());}
  let screen=q.send()();
  if(styled)v.restyle(0,0,1,11);else v.edit(0,0,1,'甲');
  snap(); v.append('\nd');snap();v.append('🔹xé中文',7);snap();v.resize(3,4);snap();v.append('\n末');snap();
  let delivered=0, synced=false;
  for(const id of schedule){
   if(!synced&&id===delivered){screen=frames[id];delivered++;}
   else if(id>=delivered){screen=frame();synced=true;}
   assert.deepEqual(send[id](),screen);
   assert.deepEqual(send[id](),screen);
   checks+=2;
  }
  v.append('X');
  assert.deepEqual(q.reset(),frame());
  for(const apply of send)assert.deepEqual(apply(),frame());
  v.append('新');
  assert.deepEqual(q.send()(),frame());
  count++;checks+=7;
 }
}
console.log(JSON.stringify({count,checks,styles:2,allowShift:2,queued:5,pass:true}));
