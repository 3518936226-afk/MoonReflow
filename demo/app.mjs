import { Transcript, boundaries, columns, applyPatch, palette, StreamError } from '../js/index.mjs';

const notes=[
  '观测日志   02:14   轨道 07',
  '$ mosaic --frames 36 --band visible --align',
  '已载入 36 张原片，正在对齐星点。',
  '  01  清除热像素，保留原始时间戳。',
  '  02  以环形山为参照，修正镜头偏移。',
  '  03  合并曝光序列并检查暗部细节。',
  '观测员  请在图上标出着陆点附近的亮斑并记录时间。',
  '助手  我会保留一帧未校正的图像，方便随后对照。',
  '在第 24 帧，月海边缘出现一道微光。',
  '🌘 重点帧 24    静海东侧',
  '坐标  0.674° N   23.473° E',
  '亮斑持续了 1.8 秒，随后移出视野。',
  '图像质量良好，未发现明显拖影。',
  '记录已写入本地目录 ./observations/',
  '$ compare frame-24.tif frame-25.tif',
  '帧间位移  0.32 px',
  '观测员  导出原始读数与对齐后的副本。',
  '助手  已分开保存两组文件。',
  '完成  36 / 36',
  '等待下一批观测数据…'
];
const sourceText=notes.join('\n');
// The reader uses the same underlying transcript as the comparison.
// SGR changes presentation only. Searching and pinning still use the same offsets.
const coloredNotes=notes.map((text,i)=>{
  const accent=(s,code)=>'\x1b['+code+'m'+s+'\x1b[0m';
  if(text.startsWith('$ '))return accent(text,'34');
  if(text.startsWith('助手'))return accent('助手','1;35')+text.slice(2);
  if(text.startsWith('观测员'))return accent('观测员','1;36')+text.slice(3);
  if(i===9)return accent(text,'1;38;5;130');
  return text.replace(/微光|亮斑|0\.32 px|36 \/ 36|完成/g,x=>accent(x,x==='完成'?'1;32':'1;31'));
}).join('\n');
// Foreground IDs are translated by a local theme. Light palette entries
// are darkened on white. Only known palette numbers can affect CSS.
const theme=['#233254','#aa3141','#0b6954','#975208','#314ec1','#7a3ba6','#096576','#475668',
  '#525870','#b72247','#00704f','#8c5314','#3349b8','#8e3478','#00656d','#434a63'];
