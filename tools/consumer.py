"""Create an isolated consumer that can only see the local moon package ZIP."""
import argparse,hashlib,json,re,shutil,subprocess,tempfile,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
SAMPLE=ROOT/'examples/consumer'
TARGETS=['js','wasm-gc','wasm']
def invoke(args,cwd):
    p=subprocess.run(args,cwd=cwd,stdout=subprocess.PIPE,stderr=subprocess.PIPE,encoding='utf-8')
    if p.returncode:raise RuntimeError(str(args)+'\n'+p.stdout[:1000]+'\n'+p.stderr[:1300])
    return p.stdout

def package():
    invoke(['moon','package','--frozen'],ROOT)
    return package_path()

def package_path():
    mod=(ROOT/'moon.mod').read_text('utf-8')
    version=re.search(r'version\s*=\s*"([^"]+)"',mod)[1]
    return ROOT/'_build/publish'/('3518936226-afk-moonreflow-'+version+'.zip')

def unpack(zipfile_path,lib):
    lib.mkdir(parents=True)
    with zipfile.ZipFile(zipfile_path) as z:
        names=set(z.namelist())
        if not names:
            raise ValueError('moon package produced an empty archive. Check parent .gitignore rules. '
                             'Unpack in a standalone folder outside ignored directories, then retry.')
        required={'moon.pkg','moon.mod','rank.mbt','layout.mbt','cells/properties.mbt',
                  'cells/moon.pkg','stream/moon.pkg','ansi/moon.pkg','ansi/parser.mbt','styles.mbt','ansi/reader.mbt','paint_host.mbt',
                  'LICENSE','LICENSE-UNICODE','NOTICE-MOONBIT','README.md','docs/API.md','docs/LIMITATIONS.md'}
        if not required<=names:raise AssertionError(required-names)
        excluded={'FINAL_REVIEW.md','docs/CONTEST.md','docs/AI_WORKFLOW.md'}
        if excluded & names:raise AssertionError('Internal review documents in consumer package')
        if len(names)!=len(z.namelist()):raise ValueError('duplicate zip member')
        for name in names:
            if not (lib/name).resolve().is_relative_to(lib):raise ValueError(name)
            if name.split('/')[0] in {'.git','work','out','_build','bench','tools','integration','bin','js','demo','evidence','fixtures','examples'}:
                raise ValueError('Unexpected development input in package: '+name)
        z.extractall(lib)
    return len(names)

def assemble(zipfile_path,out):
    if out.exists():raise ValueError('Choose a fresh consumer folder: '+str(out))
    count=unpack(zipfile_path,out/'lib')
    app=out/'reader'
    app.mkdir()
    for file in ['moon.mod','moon.pkg','main.mbt','expected.txt']:
        shutil.copyfile(SAMPLE/file,app/file)
    data={'status':'PASS','moduleFiles':count,'moduleBytes':zipfile_path.stat().st_size,
          'moduleSHA256':hashlib.sha256(zipfile_path.read_bytes()).hexdigest(),
          'readerSHA256':hashlib.sha256((app/'main.mbt').read_bytes()).hexdigest(),'results':{}}
    (out/'moon.work').write_text('members = [\n  "./lib",\n  "./reader",\n]\n','utf8',newline='\n')
    return app,data

def style_access(app):
    """An external client must be able to read but never forge palette IDs."""
    probes={'control':'@ansi.style_of(512).unwrap()',
            'literal':'{ fg: 511, bold: false }',
            'spread':'{ ..@ansi.default_style(), fg: 511 }'}
    result={}
    with tempfile.TemporaryDirectory(dir=app,prefix='styleprobe') as path:
        probe=Path(path)
        (probe/'moon.pkg').write_text('import { "3518936226-afk/moonreflow/ansi" }\npkgtype(kind: "executable")\n','utf8')
        for name,expr in probes.items():
            src='fn main {\n  let s : @ansi.Style = '+expr+'\n  println(s.id() + s.fg)\n}\n'
            (probe/'main.mbt').write_text(src,'utf8',newline='\n')
            check=subprocess.run(['moon','check','.', '--target','js','--frozen','-d'],
                                 cwd=probe,encoding='utf8',capture_output=True)
            diagnostic=check.stdout+check.stderr
            if name=='control':
                if check.returncode:raise AssertionError(diagnostic)
                result[name]='accepted'
            else:
                if not check.returncode or '[4036]' not in diagnostic or 'ansi.Style' not in diagnostic:
                    raise AssertionError((name,diagnostic))
                result[name]='read-only (4036)'
    return result

def run(out,archive,targets):
    app,result=assemble(archive,out)
    result['paletteAPI']=style_access(app)
    (app/'checks').mkdir()
    for name in ('moon.pkg','reader_limits_test.mbt'):
        shutil.copyfile(SAMPLE/'checks'/name,app/'checks'/name)
    invoke(['moon','fmt','--check'],app)
    result['limitChecks']={}
    expected=(app/'expected.txt').read_text('utf8').splitlines()
    for target in targets:
        got=invoke(['moon','run','.', '--target',target,'--release','--frozen','-d'],app).splitlines()
        if got!=expected:raise AssertionError((target,expected,got))
        log=invoke(['moon','test','checks', '--target',target,'--frozen','-d'],app)
        if not re.search(r'Total tests: 1, passed: 1, failed: 0\b',log):raise AssertionError(log)
        result['limitChecks'][target]=1
        result['results'][target]=got
        print('PASS downstream',target,got)
    (out/'result.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n','utf-8',newline='\n')
    print('Isolated moon.work:',out)
    return result

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path)
    p.add_argument('--archive',type=Path)
    p.add_argument('--native',action='store_true',help='also run the stock native backend')
    a=p.parse_args()
    if not a.out:
        work=ROOT/'work';work.mkdir(exist_ok=True)
        a.out=Path(tempfile.mkdtemp(prefix='consumer-',dir=work))/'workspace'
    run(a.out.resolve(),a.archive or package(),TARGETS+(['native'] if a.native else []))
