"""Compile the packaged README fragment and run both public JS examples."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
from consumer import assemble


def examples(path, language):
    text = path.read_text('utf-8')
    return re.findall(r'^```'+language+r'\n(.*?)^```$', text, re.M | re.S)


def run(args, cwd):
    p = subprocess.run(args, check=True, capture_output=True, cwd=cwd, encoding='utf8')
    return p.stdout.splitlines()


def check(archive, kit, out):
    app, report = assemble(archive, out)
    lib = out/'lib'
    main, = examples(lib/'README.md', 'moonbit')
    (app/'main.mbt').write_text(main, 'utf8', newline='\n')
    (app/'moon.pkg').write_text('import { "3518936226-afk/moonreflow" @flow, }\npkgtype(kind: "executable")\n', 'utf8', newline='\n')
    got = run(['moon','run','.','--target','wasm-gc','--frozen','-d'], app)
    if got != ['0','中-Z']:
        raise AssertionError(got)
    report.pop('readerSHA256')
    report['readmeSHA256'] = hashlib.sha256(main.encode()).hexdigest()
    report['results']['moonbit'] = got
    js = kit/'lib/index.mjs'
    plain, colored = examples(lib/'docs/API.md', 'js')
    checks = [
        "if (!rows.some(r=>r.text.includes('看'))) throw Error('missing search target')",
        """if (screen.length!==2 || screen[0].text!=='CI 错#' || screen[1].text!=='4:ok' ||
        palette(screen[1].spans[0].style).fg!==1 || palette(screen[1].spans[0].style).bold)
        throw Error('missing colors')"""]
    for i, code in enumerate([plain, colored]):
        f = out/f'snippet-{i}.mjs'
        f.write_text(code.replace("'./lib/index.mjs'", json.dumps(js.as_uri()))+'\n'+checks[i]+'\n', 'utf8', newline='\n')
        report['results'][f'js-{i}'] = run(['node',f],out)
    cli = ['node','moonreflow.mjs','--ansi']
    lines = run([*cli,'--width','60','--height','4','--find','观测点','sample.ansi'],kit)
    if len(lines)!=4 or '观测点 24' not in lines[0] or any('\x1b' in s for s in lines):
        raise AssertionError(lines)
    frame = json.loads('\n'.join(run([*cli,'--json','sample.ansi'],kit)))
    if not any('观测点 24' in r['text'] and any(s['style']==514 for s in r['spans']) for r in frame['rows']):
        raise AssertionError('no bold red pin')
    report['results']['cli'] = lines
    report['results']['json'] = len(frame['rows'])
    report['bundleSHA256'] = hashlib.sha256(js.read_bytes()).hexdigest()
    (out/'result.json').write_text(json.dumps(report, ensure_ascii=False, indent=2)+'\n','utf8',newline='\n')
    print('PASS README main, JS plain and styled readers, CLI sample and style IDs')


if __name__=='__main__':
    p = argparse.ArgumentParser(description=__doc__)
    for name in ['archive','kit','out']:
        p.add_argument('--'+name, type=Path, required=True)
    a = p.parse_args()
    check(a.archive.resolve(),a.kit.resolve(),a.out.resolve())