function foreground(fg){
  if(fg<16)return theme[fg];
  if(!theme[fg]){
    const n=fg-16,steps=[0,95,135,175,215,255];
    const rgb=fg>=232?Array(3).fill(8+10*(fg-232)):
      [steps[Math.floor(n/36)],steps[Math.floor(n/6)%6],steps[n%6]];
    const light=()=>rgb.reduce((v,c,i)=>v+[.2126,.7152,.0722][i]*(c/255)**2.2,0);
    while(light()>.125)for(let i=0;i<3;i++)rgb[i]=Math.floor(rgb[i]*.9);
    theme[fg]='rgb('+rgb.join(',')+')';
  }
  return theme[fg];
}
function tint(cell,id){
  if(!id)return;
  const p=palette(id);
  if(!p)return;
  cell.dataset.style=String(id);
  if(p.fg>=0)cell.style.color=foreground(p.fg);
  if(p.bold)cell.style.fontWeight='700';
}
const byId=id=>document.getElementById(id);
const fmt=n=>n.toLocaleString('en-US');
const setText=(id,s)=>{byId(id).textContent=s};
// Resume after the paint task. Resuming inside rAF can start the next batch
// before a pending pointer event is dispatched. Background tabs can suspend rAF.
const frameTick=()=>new Promise(resolve=>{
  if(document.hidden){setTimeout(resolve,0);return}
  let settled=false;
  const resume=()=>{if(!settled){settled=true;clearTimeout(fallback);resolve()}};
  const fallback=setTimeout(resume,100);
  requestAnimationFrame(()=>setTimeout(resume,0));
});
const small=matchMedia('(max-width:740px)');
const reduced=matchMedia('(prefers-reduced-motion:reduce)');
function slider(id,out) {
  const el=byId(id), w=Number(el.value);
  el.style.setProperty('--fill',100*(w-Number(el.min))/(Number(el.max)-Number(el.min))+'%');
  if(out)setText(out,w+' 列');
  return w;
}
function iconButton(id,playing,off,on) {
  const b=byId(id);
  b.querySelector('use').setAttribute('href',playing?'#pause':'#play');
  b.querySelector('span').textContent=playing?on:off;
  b.setAttribute('aria-pressed',String(playing));
}
function problem(s='') {
  setText('notice',s);
  byId('notice').hidden=!s;
}
function fit(el,w,reader=false){
  const space=reader?byId('viewer').clientWidth:el.clientWidth;
  const gutter=parseFloat(getComputedStyle(el).getPropertyValue('--gutter'));
  const step=Math.min(reader?9.25:10.0,Math.max(reader?7.1:3.8,(space-gutter-(small.matches?16:26))/w));
  el.style.setProperty('--font',Math.min(reader?16.5:18,step*1.85).toFixed(2)+'px');
  el.style.setProperty('--step',step.toFixed(3)+'px');
  if(reader)el.style.setProperty('--span',Math.ceil(step*w+gutter+25)+'px');
}
// Each rendered cluster owns a physical cell range. Pointer input uses
// the engine's reverse map, even for tabs and replacement glyphs.
function makeRow(row,box,y,choose){
  const node=document.createElement('div');
  node.className='r';
  if(!row){
    node.dataset.no='';node.setAttribute('aria-hidden','true');
    return node;
  }
  node.dataset.no=row.start?'↳':fmt(row.line+1);
  node.dataset.line=String(row.line);
  node.dataset.start=String(row.start);
  node.title='源行 '+(row.line+1)+'　UTF-16 ['+row.start+', '+row.end+')';
  if(row.text.startsWith('$ '))node.classList.add('command');
  if(box?.row===y)node.classList.add('target');
  if(row.text.length>4096){
    node.classList.add('abridged');
    node.textContent='… 超长显示行已折叠 …';
    node.dataset.y=String(y);
    return node;
  }
  let x=0,run=0;
  const breaks=boundaries(row.text);
  for(let i=1;i<breaks.length;i++){
    const a=breaks[i-1],b=breaks[i],g=row.text.slice(a,b);
    const span=document.createElement('span'),width=columns(g);
    span.textContent=g;
    if(row.spans){
      while(run<row.spans.length&&a>=row.spans[run].textEnd)run++;
      tint(span,row.spans[run]?.style);
    }
    span.className='cell'+(width===2?' wide':width===0?' zero':'');
    if(width>2)span.style.width='calc('+width+' * var(--step))';
    if(box?.row===y&&a<box.textEnd&&b>box.textStart)span.classList.add('picked');
    span.dataset.col=String(x);
    x+=width;
    node.append(span);
  }
  if(choose){
    node.classList.add('clickable');
    node.tabIndex=0;
    node.setAttribute('role','button');
    node.setAttribute('aria-label','固定源行 '+(row.line+1)+' '+row.text.slice(0,200));
    node.addEventListener('click',e=>{
      if(e.target===node&&node.parentElement.classList.contains('selecting'))return;
      choose(Number(node.dataset.y),Number(e.target.dataset.col??0));
    });
    node.addEventListener('keydown',e=>{
      if(e.key==='Enter'||e.key===' '){
        e.preventDefault();e.stopPropagation();choose(Number(node.dataset.y),0,true);
      }
    });
  }
  node.dataset.y=String(y);
  return node;
}
function replaceRows(el,rows,h,box,choose){
  el.replaceChildren(...Array.from({length:h},(_,y)=>makeRow(rows[y],box,y,choose)));
}
function makeDoc(text,w,h,ansi=false){
  const v=new Transcript({width:w,height:h,tabStop:4,keepLines:1000000,cacheLines:256,maxLineUnits:1048576,ansi});
  if(text)v.append(text);
  return v;
}
const comparison={left:makeDoc(sourceText,48,10),right:makeDoc(sourceText,48,10),
  selected:null,baseline:48,h:10,timer:null};
