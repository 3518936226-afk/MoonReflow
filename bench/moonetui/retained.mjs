// Estimate retained V8 heap, not peak usage, for the immutable history example.
// Each sample is a slope over independent views sharing one input. No timing is taken here.
import * as m from "./cost.mjs";
import {readFileSync} from "node:fs";

if (!globalThis.gc) throw Error("Run node --expose-gc retained.mjs");
const titles = readFileSync(new URL("history.txt", import.meta.url), "utf8").trimEnd().split(/\r?\n/);
const source = m.source(50);
for (const title of titles) m.add(source, title);
const widths = [80, 36, 20];
function create(mode) {
  if (mode === "pin") {
    const log = m.flow(source);
    for (const width of [80, 36, 20, 80]) m.showFlow(log, width);
    return log;
  }
  const logs = (mode === "preload" ? widths : [80]).map(width => {
    const w = m.plain();
    if (mode === "visible") m.visible(source,w,width);
    else m.rewrite(source,w,width);
    m.showPlain(w,width);
    return w;
  });
  return logs;
}
function used() {
  globalThis.gc();
  globalThis.gc();
  return process.memoryUsage().heapUsed;
}
const modes = ["one80", "preload", "pin", "visible"];
const raw = {one80:[],preload:[],pin:[],visible:[]};
const start = 16, end = 48;
for (let round = 0; round < 7; round++) {
  for (let i = 0; i < modes.length; i++) {
    const mode = modes[(round+i)%modes.length];
    const views = globalThis.held = [];
    while (views.length < start) views.push(create(mode));
    const before = used();
    while (views.length < end) views.push(create(mode));
    const after = used();
    raw[mode].push({before, after, bytesPerView:(after-before)/(end-start)});
    globalThis.held = null;
  }
}
const median = Object.fromEntries(modes.map(mode => [mode,raw[mode].map(x=>x.bytesPerView).sort((a,b)=>a-b)[3]]));
console.log(JSON.stringify({node:process.version,records:titles.length,sharedSource:true,start,end,median,raw},null,2));
