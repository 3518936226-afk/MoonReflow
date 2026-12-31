"""Regenerate official vectors and public API files in an isolated module."""
import hashlib,shutil,subprocess,tempfile
from pathlib import Path
from grapheme_checks import generate
ROOT=Path(__file__).resolve().parents[1]

def normalized(file):
    return file.read_bytes().replace(b'\r\n',b'\n')

def module_files():
    for folder in [ROOT,ROOT/'bridge',ROOT/'cells',ROOT/'stream',ROOT/'ansi']:
        for f in sorted(folder.iterdir()):
            if f.is_file() and (f.suffix in ('.mbt','.mbti') or f.name in ('moon.pkg','moon.mod')):
                yield f.relative_to(ROOT)

def module_hash(manifest=None, *, rc2_info=False):
    h=hashlib.sha256()
    for rel in module_files():
        data = manifest if manifest is not None and rel.as_posix() == 'moon.mod' else normalized(ROOT/rel)
        # The 0.4.0 receipt hashes RC2's fixed first line. Preserve every other byte.
        if rc2_info and rel.name == 'pkg.generated.mbti':
            current = b"// Generated file, DON'T EDIT IT\n"
            if data.startswith(current):
                data = b"// Generated using `moon info`, DON'T EDIT IT\n" + data[len(current):]
        h.update(rel.as_posix().encode('utf-8')+b'\0'+data+b'\0')
    return h.hexdigest()

def check():
    work=ROOT/'work';work.mkdir(exist_ok=True)
    base=Path(tempfile.mkdtemp(prefix='contract-',dir=work))
    api=set()
    for rel in module_files():
        if rel.suffix=='.mbti':
            api.add(rel)
            continue
        (base/rel).parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(ROOT/rel,base/rel)
    fixture=Path('cells/official_test.mbt')
    generate(base/fixture)
    subprocess.run(['moon','fmt'],cwd=base,check=True)
    if normalized(base/fixture)!=normalized(ROOT/fixture):raise ValueError('Official test vectors differ')
    subprocess.run(['moon','info','--frozen'],cwd=base,check=True)
    generated={f.relative_to(base) for f in base.rglob('pkg.generated.mbti') if '_build' not in f.parts}
    if api!=generated:raise ValueError((api,generated))
    for f in sorted(api):
        if normalized(ROOT/f)!=normalized(base/f):raise ValueError('API snapshot differs: '+str(f))
    digest=module_hash()
    print('Verified public interfaces',sorted(p.as_posix() for p in api))
    print('Canonical module SHA256',digest)
    return digest
if __name__=='__main__':check()
