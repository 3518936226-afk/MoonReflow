// JS release only. Node caches no files. One process, interleaved order, all frames checked.
// visible is a snapshot-only baseline: host owns records and known selected index, no scrollback.
import * as m from "./cost.mjs";
import {readFileSync} from "node:fs";
import {performance} from "node:perf_hooks";
const tasks = [
  {name:"compile", line:29, prefix:"Error: [4036]", live:true},
  {name:"history", line:50, prefix:"Preserve cell", live:false}
];
const warmups = 12, samples = 60;
const report = {node:process.version, clock:"performance.now", unit:"us", samples, warmups, tasks:{}};
for (const {name, line, prefix, live} of tasks) {
  const lines = readFileSync(new URL(name+".txt", import.meta.url),"utf8").replace(/\r?\n$/, "").split(/\r?\n/);
  const extra = [lines[line-1], "[pilot] append tail"];
  const modes = live ? ["rewrite","pin","visible"] : ["rewrite","pin","preload","visible"];
  const times = {}, expected = {}, line_counts = {};
  for (let i=-warmups; i<samples; i++) {
    for (let j=0; j<modes.length; j++) {
      const mode = modes[(i+warmups+j)%modes.length], pin = mode==="pin", preload = mode==="preload", vis = mode==="visible";
      const s = m.source(line);
      for (const text of lines) m.add(s,text);
      const record = times[mode] ??= {};
      let log, cached;
      function sample(step, action) {
        const start=performance.now();
        const frames=action();
        const diff=(performance.now()-start)*1000;
        if (mode==="rewrite") expected[step] ??= frames;
        if (vis && frames.length !== expected[step].length) throw Error([name,mode,step,"frame count"].join("/"));
        for (let k=0; k<frames.length; k++) {
          const frame=frames[k];
          if (!frame.startsWith(prefix) || frame.split("\n").length !== 6) throw Error([name,mode,step,"wrong frame"].join("/"));
          if (vis && frame !== expected[step][k]) throw Error([name,mode,step,"visible mismatch"].join("/"));
        }
        if (i>=0) (record[step] ??= []).push(diff);
      }
      function draw(w) { return pin ? m.showFlow(log,w) : m.showPlain(preload?cached[w]:log,w); }
      function reflow(w) {
        if (vis) m.visible(s,log,w);
        else if (!pin && !preload) m.rewrite(s,log,w);
        return draw(w);
      }
      sample("first",()=>{
        if (preload) {
          cached={};
          for (const w of [80,36,20]) { cached[w]=m.plain(); m.rewrite(s,cached[w],w); }
        } else log=pin ? m.flow(s) : m.plain();
        return [reflow(80)];
      });
      if (live) sample("append2",()=>{
        for(const line of extra) {
          if (pin) m.appendFlow(log,line);
          else if (vis) m.appendVisible(s,log,line);
          else { m.add(s,line); m.appendPlain(log,line); }
        }
        return [draw(80)];
      });
      sample("resize3",()=>[reflow(36),reflow(20),reflow(80)]);
      if (!live) sample("repeat3",()=>[reflow(36),reflow(20),reflow(80)]);
      if (i===samples-1 && preload) {
        const widths={};
        let total=0;
        for (const w of [80,36,20]) total += widths[w]=m.plainLines(cached[w]);
        line_counts.preload_strips_total=total;
        line_counts.preload_by_width=widths;
      }
    }
  }
  const probe=m.source(line), snap=m.plain(), visible_by_width={};
  for (const text of lines) m.add(probe,text);
  if (live) for (const text of extra) m.add(probe,text);
  for (const w of [80,36,20]) { m.visible(probe,snap,w); visible_by_width[w]=m.plainLines(snap); }
  line_counts.visible_by_width=visible_by_width;
  for (const stages of Object.values(times)) for (const [stage, us] of Object.entries(stages)) {
    const sorted=[...us].sort((a,b)=>a-b);
    const q=percentile=>+sorted[Math.ceil(samples*percentile)-1].toFixed(1);
    stages[stage]={p50:q(.50),p95:q(.95),raw_us:us.map(n=>+n.toFixed(3))};
  }
  report.tasks[name]={records:lines.length,line,times,line_counts};
}
console.log(JSON.stringify(report,null,2));