function arrive(v,line,off,at){
  if(!v.pin(line,off,at))throw new Error('Unreachable sample position');
  if(!v.measure(1024))throw new Error('Unexpected sample size');
  const first=v.frame().rows[0];
  return v.rank(first.line,first.start);
}
function choosePoint(line,offset,at,width) {
  const c=comparison;
  c.h=small.matches?7:10;
  c.selected={line,offset,at};
  c.baseline=width;
  c.right.resize(width,c.h);
  c.top=arrive(c.right,line,offset,at);
  c.origin=c.right.rank(line,offset)-c.top;
}
function connectRows(){
  const a=byId('oldRows').querySelector('.target');
  const b=byId('newRows').querySelector('.target');
  const svg=byId('curve');
  const zone=svg.getBoundingClientRect();
  svg.style.visibility=a&&b&&zone.width>0?'visible':'hidden';
  if(!a||!b||!zone.width)return;
  const center=e=>{const r=e.getBoundingClientRect();return r.top-zone.top+r.height/2};
  const from=center(a),to=center(b),w=zone.width;
  svg.setAttribute('viewBox','0 0 '+w+' '+zone.height);
  byId('linepath').setAttribute('d','M0 '+from+' C'+w*.52+' '+from+' '+w*.48+' '+to+' '+w+' '+to);
  for(const [id,x,y] of [['leftdot',0,from],['rightdot',w,to]]){
    byId(id).setAttribute('cx',x);byId(id).setAttribute('cy',y);
  }
}
function driftText(n,visible) {
  if(n===0)return '位置不变';
  return (n>0?'下移 ':'上移 ')+Math.abs(n)+' 行'+(!visible?' · 窗外':'');
}
function pick(y,x,keyboard=false) {
  stopComparison();
  const v=comparison.right;
  const a=v.hit(y,x);
  if(!a)return;
  choosePoint(a.line,a.offset,y,Number(byId('columns').value));
  showComparison();
  if(keyboard)byId('newRows').children[y].focus({preventScroll:true});
}
function showComparison(){
  if(byId('compare').hidden)return;
  const c=comparison,{line,offset}=c.selected;
  const w=slider('columns','width');
  for(const v of [c.left,c.right]){v.resize(w,c.h);v.measure(1024)}
  const pos=Math.min(c.top,c.left.totalRows-1);
  c.left.seek(pos);
  const old=c.left.locate(line,offset),now=c.right.locate(line,offset);
  const drift=c.left.rank(line,offset)-pos-c.origin;
  const newDrift=now?now.row-c.origin:0;
  const gap=drift-newDrift;
  setText('drift',driftText(drift,!!old));
  setText('stable',driftText(newDrift,!!now));
  setText('leftInfo','始终从折行后的第 '+(pos+1)+' 行开始显示');
  setText('rightInfo','原文第 '+(line+1)+' 行，UTF-16 偏移 '+offset+'，期望屏幕第 '+(c.origin+1)+' 行');
  const phrase=c.baseline+' 列 → '+w+' 列';
  const msg=gap===0?'两边的阅读位置一致。试试调整到另一个宽度。':
    '同一标记相差 '+Math.abs(gap)+' 行。'+(newDrift===0?'定位标记仍在第 '+(c.origin+1)+' 行。':'文档开头可补足的行数有限。');
  setText('observation',phrase+'　'+msg);
  fit(byId('oldRows'),w);fit(byId('newRows'),w);
  replaceRows(byId('oldRows'),c.left.frame().rows,c.h,old,null);
  replaceRows(byId('newRows'),c.right.frame().rows,c.h,now,pick);
  connectRows();
}
function stopComparison(){
  clearInterval(comparison.timer);comparison.timer=null;
  iconButton('playTest',false,'播放缩放','暂停缩放');
}
function resetComparison(){
  stopComparison();choosePoint(9,0,small.matches?2:4,48);
  byId('columns').value='36';showComparison();
}
byId('columns').addEventListener('input',()=>{ stopComparison();showComparison() });
byId('demoReset').onclick=resetComparison;
byId('playTest').onclick=()=>{
  if(comparison.timer){stopComparison();return}
  iconButton('playTest',true,'播放缩放','暂停缩放');
  const values=[48,42,40,38,36,34,30,38,46,52,36];
  let next=0;
  const advance=()=>{
    byId('columns').value=values[next++];showComparison();
    if(next===values.length)stopComparison();
  };
  comparison.timer=setInterval(advance,reduced.matches?1700:950);advance();
};

