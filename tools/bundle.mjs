// Narrow, checked adapter for the ESM footer emitted by the pinned SDK.
// No npm dependencies or network resources are needed in the result.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=fileURLToPath(new URL('../',import.meta.url));
const read=p=>readFileSync(resolve(root,p),'utf8').replaceAll('\r\n','\n');
const versions=[...read('moon.mod').matchAll(/^version\s*=\s*"(\d+\.\d+\.\d+)"/gm)];
if(versions.length!==1)throw Error('Expected one release version in moon.mod');
const version=versions[0][1];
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
const license='/*! MoonReflow '+version+'\n'+notices.replaceAll('*/','* /')+'\n*/\n';
const api=core+adapter;
write('lib/index.mjs',license+api);
write('lib/index.d.mts',read('js/index.d.mts'));
write('lib/ordered-example.mjs',read('js/ordered-example.mjs'));
write('moonreflow.mjs',read('bin/moonreflow.mjs').replace("'../js/index.mjs'","'./lib/index.mjs'"));
for(const f of ['LICENSE','LICENSE-UNICODE','NOTICE-MOONBIT','THIRD_PARTY_NOTICES.md'])write(f,read(f));
if(process.argv.includes('--lib-only'))process.exit(0);
let html=read('demo/index.html');
const code=api.replace(/^export /gm,'')+'\n'+read('demo/app.mjs').replace(/^import [^\n]+/m,'');
if(/(^|\n)import /.test(code))throw Error('A module would escape the bundle');
for(const [token,value] of Object.entries({
  '<!--version-->':version,
  '/*styles*/':read('demo/style.css'),
  '/*runtime*/':code.replace(/<\/script/gi,'<\\/script'),
  '<!--licenses-->':notices.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
})){
  if(html.split(token).length!==2)throw Error('Missing or duplicate template marker '+token);
  html=html.replace(token,()=>value);
}
write('MoonReflow.html',html);
// A small, deterministic build transcript for the CLI and offline reader.
write('sample.ansi',[
  '\x1b[1;36mMoonReflow\x1b[0m  ·  示例构建日志 / synthetic transcript',
  '\x1b[32m[通过]\x1b[0m  开始读取 UTF-8 分片',
  '\x1b[32m[通过]\x1b[0m  组合字符 e\u0301 与家庭 👩‍👩‍👧',
  '\x1b[33m[检查]\x1b[0m  固定在「\x1b[1;31m观测点 24\x1b[0m」后缩窄窗口，检查锚点。',
  '\x1b[1;31m[错误]\x1b[0m  src/upload.mbt:31  模拟远端超时，请重试',
  '        ↳ 已保留 3 个未发送的片段\t重试次数 1',
  '\x1b[38;5;42m[完成]\x1b[0m  重试成功，继续跟随最新记录。'
].join('\r\n'));
