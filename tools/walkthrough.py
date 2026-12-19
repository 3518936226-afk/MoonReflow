"""Edit an offline walkthrough from actual Chromium frames. No document model is mocked."""
import argparse,json,os,subprocess,sys,tempfile
from pathlib import Path
from viewer import ROOT,start,visit,expect,sync_playwright
import imageio_ffmpeg
from release_labels import stamp, version

OVERLAY=stamp("""() => {
  const bar=document.createElement('div');
  bar.id='studioCaption'
  bar.style.cssText='position:fixed;bottom:0;left:0;right:0;z-index:9999;height:84px;pointer-events:none;color:white;background:#101e40;display:flex;gap:28px;justify-content:center;align-items:center;font:600 23px "Microsoft YaHei",sans-serif'
  bar.innerHTML='<div style="display:flex;gap:32px;align-items:center;width:1236px"><b style="font:600 18px Consolas;color:#b8caff;letter-spacing:1px"></b><i style="height:23px;border-right:1px solid #788dbe"></i><span></span><small style="margin-left:auto;font:15px Consolas;color:#b8caff">MoonReflow  /  <!--version--></small></div>'
  document.body.appendChild(bar)
  const mark=document.createElement('div')
  mark.id='studioTarget'
  mark.style.cssText='position:fixed;z-index:9998;pointer-events:none;border:3px solid #ff943d;box-shadow:0 0 0 2px white,0 0 0 6px #ff963b24;border-radius:10px;display:none'
  document.body.appendChild(mark)
}""")
LABEL="""([index,label,area]) => {
  document.querySelector('#studioCaption b').textContent='0'+index+' / 0'+window.chapterCount
  document.querySelector('#studioCaption span').textContent=label
  const mark=document.querySelector('#studioTarget')
  mark.style.display='none'
  if(!area)return
  const b=document.querySelector(area).getBoundingClientRect()
  if(!b.width || b.bottom>886 || b.top<0)throw Error('highlight would be clipped '+area+' '+JSON.stringify(b))
  Object.assign(mark.style,{display:'block',left:b.left-5+'px',top:b.top-5+'px',width:b.width+10+'px',height:b.height+10+'px'})
}"""

