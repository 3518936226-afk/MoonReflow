// Drive only the public API. The Python side independently models all expected
// rows, palette IDs, byte offsets, edit boundaries and reading coordinates.
import {createInterface} from 'node:readline';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import {isDeepStrictEqual} from 'node:util';
const {Transcript,StreamError,applyPatch}=await import(process.argv[2]
  ?pathToFileURL(resolve(process.argv[2])):new URL('../js/index.mjs',import.meta.url));

function run({width,height,cache,keep,tab,limit,events}) {
  const v=new Transcript({width,height,cacheLines:cache,keepLines:keep,tabStop:tab,maxLineUnits:limit,ansi:true});
  const readers=[v.styledReader(),v.styledReader({allowShift:false})];
  let grids=[[],[]];
  return events.map(([op,...args])=>{
    let ret=null;
    try {
      switch(op){
        case 'push':v.push(Uint8Array.from(args[0]));break;
        case 'append':v.append(args[0]);break;
        case 'finish':v.finish();break;
        case 'scroll':v.scroll(args[0]);break;
        case 'pin':ret=v.pin(...args);break;
        case 'edit':ret=v.edit(...args);break;
        case 'restyle':ret=v.restyle(...args);break;
        case 'hit':ret=v.hit(...args);break;
        case 'follow':v.follow();break;
        case 'resize':v.resize(...args);break;
        case 'seek':{
          let left=1+(limit+1)*keep;
          while(!v.measureSlice(7))if(--left<0)throw Error('no progress');
          ret=v.seek(args[0]);
          break;
        }
        case 'slice':v.measureSlice(args[0]);break;
        case 'reset':readers[0].reset();grids[0]=[];break;
        default:throw Error('invalid event '+op);
      }
    } catch(e) {
      if(!(e instanceof StreamError))throw e;
      ret=[e.code,e.offset,e.need??0];
    }
    const {units,builds,...frame}=v.styledFrame();
    let replay=true;
    for(let i=0;i<readers.length;i++){
      const patch=readers[i].read();
      if(i===1&&patch.shift!==0)replay=false;
      grids[i]=applyPatch(grids[i],patch);
      if(!isDeepStrictEqual(grids[i],frame.rows))replay=false;
    }
    const src=Array.from({length:frame.last-frame.first+1},(_,i)=>v.source(frame.first+i));
    if(frame.first&&v.source(frame.first-1)!==null)replay=false;
    return {...frame,ret,replay,src,bytes:v.bytePosition};
  });
}
for await(const line of createInterface({input:process.stdin,crlfDelay:Infinity})){
  try {process.stdout.write(JSON.stringify(run(JSON.parse(line)))+'\n')}
  catch(e){process.stdout.write(JSON.stringify({error:e.message,stack:e.stack})+'\n')}
}
