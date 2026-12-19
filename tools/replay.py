"""Make a self-contained viewer only from a verified MoonetUI run."""
from pathlib import Path
import argparse, base64, hashlib, html, json
from release_labels import stamp
ROOT=Path(__file__).resolve().parents[1]
REF=ROOT/'integration/moonetui'
TEMPLATE=ROOT/'examples/replay'


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def encode(raw):
    return base64.b64encode(raw).decode('ascii')


def make(run, out):
    report=json.loads((run/'result.json').read_bytes())
    lock=json.loads((REF/'lock.json').read_bytes())
    lib=(run/'xterm.mjs').read_bytes()
    license_text=(REF/'LICENSE-XTERM').read_bytes()
    trace=(run/'js.ndjson').read_bytes()
    if sha(license_text.replace(b'\r\n', b'\n'))!='b569f629d00f2626a8100df2a1798210535621e42164dfd426a6fe5aac7b0ccd':
        raise ValueError('xterm license differs from upstream 6.0.0')
    if sha(lib)!=lock['xterm']['entrySHA256'] or report['status']!='PASS' or report['frames']!=13:
        raise ValueError('Check the source of the replay')
    for target in ('js','wasm','wasm-gc'):
        if (run/(target+'.ndjson')).read_bytes()!=trace or report['targets'][target]['trace']!=sha(trace):
            raise ValueError('Trace mismatch for '+target)
    def read(name):return (TEMPLATE/name).read_text('utf-8')
    code=read('replay.mjs').replace('__TRACE__',encode(trace)).replace('__SHA__',sha(trace))
    code=code.replace('__XTERM__','data:text/javascript;base64,'+encode(lib))
    page=stamp(read('index.html.in')).replace('/*styles*/',read('layout.css'))
    page=page.replace('<!--license-->',html.escape(license_text.decode('utf8'))).replace('/*runtime*/',code)
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(page,'utf8',newline='\n')
    print('TerminalReplay.html',out.stat().st_size,sha(out.read_bytes()))


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('run',type=Path)
    p.add_argument('out',type=Path)
    a=p.parse_args()
    make(a.run,a.out)
