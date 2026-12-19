"""Compile the real OpenSeek surface, doc and sanitization packages in isolation."""
import argparse,hashlib,io,json,os,subprocess,zipfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
ref=root/'integration/openseek'
pin=json.loads((ref/'lock.json').read_bytes())
def h(b):return hashlib.sha256(b).hexdigest()
def read_checked(data,expect):
    if h(data)!=expect:raise ValueError('pinned input hash mismatch: '+expect)
    return data
def write(p,data):
    p.parent.mkdir(parents=True,exist_ok=True)
    p.write_bytes(data if isinstance(data,bytes) else data.encode('utf8'))
def pack(dest):
    raw={}
    for path,digest in pin['files'].items():
        raw[path]=read_checked((root/'work/upstream'/path).read_bytes(),digest)
    for name,spec in pin['deps'].items():
        source=Path(os.environ['MOON_HOME'])/'registry/cache'/name/(spec['version']+'.zip')
        raw[name+'.zip']=read_checked(source.read_bytes(),spec['sha256'])
    with zipfile.ZipFile(dest,'w',compression=zipfile.ZIP_DEFLATED) as z:
        for name in sorted(raw):
            z.writestr(zipfile.ZipInfo(name,(2026,1,1,0,0,0)),raw[name],compress_type=zipfile.ZIP_DEFLATED)
def mod(path,name,version,deps):
    items=',\n'.join('  "'+d+'"' for d in deps)
    write(path/'moon.mod',f'name = "{name}"\nversion = "{version}"\n'+('import {\n'+items+'\n}\n' if deps else ''))
def assemble(out,bundle,source):
    if out.exists():raise SystemExit(f'Use a new integration output directory: {out}')
    out.mkdir(parents=True)
    alias='3518936226-afk/moonreflow'
    members=['./reflow','./openseek_tui']
    flow=out/'reflow'
    for path in [source,*[source/p for p in ('cells','stream','ansi') if (source/p).is_dir()]]:
        for file in path.iterdir():
            if file.name in ('moon.mod','moon.pkg') or (file.suffix=='.mbt' and not file.name.endswith(('_test.mbt','_wbtest.mbt'))):
                write(flow/file.relative_to(source),file.read_bytes())
    with zipfile.ZipFile(bundle) as z:
        for path,expected in pin['files'].items():
            write(out/path,read_checked(z.read(path),expected))
        for name,spec in pin['deps'].items():
            key=name.split('/')[1]
            dest=out/key
            members.append('./'+key)
            data=read_checked(z.read(name+'.zip'),spec['sha256'])
            with zipfile.ZipFile(io.BytesIO(data)) as module:
                for entry in module.namelist():
                    if not entry.endswith('.mbt') or entry.endswith(('_test.mbt','_wbtest.mbt')):continue
                    if key=='tty' and entry!='color/color.mbt':continue
                    if '/' in entry and entry!='color/color.mbt':continue
                    write(dest/entry,module.read(entry))
                if key=='tty':write(dest/'color/moon.pkg',b'')
                elif key in ('displaytext','unicode-segmentation'):write(dest/'moon.pkg',module.read('moon.pkg'))
                else:write(dest/'moon.pkg',b'')
            deps=[]
            if key=='displaytext':
                deps=[n+'@'+s['version'] for n,s in pin['deps'].items() if n.split('/')[1] in ('unicode-segmentation','unicodewidth')]
            mod(dest,name,spec['version'],deps)
    host=out/'openseek_tui'
    deps=[n+'@'+s['version'] for n,s in pin['deps'].items() if n.endswith(('displaytext','tty'))]
    version=next(l.split('"')[1] for l in (flow/'moon.mod').read_text().splitlines() if l.startswith('version'))
    mod(host,'moonbitlang/openseek_tui','0.9.3',deps+[alias+'@'+version])
    for f in ref.glob('*.in'):
        write(host/'tui/reflow'/f.stem,f.read_bytes())
    write(out/'moon.work','members = '+json.dumps(members)+'\n')
    print('OpenSeek',pin['commit'],'verified',len(pin['files']),'files and',len(pin['deps']),'archives')
    return host
if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--src',type=Path,default=root)
    ap.add_argument('--target',choices=['wasm','native'],default='wasm')
    ap.add_argument('--pack',action='store_true')
    ap.add_argument('--bundle',type=Path,default=ref/'sources.zip')
    args=ap.parse_args()
    if args.pack:pack(args.bundle)
    base=assemble(args.out.resolve(),args.bundle,args.src.resolve())
    result=subprocess.run(['moon','test','tui/doc','tui/internal/text','tui/internal/surface','tui/reflow','--target',args.target,'--frozen'],cwd=base)
    raise SystemExit(result.returncode)
