"""Run the single-file viewer offline. No server, account or persistent profile."""
import argparse, json, os, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'work/py'))
from playwright.sync_api import sync_playwright, expect

def start(pw, engine="chromium"):
    cache=ROOT/'work/cache/viewer'
    cache.mkdir(parents=True,exist_ok=True)
    if engine=='firefox':
        return pw.firefox.launch(headless=True, env={**os.environ,'MOZ_CRASHREPORTER_DISABLE':'1'},
            firefox_user_prefs={'browser.cache.disk.enable':False,
                                'app.update.auto':False,'datareporting.healthreport.uploadEnabled':False})
    if engine=='webkit':
        return pw.webkit.launch(headless=True)
    if engine!='chromium':raise ValueError(engine)
    return pw.chromium.launch(headless=True,args=['--no-first-run','--no-default-browser-check','--disable-sync',
        '--disable-component-update','--disable-background-networking',
        '--disk-cache-dir='+str(cache/'disk'),'--crash-dumps-dir='+str(cache/'crash')])

def visit(browser,file,errors,requests,width=1440,height=940,mobile=False):
    ctx=browser.new_context(viewport={'width':width,'height':height},
      offline=True,locale='zh-CN',reduced_motion='reduce',has_touch=mobile,is_mobile=(mobile and browser.browser_type.name!='firefox'))
    tab=ctx.new_page()
    tab.set_default_timeout(7000)
    tab.on('pageerror',lambda e:errors.append(str(e)[:220]))
    tab.on('console',lambda m:errors.append(m.text[:220]) if m.type=='error' else None)
    tab.on('request',lambda req:requests.append(req.url) if not req.url.startswith('file:') else None)
    tab.goto(file.as_uri())
    if errors:raise AssertionError(errors[:4])
    expect(tab.locator('#newRows .r.target')).to_have_count(1)
    return tab

def size_check(tab):
    dims=tab.locator('body').evaluate('(el)=>[document.documentElement.scrollWidth,window.innerWidth]')
    assert dims[0]<=dims[1]+1,dims
    if tab.locator('#reader').is_visible():
        # A zero flex basis can collapse search without overflowing the page.
        query,button,box,follow,rail=tab.evaluate("""()=>['#query','#next','.search','#follow','.tools .slider'].map(s=>{
          const r=document.querySelector(s).getBoundingClientRect();
          return {x:r.x,right:r.right,width:r.width,y:r.y,bottom:r.bottom}
        })""")
        assert query['width']>=min(114,dims[1]/4), (dims,query)
        assert query['right']<=button['x']+1 and button['right']<=box['right'],(dims,query,box,button)
        assert box['right']<=follow['x']+1 or box['bottom']<=follow['y']+1,(dims,box,follow)
        if dims[1]<=800:
            assert rail['y']>=max(box['bottom'],follow['bottom']), (dims,box,rail)
    # Every letter of the sample is visible inside its own pane.
    if tab.locator('#compare').is_visible():
        control,action,box=tab.evaluate("""()=>['#columns','#playTest','.adjust'].map(s=>{
          const r=document.querySelector(s).getBoundingClientRect()
          return {x:r.x,right:r.right,width:r.width}
        })""")
        assert control['width']>=56 and action['right']<=box['right']+1,(dims,control,action,box)
        for pane in ('newRows','oldRows'):
            overflow=tab.locator('#'+pane).evaluate("""el=>Math.max(0,...Array.from(el.querySelectorAll('.cell')).map(
              g=>g.getBoundingClientRect().right-el.getBoundingClientRect().right))""")
            assert overflow<1,(dims,pane,overflow)

def slider(tab,selector,value):
    control=tab.locator('#'+selector)
    control.press('Home')
    count=value-int(control.get_attribute('min'))
    for _ in range(count):control.press('ArrowRight')
    assert int(control.input_value())==value

