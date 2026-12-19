#!/usr/bin/env node
import {parseArgs} from 'node:util';
import {createReadStream} from 'node:fs';
import {once} from 'node:events';
import {Transcript} from '../js/index.mjs';

const VERSION = '0.3.1';
const HELP = `MoonReflow ${VERSION} · UTF-8 transcript viewer
Usage: node moonreflow.mjs [options] [file | -]
Default: read stdin or a file and print the last visible rows.
  -w, --width N       cells per row (80)
  -h, --height N      visible rows (24)
      --keep N        retained hard lines, including the open one (1000000)
      --max-line N    UTF-16 units per hard line (1048576)
      --tab N         tab interval (8)
      --wide          use two cells for East Asian ambiguous characters
      --line N        pin a zero-based source line ID
      --offset N      UTF-16 position on --line (0)
      --at N          preferred screen row for --line or --find (0)
      --find TEXT     first literal match in retained lines
      --row N         seek a physical row from the oldest retained line
      --ansi          interpret supported SGR, emit style spans in JSON/patches
                      positions count decoded text, stdout never replays controls
      --json          complete final frame with source intervals
      --patches       stream ordered NDJSON updates until EOF, then an end record
      --help          this page
      --version       version
Use at most one of --line, --find or --row to leave tail mode.
Exit 0 on success, 1 for a missing position, 2 on rejected input or I/O failure.
`;
const str={type:'string'},flag={type:'boolean'};
function number(value,key,fallback) {
  if(value===undefined)return fallback;
  if(!/^\d+$/.test(value)||!Number.isSafeInteger(Number(value)))throw new Error('invalid --'+key);
  return Number(value);
}
async function output(string){
  if (!process.stdout.write(string)) await once(process.stdout,'drain');
}
function missing() {
  console.error('moonreflow: no matching position in retained history');
  process.exitCode=1;
}
async function main() {
  const {values:o,positionals}=parseArgs({allowPositionals:true,options:{
    width:{...str,short:'w'}, height:{...str,short:'h'}, keep:str, 'max-line':str, tab:str, wide:flag, ansi:flag,
    line:str, offset:str, at:str, find:str, row:str, json:flag, patches:flag, help:flag, version:flag
  }});
  if(o.help){await output(HELP);return}
  if(o.version){await output(VERSION+'\n');return}
  if(positionals.length>1)throw new Error('expected at most one input file');
  const positions=['line','find','row'].filter(k=>o[k]!==undefined);
  if(positions.length>1)throw new Error('choose one of --line, --find, --row');
  if(o.patches&&(o.json||positions.length))throw new Error('--patches uses live tail mode only');
  if(o.offset!==undefined&&o.line===undefined)throw new Error('--offset requires --line');
  if(o.at!==undefined&&o.line===undefined&&o.find===undefined)throw new Error('--at requires --line or --find');
  if(o.find==='')throw new Error('empty --find');
  const n=(key,fallback)=>number(o[key],key,fallback);
  const view=new Transcript({width:n('width',80),height:n('height',24),keepLines:n('keep',1000000),
    maxLineUnits:n('max-line',1048576),tabStop:n('tab',8),ambiguousWide:!!o.wide,ansi:!!o.ansi});
  const offset=n('offset',0),at=n('at',0),line=n('line'),target=n('row');
  for(const q of [at,offset,line])if(q>2147483647)throw new Error('source coordinate is out of range');
  const reader=o.patches?(o.ansi?view.styledReader():view.reader()):null;
  const file=positionals[0]??'-';
  if(file==='-'&&process.stdin.isTTY&&!positionals.length){await output(HELP);return}
  const input=file==='-'?process.stdin:createReadStream(file,{highWaterMark:65536});
  let seq=0;
  const send=async()=>output(JSON.stringify({type:'patch',sequence:seq++,...reader.read()})+'\n');
  for await(const chunk of input) {
    view.push(chunk);
    if(reader)await send();
  }
  view.finish();
  if(reader){
    // ANSI EOF may flush an incomplete escape into the visible source.
    if(!seq||o.ansi)await send();
    await output(JSON.stringify({type:'end',sequence:seq,bytes:view.bytePosition})+'\n');
    return;
  }
  if(o.find!==undefined){
    const m=view.find(o.find);
    if(m===null||!view.pin(m.line,m.start,at))return missing();
  }
  if(line!==undefined&&!view.pin(line,offset,at))return missing();
  if(target!==undefined){
    while(!view.measure(4096)){}
    if(!view.seek(target))return missing();
  }
  const frame=o.ansi&&o.json?view.styledFrame():view.frame();
  await output((o.json?JSON.stringify(frame):frame.rows.map(row=>row.text).join('\n'))+'\n');
}
function fail(e){
  if(e.code==='EPIPE')return;
  const message=String(e.message).replace(/[\u0000-\u001f\u007f-\u009f\u061c\u200e\u200f\u2028-\u202e\u2066-\u2069]/g,'?');
  process.stderr.write('moonreflow: '+message+'\n');
  process.exitCode=2;
}
process.stdout.on('error',e=>{if(e.code==='EPIPE')process.exit(0);else fail(e)});
main().catch(fail);