def record(file,out):
    folder=Path(tempfile.mkdtemp(prefix='capture-',dir=ROOT/'work'))
    errors=[];requests=[];shots=[]
    with sync_playwright() as p:
        b=start(p)
        t=visit(b,file,errors,requests,1728,972)
        expect(t.locator('.brand span')).to_have_text(version())
        replay=file.with_name('TerminalReplay.html')
        chapter_count=6 if replay.is_file() else 5
        t.evaluate('(n)=>window.chapterCount=n',chapter_count)
        t.evaluate(OVERLAY)
        el=lambda key:t.locator('#'+key)
        def take(index,label,duration,area=None):
            t.evaluate(LABEL,[index,label,area])
            name='view-%03d.png'%len(shots)
            t.screenshot(path=folder/name,animations='disabled')
            shots.append({'file':name,'duration':duration,'chapter':index,'text':label})
        def key(n):
            now=int(el('columns').input_value())
            for _ in range(abs(n-now)):el('columns').press('ArrowRight' if n>now else 'ArrowLeft')
        print('Capturing in',folder,flush=True)
        key(48)
        expect(el('drift')).to_have_text('位置不变')
        take(1,'先看同一段记录。记住第 10 行的月亮，左右两边都在屏幕第 5 行。',3.8,'#newRows .picked')
        for n in range(47,35,-1):
            key(n)
            take(1,'把窗口从 48 列缩到 36 列，观察同一个字形。',0.16,'#columns')
        expect(el('drift')).to_have_text('下移 3 行')
        expect(el('stable')).to_have_text('位置不变')
        take(1,'左边按屏幕行号恢复，标记下移 3 行。右边按原文定位，标记仍在第 5 行。',4.4)
        take(2,'带着刚才的位置打开阅读器。',1.4,'#tryReader')
        el('tryReader').click()
        expect(el('readRows .picked')).to_have_text('🌘')
        before=el('readRows').text_content()
        take(2,'阅读历史时，后台还会有新消息。',1.7,'#appendOne')
        for _ in range(4):
            el('appendOne').click()
            assert el('readRows').text_content()==before
            expect(el('changed')).to_contain_text('0 /')
            take(2,'连续追加 4 条记录，检查右边的更新计数。',0.44,'#appendOne')
        take(2,'原文在增长，可见内容保持不变。本次需要传输的屏幕行数为 0。',3.4,'#changed')
        el('follow').click()
        expect(el('readMode')).to_have_text('跟随最新')
        take(2,'点击「跟随最新」，再回到正在写入的末尾。',2.7,'#follow')
        el('query').fill('微光')
        take(3,'搜索「微光」，从屏幕上的字回到原文位置。',1.6,'.search')
        el('query').press('Enter')
        expect(el('readRows .picked')).to_have_text('微')
        take(3,'找到源行和 UTF-16 偏移。列宽改变后，仍能回到这个字。',3,'#readRows .picked')
        for _ in range(3):
            el('readerWidth').press('PageUp')
            expect(el('readRows .picked')).to_have_text('微')
            take(3,'逐步扩大列宽，检查同一处标记。',0.52,'#readerWidth')
        take(3,'命中位置与当前屏幕坐标分开保存，换行后重新计算。',2.4,'#readRows .picked')
        sample=file.with_name('sample.ansi')
        if sample.is_file():
            el('ansiFile').set_input_files(sample)
            expect(el('docTitle')).to_have_text('sample.ansi')
            el('query').fill('观测点 24')
            el('next').click()
            expect(el('readRows .picked')).to_have_attribute('data-style','514')
            take(3,'导入彩色构建日志，搜索只匹配正文。颜色指令不占列。',3.2,'#readRows .picked')
            el('readerWidth').press('Home')
            expect(el('readRows .picked')).to_have_text('观')
            expect(el('readRows .picked')).to_have_attribute('data-style','514')
            take(3,'继续缩窄窗口，原文位置和颜色仍然对应。',2.8,'#readRows .picked')
            el('sample').click()
        take(4,'接下来在本机生成一百万行模拟日志。录屏已剪辑，不用于计时。',3,'#million')
        el('million').click()
        expect(el('docTitle')).to_have_text('百万行观测记录',timeout=90000)
        expect(el('docSummary')).to_contain_text('1,000,000')
        assert int(el('builds').text_content().replace(',',''))<=14
        take(4,'只显示最后一屏时，暂时不用给一百万行逐行排版。',3.2,'#builds')
        el('goto').fill('500000')
        take(4,'按源行号直接跳到第 500,000 行。',1.8,'#goto')
        el('jump').click()
        expect(el('readRows .r').first).to_have_attribute('data-line','499999')
        take(4,'此时全局滚动目录尚未建立。',2.5,'#index')
        el('index').click()
        expect(el('seekPanel')).to_be_visible(timeout=120000)
        take(5,'需要按折行后的屏幕行跳转时，再分批建立精确目录。',3,'#seekPanel')
        el('seek').press('End')
        expect(el('readRows .r').first).to_have_attribute('data-line','999999')
        take(5,'按 End 定位到最后一行。',1.9,'#seek')
        el('seek').press('Home')
        expect(el('readRows .r').first).to_have_attribute('data-line','0')
        take(5,'按 Home 返回第一行。',1.9,'#seek')
        el('navCompare').click()
        if replay.is_file():
            t.goto(replay.as_uri())
            expect(el('status')).to_have_text('已核对 13 帧',timeout=12000)
            t.evaluate('(n)=>window.chapterCount=n',chapter_count)
            expect(t.locator('footer > span').first).to_have_text('MoonReflow '+version())
            t.evaluate(OVERLAY)
            el('before').click()
            take(6,'同一行文字，交给 MoonetUI 的两个组件，各写入一次。',3.3,'#before')
            el('after').click()
            take(6,'终端缩到 4 列。左边只看到 abcd，右边还能看全 12 个字母。',4.3)
            el('story').click()
            expect(el('fact')).to_contain_text('0 字节')
            take(6,'固定在 g 后追加两行。独立终端解析器收到的重绘输出为 0 字节。',3.9,'#fact')
            el('go3').click()
            take(6,'扩大窗口，红色的 g 仍在第二行。',2.6)
            el('go4').click()
            take(6,'原文保持不变，只把 g 和 h 改成绿色。',2.7)
            el('go8').click()
            take(6,'历史达到保留上限，最旧记录被淘汰。中文依然按双格显示。',3.4)
            el('compare').click()
            take(6,'在 TerminalReplay.html 中逐步查看实测记录，核对终端收到的字节。',3.8,'#record')
        else:
            take(5,'打开 MoonReflow.html，点选一个字，亲自试试改变列宽。',3.8)
        t.context.close();b.close()
    assert not errors and not requests,(errors,requests)
    playlist=folder/'cuts.txt'
    playlist.write_text(''.join("file '"+s['file']+"'\nduration "+str(s['duration'])+"\n" for s in shots)+"file '"+shots[-1]['file']+"'\n",encoding='ascii',newline='\n')
    out.parent.mkdir(parents=True,exist_ok=True)
    cmd=imageio_ffmpeg.get_ffmpeg_exe()
    subprocess.run([cmd,'-nostdin','-v','error','-f','concat','-safe','1','-i',playlist,
        '-vf','fps=25','-frames:v',str(round(25*sum(s['duration'] for s in shots))),'-an','-c:v','libx264','-threads','3','-preset','fast',
        '-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','-n',out],check=True)
    probe=subprocess.run([cmd,'-v','error','-i',out,'-f','null','-'],capture_output=True,check=True)
    if probe.stderr:raise RuntimeError(probe.stderr)
    reader=imageio_ffmpeg.read_frames(str(out))
    meta=next(reader);reader.close()
    print(meta,len(shots),out.stat().st_size)
    assert tuple(meta['size'])==(1728,972) and abs(meta['duration']-sum(x['duration'] for x in shots))<0.3
    (folder/'shots.json').write_text(json.dumps(dict(meta=meta,shots=shots),ensure_ascii=False,indent=2),'utf8')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('html',type=Path)
    p.add_argument('out',type=Path)
    a=p.parse_args()
    record(a.html.resolve(),a.out.resolve())
