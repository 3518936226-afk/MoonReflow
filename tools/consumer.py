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
    mod=(ROOT/'moon.mod').read_text('utf-8')
    version=re.search(r'version\s*=\s*"([^"]+)"',mod)[1]
    return ROOT/'_build/publish'/('3518936226-afk-moonreflow-'+version+'.zip')

def assemble(zipfile_path,out):
    if out.exists():raise ValueError('Choose a fresh consumer folder: '+str(out))
    lib=out/'lib'
    lib.mkdir(parents=True)
    with zipfile.ZipFile(zipfile_path) as z:
        names=set(z.namelist())
        if not names:
            raise ValueError('moon package produced an empty archive. Check parent .gitignore rules. '
                             'Unpack in a standalone folder outside ignored directories, then retry.')
        required={'moon.pkg','moon.mod','rank.mbt','layout.mbt','cells/properties.mbt',
                  'cells/moon.pkg','stream/moon.pkg','ansi/moon.pkg','ansi/parser.mbt','styles.mbt','LICENSE','LICENSE-UNICODE','README.md'}
        if not required<=names:raise AssertionError(required-names)
        if len(names)!=len(z.namelist()):raise ValueError('duplicate zip member')
        for name in names:
            if not (lib/name).resolve().is_relative_to(lib):raise ValueError(name)
            if name.split('/')[0] in {'.git','work','out','_build','bench','tools','integration','bin','js','demo','evidence','fixtures','examples'}:
                raise ValueError('Unexpected development input in package: '+name)
        z.extractall(lib)
    app=out/'reader'
    app.mkdir()
    for file in ['moon.mod','moon.pkg','main.mbt','expected.txt']:
        shutil.copyfile(SAMPLE/file,app/file)
    members=['./lib','./reader']
    data={'status':'PASS','moduleFiles':len(names),'moduleBytes':zipfile_path.stat().st_size,
          'moduleSHA256':hashlib.sha256(zipfile_path.read_bytes()).hexdigest(),
          'readerSHA256':hashlib.sha256((app/'main.mbt').read_bytes()).hexdigest(),'results':{}}
    (out/'moon.work').write_text('members = '+json.dumps(members)+'\n','utf8',newline='\n')
    return app,data

def run(out,archive,targets):
    app,result=assemble(archive,out)
    expected=(app/'expected.txt').read_text('utf8').splitlines()
    for target in targets:
        got=invoke(['moon','run','.', '--target',target,'--release','--frozen','-d'],app).splitlines()
        if got!=expected:raise AssertionError((target,expected,got))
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