def run(file,out,stress,engine='chromium'):
    out.mkdir(parents=True,exist_ok=True)
    errors=[];requests=[]
    report={'offline':True,'status':'RUNNING','checks':[],'devices':[]}
    def ok(name):
        if errors or requests:raise AssertionError((errors[:3],requests[:3]))
        report['checks'].append(name);print('PASS',name,flush=True)
    with sync_playwright() as pw:
        browser=start(pw,engine)
        report[engine]=browser.version
        report['touchViewportOnly']=engine=='firefox'
        t=visit(browser,file,errors,requests)
        loc=lambda name:t.locator('#'+name)
        def click(name):loc(name).click()
        def shot(name):
            t.screenshot(path=out/(name+'.png'),full_page=True,animations='disabled')
        try:
            shot('compare')
            size_check(t)
            expect(loc('newRows .r.target')).to_have_attribute('data-line','9')
            expect(loc('oldRows .r.target')).to_have_attribute('data-line','9')
            expect(loc('newRows .picked')).to_have_text('🌘')
            expect(loc('stable')).to_have_text('位置不变')
            expect(loc('drift')).to_have_text('下移 3 行')
            ok('same cluster, measured drift')
            for w in [22,34,48,54]:
                slider(t,'columns',w)
                expect(loc('newRows .picked')).to_have_text('🌘')
                size_check(t)
            expect(loc('drift')).to_have_text('位置不变')
            loc('newRows .r[data-line="8"] .cell').nth(5).click()
            chosen=loc('newRows .picked').text_content()
            slider(t,'columns',31)
            assert loc('newRows .picked').text_content()==chosen
            ok('multiple widths and repinning')
            click('method');expect(loc('instructions')).to_be_visible()
            loc('close').press('Escape');expect(loc('modal')).not_to_be_visible()
            click('demoReset');click('tryReader')
            expect(loc('readMode')).to_have_text('原文定位')
            expect(loc('readRows .picked')).to_have_text('🌘')
            before=loc('readRows').text_content()
            click('appendOne')
            assert before==loc('readRows').text_content()
            expect(loc('changed')).to_contain_text('0 /')
            click('live');expect(loc('live')).to_have_attribute('aria-pressed','true')
            click('live');expect(loc('live')).to_have_attribute('aria-pressed','false')
            ok('anchored append and separate live switch')
            click('follow')
            expect(loc('readMode')).to_have_text('跟随最新')
            loc('viewer').press('ArrowUp')
            expect(loc('readMode')).to_have_text('原文定位')
            loc('viewer').press('End')
            expect(loc('readMode')).to_have_text('跟随最新')
            loc('query').fill('微光');loc('query').press('Enter')
            expect(loc('readRows .picked')).to_have_text('微')
            expect(loc('feedback')).to_contain_text('匹配在源行')
            click('index');expect(loc('seekPanel')).to_be_visible()
            loc('seek').press('Home');expect(loc('seekValue')).to_have_text('1')
            loc('readerWidth').press('ArrowRight')
            expect(loc('seekPanel')).not_to_be_visible()
            loc('goto').fill('10');click('jump')
            expect(loc('readRows .r').first).to_have_attribute('data-line','9')
            ok('keyboard, lookup, seek and invalidation')
            size_check(t)
            click('sample')
            loc('query').fill('微光');click('next')
            expect(loc('readRows .picked')).to_have_text('微')
            shot('reader')
            expect(loc('readRows .cell[data-style="514"]').first).to_be_visible()
            # The first SGR runs across the 64 KiB boundary. Pinning uses
            # stripped source offsets. A final incomplete control must flush.
            log=b'x'*65532+b'\n\x1b[3'+b'1m'+('对照 📎 0123456789 '+'红'*5).encode()+b'\x1b[0m<em>ok</em>\x1b['
            loc('ansiFile').set_input_files({'name':'build.ansi','mimeType':'text/plain','buffer':log})
            expect(loc('docTitle')).to_have_text('build.ansi')
            expect(loc('docSummary')).to_contain_text('ANSI')
            expect(loc('readRows em')).to_have_count(0)
            expect(loc('readRows')).to_contain_text('ok</em>?[')
            expect(loc('readRows .cell[data-style="2"]').first).to_have_text('对')
            loc('query').fill('📎');click('next')
            expect(loc('readRows .picked')).to_have_text('📎')
            expect(loc('anchorInfo')).to_contain_text('偏移 3')
            slider(t,'readerWidth',10)
            expect(loc('readRows .picked')).to_have_attribute('data-style','2')
            assert loc('readRows .cell[data-style="2"]').count()>12
            click('sample')
            ok('byte-split SGR file, styled pin across resize, literal tags and trailing incomplete control')
            payload='a\r\nb\r\n👩🏽‍💻\tX\x1b\x00\u200f\u202e\u2069\n<em>转义</em>'
            loc('file').set_input_files({'name':'中文 日志.txt','mimeType':'text/plain','buffer':payload.encode()})
            expect(loc('docTitle')).to_have_text('中文 日志.txt')
            expect(loc('readRows em')).to_have_count(0)
            expect(loc('readRows')).to_contain_text('X?????')
            assert loc('readRows .r[data-line]').all_text_contents()==['a','b','👩🏽‍💻  X?????','<em>转义</em>']
            loc('file').set_input_files({'name':'bad.txt','mimeType':'text/plain','buffer':b'\xe4\xb8'})
            expect(loc('notice')).to_contain_text('不完整')
            expect(loc('docTitle')).to_have_text('中文 日志.txt')
            ok('UTF-8 import, neutralized controls, literal markup, atomic rejection')
            click('selectText')
            loc('readRows .r[data-line="3"] .cell').first.click()
            loc('readRows .r[data-line="2"] .cell').first.click()
            expect(loc('readRows .selected').first).to_have_text('👩🏽‍💻')
            loc('readerWidth').press('ArrowRight')
            click('appendOne')
            expect(loc('readRows .selected').last).to_have_text('<')
            click('previewText')
            expect(loc('copyValue')).to_have_value('👩🏽‍💻\tX�����\n<')
            expect(loc('copyStatus')).to_contain_text('控制字符')
            # Capture the browser request without reading or replacing the user's clipboard.
            t.evaluate("""()=>Object.defineProperty(navigator,'clipboard',{configurable:true,
                value:{writeText:async text=>{window.copied=text}}})""")
            click('writeCopy')
            expect(loc('copyStatus')).to_have_text('已复制。')
            assert t.evaluate('()=>window.copied')=='👩🏽‍💻\tX�����\n<'
            # A denied write should leave the whole preview selected for manual copy.
            t.evaluate("""()=>Object.defineProperty(navigator,'clipboard',{configurable:true,
                value:{writeText:async()=>{throw Error('denied')}}})""")
            click('writeCopy')
            expect(loc('copyStatus')).to_contain_text('快捷键')
            assert loc('copyValue').evaluate('''el=>document.activeElement===el &&
                el.selectionStart===0 && el.selectionEnd===el.value.length''')
            t.evaluate('()=>delete navigator.clipboard')
            click('close')
            ok('reverse source selection survives resize and append, neutralizes direction controls and supports manual copy')
            loc('readRows .r[data-line="2"] .cell').first.click()
            expect(loc('readRows .picked')).to_have_text('👩🏽‍💻')
            click('editLine');loc('inputLine').fill('分\n行');click('saveLine')
            expect(loc('editMessage')).to_contain_text('只能更正单行')
            loc('inputLine').fill('测试更正 📌');click('saveLine')
            expect(loc('readRows')).to_contain_text('测试更正 📌')
            expect(loc('previewText')).to_be_hidden()
            expect(loc('readRows .selected')).to_have_count(0)
            ok('grapheme hit and atomic line edit')
            t.once('dialog',lambda dialog:dialog.accept())
            click('sample')
            if stress:
                for _ in range(3):
                    click('million');click('cancelJob')
                    expect(loc('busy')).not_to_be_visible(timeout=30000)
                    expect(loc('notice')).to_contain_text('取消')
                    expect(loc('docTitle')).to_have_text('月面观测记录')
                click('million')
                expect(loc('docTitle')).to_have_text('百万行观测记录',timeout=90000)
                expect(loc('docSummary')).to_contain_text('1,000,000')
                report['live_sample']=loc('feedback').text_content()
                assert int(loc('builds').text_content().replace(',',''))<=14
                loc('goto').fill('500000');click('jump')
                expect(loc('readRows .r').first).to_have_attribute('data-line','499999')
                click('index')
                expect(loc('seekPanel')).to_be_visible(timeout=120000)
                report['live_index']=loc('feedback').text_content()
                loc('seek').press('End')
                expect(loc('readRows .r').first).to_have_attribute('data-line','999999')
                loc('seek').press('Home')
                expect(loc('readRows .r').first).to_have_attribute('data-line','0')
                loc('goto').fill('500000');click('jump')
                size_check(t);shot('million')
                ok('million-line cancellation, first view, exact indexing and both endpoints')
        except Exception:
            shot('failure')
            print('Errors',errors[:4],'Requests',requests[:4]);raise
        finally:t.context.close()
        for width,height in [(1280,720),(1024,768),(768,1024),(390,844),(320,720)]:
            t=visit(browser,file,errors,requests,width,height,width<=740)
            try:
                if width in (1280,390):shot('compare-'+str(width))
                size_check(t)
                loc('columns').press('End');size_check(t)
                click('demoReset');click('navRead')
                size_check(t)
                if width==390:shot('reader-390')
                click('up')
                expect(loc('readMode')).to_have_text('原文定位')
                click('follow')
                click('navCompare')
                size_check(t)
                report['devices'].append([width,height])
            except Exception:
                shot('failure-'+str(width));raise
            finally:t.context.close()
        ok('five additional viewport sizes, keyboard and touch contexts')
        browser.close()
    report.update(status='PASS',page_errors=len(errors),external_requests=len(requests))
    return report

if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('html',type=Path)
    ap.add_argument('--out',type=Path,default=ROOT/'work/output/playwright')
    ap.add_argument('--stress',action='store_true')
    ap.add_argument('--engine',choices=['chromium','firefox','webkit'],default='chromium')
    a=ap.parse_args()
    result=run(a.html.resolve(),a.out,a.stress,a.engine)
    (a.out/'report.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8',newline='\n')
