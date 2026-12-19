// Only terminal bytes are replayed. Expected rows are checked, never painted.
import {Terminal} from '__XTERM__'
const $=id=>document.getElementById(id)
const el=(tag,text,cls)=>{
  const node=document.createElement(tag)
  if(text!==null)node.textContent=text
  if(cls)node.className=cls
  return node
}
const bytes=base=>Uint8Array.from(atob(base),c=>c.charCodeAt(0))
const raw=bytes('__TRACE__'), records=new TextDecoder().decode(raw).trim().split(/\r?\n/).map(s=>JSON.parse(s))
const frames=[]
function assert(ok,message){if(!ok)throw Error(message)}
async function replay(){
  let term,name
  try{
    assert(records.length===13,'记录数不符')
    for(const f of records){
      if(f.widget!==name){
        term?.dispose()
        name=f.widget
        term=new Terminal({cols:f.width,rows:3,scrollback:0,allowProposedApi:true})
      }else if(term.cols!==f.width)term.resize(f.width,3)
      const input=new TextEncoder().encode(f.stream)
      for(let i=0;i<input.length;i+=7)await new Promise(done=>term.write(input.slice(i,i+7),done))
      const active=term.buffer.active
      const grid=[],cells=[]
      assert(active.type==='alternate'&&term.rows===3&&term.cols===f.width,'终端未进入目标网格')
      for(let y=0;y<3;y++){
        const line=active.getLine(active.viewportY+y)
        grid.push(line.translateToString(false,0,f.width))
        const row=[]
        for(let x=0;x<f.width;x++){
          const c=line.getCell(x)
          if(c.getWidth())row.push({text:c.getChars(),n:c.getWidth(),fg:c.getFgColor(),bold:!!c.isBold(),x})
        }
        cells.push(row)
      }
      const k=frames.length+1
      assert(JSON.stringify(grid)===JSON.stringify(f.rows),'第 '+k+' 帧与 MoonetUI 网格不符')
      if(name==='ReflowLog'&&f.event!=='evict'){
        const accents=cells.flat().filter(c=>c.text==='g'||c.text==='h')
        const green=['recolor','edit','end','page up'].includes(f.event)
        assert(accents.length===2&&accents.every(c=>c.fg===(green?2:1)&&c.bold!==green),'第 '+k+' 帧颜色不符')
      }
      if(f.event==='pinned append')assert(input.length===0,'固定历史时输出意外变化')
      frames.push({...f,cells,grid,bytes:input.length})
    }
  }finally{term?.dispose()}
}
const events=[
  ['写入','分开送入颜色指令','输入含有跨包的红色粗体指令。','abcdef 之后，g 和 h 切换为粗体红色。颜色指令没有挤占正文的列。','push   abcdef␛[1;3\npush   1mgh␛[mijkl'],
  ['缩窄','改为四列','同一条记录从一行折成三行。','g 与 h 一同移到第二行，字色不变。正文和颜色分别保存。','resize   12 → 4'],
  ['追加','停在历史位置，继续接收新行','固定 g 在第二行，随后写入 NEXT 和 TAIL。','可见文字没有变化。应用本次没有向终端发送重绘字节。','pin      line 0, offset 6\nappend   NEXT ↵ TAIL'],
  ['加宽','把窗口扩大至六列','原文偏移 6 仍指向 g。','g 从第二行第三格到第二行第一格。下一条记录 NEXT 进入视野。','resize   4 → 6'],
  ['换色','只改颜色，保留正文','把 g、h 从粗体红色换为绿色。','比较前后两步，文字和位置完全相同。控制序列仍需要更新颜色。','restyle  [6, 8)'],
  ['更正','更正一段原文','把同一硬行开头的 ab 换成 QR。','后面的样式仍落在 g 和 h 上。','edit     [0, 2) → QR'],
  ['末尾','按 End 回到最新内容','按键经过 MoonetUI 的输入事件处理。','TAIL 出现在最后一行，组件恢复跟随。','key      End'],
  ['上翻','按 PageUp 查看历史','通过真实输入事件回到上一屏。','首行恢复为 QRcdef，更正和绿色标记都还在。','key      PageUp'],
  ['淘汰','旧内容离开保留区','源行保留上限为三行，追加第四行「中文Z」。','旧锚点被淘汰，窗口显示仍保留的三行。中、文各占两格，Z 占一格。','append   中文Z\nkeep     3 lines']
]
let compare=true,step=1,pos=2
const mark=(id,on)=>$(id).setAttribute('aria-pressed',String(on))
function pane(f,label){
  const p=el('article'),h=el('div',null,'head'),m=el('div',null,'matrix'),base=el('div',null,'base')
  h.append(el('b',label),el('small',f.width+' 列 × 3 行'))
  m.setAttribute('aria-label',f.grid.map(s=>s.trimEnd()||'空行').join('，'))
  m.setAttribute('role','img')
  m.append(el('span',''))
  for(let x=0;x<12;x++)m.append(el('span',x<f.width?x+1:''))
  for(const [i,row] of f.cells.entries()){
    m.append(el('span',i+1,'y'))
    for(const c of row){
      const cls=[c.fg===1?'red':c.fg===2?'green':'',c.bold?'bold':'',c.x+c.n===f.width?'edge':''].join(' ')
      const node=el('i',c.text,cls)
      node.style.gridColumn='span '+c.n
      node.dataset.x=c.x
      m.append(node)
    }
    for(let x=f.width;x<12;x++)m.append(el('i','','off'))
  }
  const filled=f.cells.flat().reduce((n,c)=>n+(c.text.trim()?c.n:0),0)
  base.append(el('span','本步写入 '+f.bytes+' 字节'),el('b','正文占 '+filled+' 格'))
  p.append(h,m,base)
  $('panes').append(p)
  $('raw').append(el('p',label+' ／ '+f.event),el('pre',f.stream?JSON.stringify(f.stream):'空输出（0 字节）'))
}
function render(){
  $('panes').replaceChildren()
  $('raw').replaceChildren()
  $('panes').classList.toggle('single',!compare)
  $('width').hidden=!compare
  $('steps').hidden=$('track').hidden=compare
  mark('compare',compare);mark('story',!compare)
  if(compare){
    mark('before',step===0);mark('after',step===1)
    $('title').textContent='12 个字母，4 列能放下吗？'
    $('lead').textContent='写入同一行 abcdefghijkl，再调整窗口宽度。两边都只显示三行。'
    pane(frames[step],'RichLog')
    pane(frames[2+step],'ReflowLog')
    $('fact').textContent=step?'4 列下，ReflowLog 仍能读完这条记录。':'起点相同，12 个字母都在第一行。'
    $('explain').textContent=step?'这次 MoonetUI 0.6.1 实测中，RichLog 显示 abcd，ReflowLog 把剩下八个字母排进后两行。':'两个组件各收到一次写入。切到 4 列后，没有重新提交这条记录。'
  }else{
    const [,title,lead,explain,code]=events[pos]
    $('title').textContent=title
    $('lead').textContent=lead
    $('stepno').textContent=(pos+1)+' / '+events.length
    $('prev').disabled=pos===0
    $('next').disabled=pos===events.length-1
    events.forEach((_,i)=>mark('go'+i,pos===i))
    const f=frames[4+pos]
    pane(f,'ReflowLog')
    const side=el('aside')
    side.append(el('strong','本步输入'),el('pre',code))
    $('panes').append(side)
    $('fact').textContent=['颜色只影响字形样式。','12 个字母都留在屏幕内。','终端输出 0 字节。','锚点仍在第二行。','文字不动，颜色改变。','更正保留了后续样式。','恢复跟随。','回到已更正的记录。','超过保留上限，最旧一行退场。'][pos]
    $('explain').textContent=explain
  }
}
function move(d){
  if(compare)step=Math.max(0,Math.min(1,step+d))
  else pos=Math.max(0,Math.min(events.length-1,pos+d))
  render()
}
function show(){
  $('status').textContent='已核对 '+frames.length+' 帧'
  $('hash').textContent='三后端共同记录 SHA-256　__SHA__'
  $('stage').hidden=false
  $('compare').disabled=$('story').disabled=false
  $('compare').onclick=()=>{compare=true;render()}
  $('story').onclick=()=>{compare=false;render()}
  $('before').onclick=()=>{step=0;render()}
  $('after').onclick=()=>{step=1;render()}
  $('next').onclick=()=>move(1)
  $('prev').onclick=()=>move(-1)
  for(const [i,[text]] of events.entries()){
    const b=el('button',text);b.id='go'+i
    b.onclick=()=>{pos=i;render()}
    $('track').append(b)
  }
  document.addEventListener('keydown',e=>{
    if(e.altKey||e.ctrlKey||e.metaKey||e.shiftKey)return
    if(e.key==='ArrowRight'||e.key==='ArrowLeft'){e.preventDefault();move(e.key==='ArrowRight'?1:-1)}
  })
  render()
}
replay().then(show).catch(e=>{
  $('error').textContent='核对失败，已停止展示。'+e.message
  $('error').hidden=false
  $('status').textContent='回放未通过'
})