// Viewer state is local to the page. Streams, readers and indexes are
// discarded together on a document switch.
let state=null,activeJob=null,auto=null;
const rowsHigh=()=>small.matches?10:14;
const widthRead=()=>slider('readerWidth','readWidth');
function message(s){setText('feedback',s)}
function visibleAt(rows,box){
  return box&&rows[box.row]?box.row:-1;
}
function pinAt(y,col,keyboard=false){
  const v=state.doc;
  if(state.selection && state.selection.length<2){
    const a=v.hit(y,col);
    if(!a){message('请选择有文字的位置。');return}
    state.selection.push(a);
    paintSelection();
    message(state.selection.length===1?'已选起点，可翻页后点选终点。':'已选中两端之间的原文。点“复制选区”预览。');
    return;
  }
  refresh(()=>{
    const a=v.hit(y,col);
    if(a)v.pin(a.line,a.offset,a.at);
    else if(state.rows[y])v.pin(state.rows[y].line,state.rows[y].start,y);
  });
  if(keyboard)byId('readRows').children[y].focus({preventScroll:true});
  message('已记住原文位置。缩放或追加记录时，蓝色标记会跟随原文。');
}
// Endpoints live in the source. Recompute only their visible cell boxes
// when a patched row moves or the viewport is resized.
function paintSelection(){
  const el=byId('readRows'), selection=state.selection;
  el.querySelectorAll('.selected').forEach(cell=>cell.classList.remove('selected'));
  el.classList.toggle('selecting',!!selection && selection.length<2);
  byId('selectText').setAttribute('aria-pressed',String(!!selection));
  setText('selectText',selection?'取消选区':'选取原文');
  byId('previewText').hidden=selection?.length!==2;
  if(!selection?.length)return;
  const [a,b=a]=[...selection].sort((u,v)=>u.line-v.line||u.offset-v.offset);
  const start=state.doc.locate(a.line,a.offset),end=state.doc.locate(b.line,b.offset);
  state.rows.forEach((row,y)=>{
    if(row.line<a.line||row.line>b.line||
        (row.line===a.line&&row.end<=a.offset)||(row.line===b.line&&row.start>b.offset))return;
    const left=start?.row===y?start.column:0;
    const right=end?.row===y?end.column+end.columns:row.columns;
    for(const cell of el.children[y].children){
      const col=Number(cell.dataset.col);
      if(col>=left&&col<right)cell.classList.add('selected');
    }
  });
}
byId('selectText').onclick=()=>{
  state.selection=state.selection?null:[];
  paintSelection();
  message(state.selection?'请点选第一个字。可反向选择。':'已取消选区。');
};
byId('previewText').onclick=()=>{
  const raw=state.doc.selectedText(...state.selection);
  if(raw===null){message('选区已失效，请重新选择。');return}
  // Mirror layout.mbt's control set, retaining the source tabs and hard line breaks.
  const text=raw.replace(/[\x00-\x08\x0b-\x1f\x7f-\x9f\u061c\u200e\u200f\u2028-\u202e\u2066-\u2069]/g,'�');
  byId('copyValue').value=text;
  setText('copyStatus',text===raw?'':'已将控制字符替换为 �。');
  openHelp('copyPanel','复制选区');
  byId('copyValue').select();
};
byId('writeCopy').onclick=async()=>{
  const field=byId('copyValue');
  try{
    await navigator.clipboard.writeText(field.value);
    setText('copyStatus','已复制。');
  }catch{
    field.focus();field.select();
    setText('copyStatus','请用系统复制快捷键或长按复制选中的文字。');
  }
};
function refresh(action=()=>{},force=false) {
  if(!state||byId('reader').hidden)return;
  const t0=performance.now();
  action();
  const p=state.reader.read(),v=state.doc;
  const fresh=applyPatch(state.rows,p);
  const box=p.anchor?v.locate(p.anchor.line,p.anchor.offset):null;
  const ms=performance.now()-t0;
  const el=byId('readRows'),oldNodes=Array.from(el.children);
  const dirty=new Set(p.updates.map(pair=>pair[0]));
  const kids=[];
  fit(el,Number(byId('readerWidth').value),true);
  for(let y=0;y<state.h;y++){
    const from=y+p.shift,item=oldNodes[from];
    if(!force&&item&&!dirty.has(y)&&!item.classList.contains('target')&&y!==visibleAt(fresh,box)&&
      Boolean(fresh[y])===Boolean(state.rows[from])){
      item.dataset.y=String(y);kids.push(item);
    }else kids.push(makeRow(fresh[y],box,y,pinAt));
  }
  el.replaceChildren(...kids);
  const picked=el.querySelector('.picked');
  if(picked) {
    const rail=byId('viewer');
    const right=picked.getBoundingClientRect(),win=rail.getBoundingClientRect();
    if(right.left<win.left||right.right>win.right)rail.scrollLeft+=right.left-win.left-win.width*0.38;
  }
  state.rows=fresh;
  state.patch=p;
  if(state.selection?.some(a=>a.line<p.first)){
    state.selection=null;
    message('选区已离开保留范围，请重新选择。');
  }
  if(state.selection||byId('selectText').getAttribute('aria-pressed')==='true')paintSelection();
  const retained=p.last-p.first+1;
  setText('docSummary',state.kind+'　保留 '+fmt(retained)+' 行'+(p.first?'，已淘汰 '+fmt(p.first)+' 行':'')+(state.dirty?'　内存副本已更正':''));
  setText('readMode',p.anchor?'原文定位':'跟随最新');
  byId('follow').disabled=!p.anchor;
  byId('editLine').disabled=!p.anchor;
  const status=p.anchor?'源行 '+fmt(p.anchor.line+1)+'　偏移 '+fmt(p.anchor.offset):
    '源行 '+fmt(fresh[0].line+1)+' – '+fmt(fresh.at(-1).line+1);
  setText('anchorInfo',status);
  setText('builds',fmt(p.builds-state.lastBuilds));
  setText('units',fmt(p.units-state.lastUnits));
  setText('changed',p.updates.length+' / '+fresh.length);
  setText('time',ms<0.005?'< 0.01 ms':ms.toFixed(2)+' ms');
  state.lastUnits=p.units;state.lastBuilds=p.builds;
  const number=byId('goto');
  number.min=String(p.first+1);number.max=String(p.last+1);
  if(document.activeElement!==number)number.value=String((p.anchor?.line??fresh[0].line)+1);
  const total=v.totalRows;
  byId('seekPanel').hidden=total===null;byId('index').hidden=total!==null;
  if(total!==null){
    setText('indexStatus','共 '+fmt(total)+' 个屏幕行。拖动以精确跳转。');
    const a=fresh[0],rank=v.rank(a.line,a.start)+1;
    byId('seek').max=String(total);byId('seek').value=String(rank);slider('seek');
    setText('seekValue',fmt(rank));
  }else setText('indexStatus','按需计算全部屏幕行。改变列宽后需重新建立。');
  if(p.evicted)message('原文已离开保留范围，显示最早可用的行。');
  if(el.querySelector('.abridged'))message('某行包含过多不可见单元。为保护页面，已省略超长显示内容。原文仍保留。');
}
function switchMode(read) {
  stopComparison();stopAuto();problem();
  byId('reader').hidden=!read;byId('compare').hidden=read;
  byId('navRead').setAttribute('aria-pressed',String(read));
  byId('navCompare').setAttribute('aria-pressed',String(!read));
  if(!read){showComparison();return}
  if(!state){loadExample();return}
  reframe(true);
}
function install(doc,title,kind,colored=false){
  state={doc,reader:colored?doc.styledReader():doc.reader(),h:rowsHigh(),rows:[],patch:null,kind,lastUnits:0,lastBuilds:0,
    dirty:false,seq:0,lastMatch:null,selection:null};
  setText('docTitle',title);
  byId('query').value='';
  byId('viewer').scrollLeft=0;
  message('单击一个字固定位置，滚动或使用方向键翻阅。');
  switchMode(true);
}
function loadExample(fromComparison=false) {
  const w=fromComparison?Number(byId('columns').value):(small.matches?35:68);
  byId('readerWidth').value=String(w);
  const v=makeDoc(coloredNotes,w,rowsHigh(),true);
  v.finish();
  if(fromComparison){
    const a=comparison.selected;v.pin(a.line,a.offset,a.at);
  }
  install(v,'月面观测记录','彩色模拟数据',true);
}
function reframe(force=false) {
  if(!state)return;
  state.h=rowsHigh();
  refresh(()=>state.doc.resize(widthRead(),state.h),force);
}
function resetAllowed(){
  return !state?.dirty||confirm('打开另一段记录会丢弃内存中的更正。继续吗？');
}
byId('navCompare').onclick=()=>switchMode(false);
byId('navRead').onclick=()=>switchMode(true);
byId('tryReader').onclick=()=>{if(resetAllowed())loadExample(true)};
byId('sample').onclick=()=>{if(resetAllowed())loadExample()};
byId('readerWidth').oninput=()=>reframe(true);
function move(delta){
  refresh(()=>state.doc.scroll(delta));
  if(!state.patch.evicted)message(state.patch.anchor?'已按屏幕行滚动。按 End 回到最新内容。':'已回到最新内容。');
}
function resume(){
  refresh(()=>state.doc.follow());
  message('已恢复跟随。');
}
byId('up').onclick=()=>move(1-state.h);
byId('downPage').onclick=()=>move(state.h-1);
byId('follow').onclick=resume;
byId('viewer').addEventListener('wheel',e=>{
  if(!e.deltaY||e.ctrlKey||e.shiftKey||Math.abs(e.deltaX)>Math.abs(e.deltaY))return;
  e.preventDefault();
  const step=e.deltaMode===0?Math.max(1,Math.min(6,Math.round(Math.abs(e.deltaY)/44))):3;
  move(step*Math.sign(e.deltaY));
},{passive:false});
byId('viewer').addEventListener('keydown',e=>{
  if(e.ctrlKey||e.altKey||e.metaKey)return;
  const steps={ArrowDown:1,ArrowUp:-1,PageDown:state.h-1,PageUp:1-state.h};
  if(e.key in steps){e.preventDefault();move(steps[e.key])}
  else if(e.key==='End'){e.preventDefault();resume()}
  else if(e.key==='Home'){e.preventDefault();refresh(()=>state.doc.pin(state.patch.first))}
});
function jump(){
  const n=byId('goto').valueAsNumber;
  if(!Number.isInteger(n)||n<=state.patch.first||n>state.patch.last+1){
    message('请输入 '+fmt(state.patch.first+1)+' 到 '+fmt(state.patch.last+1)+' 之间的源行号。');return;
  }
  refresh(()=>state.doc.pin(n-1));
  message('已跳到原文第 '+fmt(n)+' 行。');
}
byId('jump').onclick=jump;
byId('goto').onkeydown=e=>{if(e.key==='Enter')jump()};
function add(){
  const s=notes[2+(state.seq++%16)];
  refresh(()=>state.doc.append('\n'+s));
  if(!state.patch.evicted)message('已追加 '+fmt(state.seq)+' 行模拟记录。'+(state.patch.anchor?'阅读位置已保留。':'正在跟随最新内容。'));
}
function stopAuto(){
  clearInterval(auto);auto=null;
  iconButton('live',false,'持续追加','暂停追加');
}
byId('appendOne').onclick=add;
byId('live').onclick=()=>{
  if(auto){stopAuto();return}
  iconButton('live',true,'持续追加','暂停追加');
  add();auto=setInterval(add,760);
};
function openHelp(which,title){
  stopComparison();stopAuto();
  for(const id of ['instructions','licenses','editPanel','copyPanel'])byId(id).hidden=id!==which;
  setText('modalTitle',title);
  byId('modal').showModal();byId('modal').scrollTop=0;
}
byId('guide').onclick=()=>openHelp('instructions','使用说明');
byId('method').onclick=()=>openHelp('instructions','计算方法');
byId('credits').onclick=()=>openHelp('licenses','开源许可');
byId('close').onclick=()=>byId('modal').close();
byId('modal').onclose=()=>{byId('copyValue').value=''};
byId('editLine').onclick=()=>{
  const a=state.patch.anchor;
  if(!a)return;
  const original=state.doc.source(a.line);
  if(original.length>65536){message('此行过长。内置编辑器最多更正 65,536 个 UTF-16 单元。');return}
  byId('inputLine').value=original;
  setText('editMessage','');
  openHelp('editPanel','更正原文第 '+fmt(a.line+1)+' 行');
  byId('inputLine').focus();
};
byId('saveLine').onclick=()=>{
  const {line}=state.patch.anchor,entry=byId('inputLine').value;
  if(/[\r\n]/.test(entry)){setText('editMessage','只能更正单行，请移除换行符。');return}
  const original=state.doc.source(line);
  if(original===entry){byId('modal').close();return}
  let success=false;
  refresh(()=>{
    success=state.doc.edit(line,0,original.length,entry);
    if(success)state.selection=null;
  });
  if(success){
    state.lastMatch=null;state.dirty=true;
    byId('modal').close();
    setText('docSummary',state.kind+'　保留 '+fmt(state.patch.last-state.patch.first+1)+' 行　内存副本已更正');
    message('已替换整个源行。锚点已调整到替换区间的起点。');
  }else setText('editMessage','更正未生效，请检查行内字符和长度。');
};

