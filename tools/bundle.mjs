// Narrow, checked adapter for the ESM footer emitted by the pinned SDK.
// No npm dependencies or network resources are needed in the result.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../',import.meta.url));
const read=p=>readFileSync(resolve(root,p),'utf8').replaceAll('\r\n','\n');
const dest=resolve(process.argv[2]??'out/local');
const write=(name,value)=>{
  const file=resolve(dest,name);
  mkdirSync(dirname(file),{recursive:true});
  writeFileSync(file,value);
  console.log(name,Buffer.byteLength(value));
};
const js=read('_build/js/release/build/bridge/bridge.js');
const footer=/\nexport\s*\{([^{}]*)\}\s*;?\s*$/.exec(js);
if(!footer)throw Error('Expected a single MoonBit ESM export list');
const exports=footer[1].split(',').map(part=>{
  const match=/^\s*([$_A-Za-z][\w$]*)\s+as\s+(\w+)\s*$/.exec(part);
  if(!match)throw Error('Unrecognized ESM export '+part);
  return match[2]+':'+match[1];
});
const core='const engine=(()=>{\n'+js.slice(0,footer.index)+'\nreturn {'+exports.join(',')+'};\n})();\n';
const source=read('js/index.mjs');
const adapter=source.replace(/import \* as engine from [^\n]+/,'');
if(source===adapter || /(^|\n)import /.test(adapter))throw Error('Unexpected JS adapter imports');
const notices=['LICENSE','LICENSE-UNICODE','NOTICE-MOONBIT'].map(f=>f+'\n\n'+read(f)).join('\n\n');
const license='/*! MoonReflow 0.3.0\n'+notices.replaceAll('*/','* /')+'\n*/\n';
const api=core+adapter;
write('lib/index.mjs',license+api);
write('lib/index.d.mts',read('js/index.d.mts'));
write('moonreflow.mjs',read('bin/moonreflow.mjs').replace("'../js/index.mjs'","'./lib/index.mjs'"));
for(const f of ['LICENSE','LICENSE-UNICODE','NOTICE-MOONBIT'])write(f,read(f));
if(process.argv.includes('--lib-only'))process.exit(0);
let html=read('demo/index.html');
const code=api.replace(/^export /gm,'')+'\n'+read('demo/app.mjs').replace(/^import [^\n]+/m,'');
if(/(^|\n)import /.test(code))throw Error('A module would escape the bundle');
for(const [token,value] of Object.entries({
  '/*styles*/':read('demo/style.css'),
  '/*runtime*/':code.replace(/<\/script/gi,'<\\/script'),
  '<!--licenses-->':notices.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
})){
  if(html.split(token).length!==2)throw Error('Missing or duplicate template marker '+token);
  html=html.replace(token,()=>value);
}
write('MoonReflow.html',html);
