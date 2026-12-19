"""Offline replay tests. Check the data path by modifying one byte of a test copy."""
import argparse, base64, hashlib, json, re
from pathlib import Path
from viewer import sync_playwright,start,expect


def corrupt(src,dst):
    html=src.read_text('utf8')
    match=re.search(r"const raw=bytes\('([A-Za-z0-9+/=]+)'\)",html)
    i,j=match.span(1)
    data=base64.b64decode(match[1])
    rows=data.decode('utf8').splitlines(keepends=True)
    before=json.loads(rows[0])
    assert 'abcdefghijkl' in before['stream']
    before['stream']=before['stream'].replace('abcdefghijkl','xbcdefghijkl',1)
    rows[0]=json.dumps(before,separators=(',',':'))+'\n'
    altered=base64.b64encode(''.join(rows).encode('utf8')).decode()
    dst.write_text(html[:i]+altered+html[j:],'utf8',newline='\n')


def test(page,out,engine):
    out.mkdir(parents=True,exist_ok=True)
    errors,external=[],[]
    bad=out/'changed.html'
    corrupt(page,bad)
    with sync_playwright() as pw:
        b=start(pw,engine)
        c=b.new_context(offline=True,viewport={'width':1366,'height':900},locale='zh-CN')
        t=c.new_page()
        t.set_default_timeout(5500)
        t.on('pageerror',lambda e:errors.append(str(e)[:180]))
        t.on('console',lambda m:errors.append(m.text[:180]) if m.type=='error' else None)
        t.on('request',lambda r:external.append(r.url[:70]) if r.url.startswith(('http:','https:','ws:','wss:')) else None)
        def el(name):return t.locator('#'+name)
        def lines():
            return t.locator('.matrix').evaluate_all("""m=>m.map(el=>Array.from(el.querySelectorAll('i')).map(g=>g.textContent).join(''))""")
        def geometry():
            dims=t.evaluate("""()=>[document.documentElement.scrollWidth,innerWidth,
              ...Array.from(document.querySelectorAll('article,.matrix,button')).filter(el=>el.clientWidth>0&&el.scrollWidth>el.clientWidth+1).map(el=>el.tagName+' '+el.className)]""")
            assert dims[0]<=dims[1]+1 and len(dims)==2,dims
        try:
            t.goto(page.as_uri())
            expect(el('status')).to_have_text('已核对 13 帧',timeout=10000)
            assert lines()==['abcd'+' '*8,'abcdefghijkl'],lines()
            t.screenshot(path=out/'comparison.png',full_page=True)
            geometry()
            el('before').click()
            assert lines()==['abcdefghijkl'+' '*24]*2,lines()
            t.keyboard.press('ArrowRight')
            assert lines()==['abcd'+' '*8,'abcdefghijkl']
            el('story').click()
            expect(el('stepno')).to_have_text('3 / 9')
            expect(el('fact')).to_contain_text('0 字节')
            el('record').locator('summary').click()
            expect(el('raw')).to_contain_text('空输出')
            el('record').locator('summary').click()
            for i in range(9):
                el('go'+str(i)).click()
                expect(el('stepno')).to_have_text(f'{i+1} / 9')
                geometry()
                if i!=8:
                    expect(t.locator('.matrix i.'+('red.bold' if i<4 else 'green'))).to_have_count(2)
                if i==4:t.screenshot(path=out/'recolor.png',full_page=True)
            assert lines()==['NEXT  TAIL  中文Z ']
            expect(el('next')).to_be_disabled()
            for width in [320,390,720,760,860,960,1280]:
                t.set_viewport_size({'width':width,'height':820})
                geometry()
                el('compare').click()
                geometry()
                if width==390:t.screenshot(path=out/'mobile.png',full_page=True)
                el('story').click()
            t.goto(bad.as_uri())
            expect(el('error')).to_contain_text('第 1 帧')
            expect(el('stage')).to_be_hidden()
            expect(el('story')).to_be_disabled()
            assert not errors and not external,(errors,external)
            report=dict(status='PASS',engine=engine,version=b.version,frames=13,invalidTraceRejected=True,
                        externalRequests=len(external),pageErrors=len(errors),widths=[320,390,720,760,860,960,1280,1366],
                        htmlSHA256=hashlib.sha256(page.read_bytes()).hexdigest())
            (out/'report.json').write_text(json.dumps(report,indent=2)+'\n','utf8',newline='\n')
            print('PASS replay',report)
        except Exception:
            print('FAIL',el('status').text_content(),el('error').text_content(),errors[:3],external[:2])
            t.screenshot(path=out/'failure.png',full_page=True)
            raise
        finally:
            b.close()


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('page',type=Path)
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--engine',choices=['chromium','firefox','webkit'],default='chromium')
    a=p.parse_args()
    test(a.page.resolve(),a.out.resolve(),a.engine)
