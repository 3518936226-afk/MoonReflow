import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";
import * as core from "../_build/js/release/build/bridge/bridge.js";

const raw=readFileSync(new URL("../fixtures/emoji-test.txt",import.meta.url));
const lock=JSON.parse(readFileSync(new URL("./unicode.lock.json",import.meta.url)));
const sha256=createHash("sha256").update(raw).digest("hex");
if(sha256!==lock.find(x=>x.file.endsWith("/emoji-test.txt")).sha256) throw Error("emoji fixture hash mismatch");
let checked=0, segmentFailures=0, widthFailures=0;
const examples=[];
for(const row of raw.toString("utf8").split("\n")){
  const [codes,status]=row.split("#")[0].split(";").map(s=>s.trim());
  if(status!=="fully-qualified") continue;
  const s=String.fromCodePoint(...codes.split(/\s+/).map(x=>parseInt(x,16)));
  const seg=JSON.parse(core.segments(s)),width=core.columns(s,false);
  const segmentMismatch=seg.length!==2||seg[0]!==0||seg[1]!==s.length;
  if(segmentMismatch)segmentFailures++;
  if(width!==2)widthFailures++;
  if((segmentMismatch||width!==2)&&examples.length<10)examples.push({codes,width,seg});
  checked++;
}
console.log(JSON.stringify({fixture:"Emoji 17 / fully-qualified",policy:"one cluster per sequence, two columns (local policy)",sha256,checked,segmentFailures,widthFailures,examples},null,2));
if(checked!==3944||segmentFailures||widthFailures)process.exitCode=1;
