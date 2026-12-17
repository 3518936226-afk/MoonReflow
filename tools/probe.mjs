// JSON-lines transport for an external oracle. No layout logic lives here.
import * as api from "../_build/js/release/build/bridge/bridge.js";
import {createInterface} from "node:readline";

function execute(trace) {
  const {width,height,keep,cache,tab}=trace;
  const v=api.create(width,height,keep,cache,tab,false);
  return trace.events.map(([op,...args])=>{
    let ret=null;
    if(op==="append")api.append(v,args[0]);
    else if(op==="edit")ret=!!api.edit(v,...args);
    else if(op==="hit")ret=JSON.parse(api.hit(v,...args));
    else if(op==="bounded")ret=!!api.tryAppend(v,...args);
    else if(op==="pin")ret=!!api.pin(v,...args);
    else if(op==="resize")api.resize(v,...args);
    else if(op==="scroll")api.scroll(v,args[0]);
    else if(op==="follow")api.follow(v);
    else if(op==="source")ret=JSON.parse(api.source(v,args[0]));
    else if(op==="measure")ret=[!!api.measure(v,args[0]),api.totalRows(v)];
    else if(op==="peek")ret=[api.rank(v,...args),api.totalRows(v)];
    else if(op==="try_seek")ret=!!api.seek(v,args[0]);
    else if(["rank","seek","total"].includes(op)) {
      let guard=0;
      while(!api.measure(v,61)){
        if(++guard>100000)throw Error("directory made no progress");
      }
      if(op==="rank")ret=api.rank(v,...args);
      if(op==="seek")ret=!!api.seek(v,args[0]);
      if(op==="total")ret=api.totalRows(v);
    }
    else throw Error("Unknown event: "+op);
    const {units,builds,...view}=JSON.parse(api.frame(v));
    return {...view,ret};
  });
}
const lines=createInterface({input:process.stdin,crlfDelay:Infinity});
for await (const line of lines) {
  try{process.stdout.write(JSON.stringify(execute(JSON.parse(line)))+"\n");}
  catch(e){process.stdout.write(JSON.stringify({error:String(e)})+"\n");}
}