async function job(label,task) {
  if(activeJob)return;
  stopComparison();stopAuto();problem();
  const token={cancelled:false,check(){if(this.cancelled)throw new DOMException('cancelled','AbortError')}};
  activeJob=token;
  const busy=byId('busy');
  const report=(p,s)=>{
    byId('progress').value=Math.max(0,Math.min(p,1));
    setText('percent',s);
  };
  setText('busyLabel',label);report(0,'准备中');busy.showModal();
  let last=performance.now();
  try{
    const result=await task(async(p,msg)=>{
      token.check();
      if(performance.now()-last>=8){
        report(p,msg);await frameTick();token.check();last=performance.now();
      }
    });
    token.check();
    if(result)result();
  }catch(e){
    if(e.name==='AbortError')problem('操作已取消。');
    else if(e instanceof StreamError){
      const what={invalid:'遇到无效 UTF-8 字节',truncated:'文件以不完整的字符结束',limit:'该数据块超过单行上限'};
      problem('导入中止，'+what[e.code]+'。字节偏移 '+fmt(e.offset)+'。原文档未更改。');
    }else {problem('操作未完成，请确认文本可读且格式正确。');console.error(e)}
  }finally{
    activeJob=null;busy.close();
  }
}
byId('cancelJob').onclick=()=>{if(activeJob)activeJob.cancelled=true};
byId('busy').oncancel=e=>{e.preventDefault();byId('cancelJob').click()};
byId('openFile').onclick=()=>{if(resetAllowed())byId('file').click()};
byId('openAnsi').onclick=()=>{if(resetAllowed())byId('ansiFile').click()};
byId('file').onchange=e=>importFile(e,false);
byId('ansiFile').onchange=e=>importFile(e,true);
async function importFile(e,ansi){
  const f=e.target.files[0];e.target.value='';
  if(!f)return;
  if(f.size>67108864){problem('文件超过 64 MiB，请选择更小的 UTF-8 文件。');return}
  await job(ansi?'解析 UTF-8 彩色日志':'读取 UTF-8 文本',async update=>{
    const doc=makeDoc('',widthRead(),rowsHigh(),ansi);
    let at=0;
    while(at<f.size){
      const piece=new Uint8Array(await f.slice(at,at+65536).arrayBuffer());
      if(!piece.length)throw Error('Incomplete read');
      doc.push(piece);at+=piece.length;
      await update(at/f.size,Math.floor(at*100/f.size)+'%');
    }
    doc.finish();
    return ()=>install(doc,f.name,ansi?'本地 UTF-8 · ANSI 配色':'本地 UTF-8',ansi);
  });
}
byId('million').onclick=()=>{
  if(!resetAllowed())return;
  job('在本机生成一百万行',async update=>{
    const doc=makeDoc('',widthRead(),rowsHigh());
    const start=performance.now();
    for(let from=0;from<1000000;from+=2500){
      const text=Array.from({length:2500},(_,j)=>String(from+j+1).padStart(7,'0')+'   '+notes[2+(from+j)%16]).join('\n');
      doc.append(text+(from+2500<1000000?'\n':''));
      await update((from+2500)/1000000,fmt(from+2500)+' / 1,000,000');
    }
    const elapsed=performance.now()-start;
    return ()=>{
      install(doc,'百万行观测记录','模拟数据');
      message('本机生成并写入 1,000,000 行用时 '+elapsed.toFixed(0)+' ms，含界面让出时间。可以直接跳到源行 500,000。');
    };
  });
};
byId('index').onclick=()=>job('建立精确滚动目录',async update=>{
  const before=performance.now(),n=state.patch.last-state.patch.first+1;
  while(!state.doc.measureSlice(65536)){
    const i=state.doc.measuredLines;
    await update(i/n,'已确认 '+fmt(i)+' 个完整源行，正在测量下一行');
  }
  const elapsed=performance.now()-before;
  return ()=>{
    state.lastBuilds=state.doc.frame().builds;
    state.lastUnits=state.doc.frame().units;
    refresh();
    message('目录已就绪。本轮构建耗时 '+elapsed.toFixed(1)+' ms，含界面让出时间，已从本帧扫描统计中分开。');
  };
});
byId('seek').oninput=e=>refresh(()=>state.doc.seek(Number(e.target.value)-1));
function search(){
  const query=byId('query').value;
  if(!query){message('请先输入要查找的文字。');byId('query').focus();return}
  job('逐行查找原文',async update=>{
    const last=state.lastMatch,{first,last:end}=state.patch;
    let line=first,offset=0;
    const again=last&&last.query===query&&last.line>=first;
    if(again){line=last.line;offset=last.end}
    const batch=8192;
    let match=null,wrapped=false;
    for(let turn=0;turn<(again?2:1)&&!match;turn++){
      const limit=turn===1?last.line:end;
      if(turn===1){line=first;offset=0;wrapped=true}
      while(line<=limit){
        const maxLines=Math.min(limit-line+1,batch);
        match=state.doc.find(query,{line,offset,maxLines});
        if(match)break;
        offset=0;line+=maxLines;
        await update((line-first)/(limit-first+1),'已检索 '+fmt(line-first)+' 个源行');
      }
    }
    return ()=>{
      if(!match){message('保留的原文中没有找到这一片段。');return}
      state.lastMatch={...match,query};
      refresh(()=>state.doc.pin(match.line,match.start,Math.min(3,state.h-1)));
      message((wrapped?'已从头查找。':'')+'匹配在源行 '+fmt(match.line+1)+'，UTF-16 区间 ['+match.start+', '+match.end+')。已标记首个字形。');
    };
  });
}
byId('next').onclick=search;
byId('query').onkeydown=e=>{if(e.key==='Enter'&&!e.isComposing)search()};
let delayed;
window.addEventListener('resize',()=>{
  cancelAnimationFrame(delayed);
  delayed=requestAnimationFrame(()=>{
    const h=small.matches?7:10;
    if(h!==comparison.h){
      const a=comparison.selected;
      choosePoint(a.line,a.offset,Math.min(a.at,h-1),comparison.baseline);
    }
    if(!byId('compare').hidden)showComparison();
    else if(!activeJob)reframe(true);
  });
});
document.addEventListener('visibilitychange',()=>{
  if(document.hidden){stopComparison();stopAuto()}
});
resetComparison();
