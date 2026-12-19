"""Build a second offline viewer using only the packaged MoonBit public API."""
from pathlib import Path
import argparse,re,shutil,subprocess,tempfile,hashlib,json
from consumer import assemble,ROOT,package
from release_labels import stamp
def build(out,archive):
    src=ROOT/'examples/color'
    work=Path(tempfile.mkdtemp(dir=ROOT/'work',prefix='colors-'))
    app,data=assemble(archive,work/'consumer')
    for n in ('moon.mod','moon.pkg','main.mbt'):
        shutil.copyfile(src/n,app/n)
    subprocess.run(['moon','build','--release','--target','js','--frozen','-d'],cwd=app,check=True)
    files=[p for p in work.rglob('*.js') if 'export {' in p.read_text('utf8') and ' as preview' in p.read_text('utf8')]
    if len(files)!=1:raise ValueError([str(x) for x in work.rglob('*.js')])
    js=files[0].read_text('utf8')
    end=re.search(r'\nexport\s*\{\s*([$\w]+)\s+as\s+preview\s*,?\s*\}\s*;?\s*$',js)
    if not end:raise ValueError(js[-400:])
    license='\n'.join((ROOT/p).read_text('utf8') for p in ['LICENSE','LICENSE-UNICODE','NOTICE-MOONBIT'])
    code='/*! '+license.replace('*/','* /')+' */\nconst engine=(()=>{\n'+js[:end.start()]+'\nreturn {preview:'+end[1]+'};})();'
    html=stamp((src/'index.html.in').read_text('utf8'))
    assert html.count('/*CUSTOM_ENGINE*/')==1
    html=html.replace('/*CUSTOM_ENGINE*/',code.replace('</script','<\\/script'))
    out.parent.mkdir(exist_ok=True,parents=True)
    out.write_text(html,'utf8',newline='\n')
    return {'html':hashlib.sha256(out.read_bytes()).hexdigest(),'module':data['moduleSHA256']}
def check(out,report):
    from viewer import start,sync_playwright
    errors=[];requests=[]
    with sync_playwright() as pw:
        browser=start(pw)
        for width in [1366,390]:
            tab=browser.new_page(viewport={'width':width,'height':960},offline=True,locale='zh-CN')
            tab.set_default_timeout(5000)
            tab.on('pageerror',lambda e:errors.append(str(e)))
            tab.on('request',lambda r:requests.append(r.url) if not r.url.startswith('file:') else None)
            tab.goto(out.as_uri())
            assert not errors,errors
            assert tab.evaluate('document.documentElement.scrollWidth<=window.innerWidth')
            assert tab.locator('#view [data-fg="216"]').count()>=2
            report.parent.mkdir(parents=True,exist_ok=True)
            tab.screenshot(path=report.parent/('color-'+str(width)+'.png'),full_page=True)
            before=tab.locator('#view').inner_html()
            tab.locator('#split').uncheck()
            assert before==tab.locator('#view').inner_html()
            tab.locator('#input').fill(r'ok \e[31m你a📎123456\e[0m!')
            tab.locator('#width').press('Home')
            assert tab.locator('#view [data-fg="1"]').count()==2
            tab.locator('#view [data-fg="1"]').last.click()
            assert '前景色 1' in tab.locator('#inspect').inner_text()
            tab.locator('#input').fill(r'\e[2J<svg onload=1>📎')
            assert tab.locator('#view svg').count()==0
            assert ''.join(tab.locator('#view button').all_text_contents())=='?[2J<svg onload=1>📎'
            tab.close()
        browser.close()
    assert not errors and not requests,(errors,requests)
    return {'widths':[1366,390],'pageErrors':len(errors),'externalRequests':len(requests)}
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('html',type=Path)
    p.add_argument('--archive',type=Path)
    p.add_argument('--check',type=Path)
    a=p.parse_args()
    d=build(a.html,a.archive or package())
    if a.check:
        d.update(check(a.html.resolve(),a.check))
        a.check.write_text(json.dumps(d,indent=2)+'\n','utf8',newline='\n')
    print(d)
