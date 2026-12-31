"""Install the verified compiler and core from toolchain.lock.json under this checkout. Python 3.12+."""
import argparse, hashlib, json, os, platform, shutil, subprocess, sys, sysconfig, tarfile, urllib.request, zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
LOCK=json.loads((ROOT/'toolchain.lock.json').read_bytes())
WORK=ROOT/'work'

def architecture():
    machine = platform.machine()
    if not machine and sys.platform == 'win32':
        # A stripped Windows environment can omit both processor variables.
        return sysconfig.get_platform().removeprefix('win-')
    return machine

def prepare(home):
    tmp=WORK/'tmp';cache=WORK/'cache'
    for p in (tmp,cache,WORK/'home'):p.mkdir(exist_ok=True,parents=True)
    env=os.environ.copy()
    for key in ['TEMP','TMP','TMPDIR']:env[key]=str(tmp)
    env.update(MOON_HOME=str(home),MOON_NO_TELEMETRY='1',PATH=str(home/'bin')+os.pathsep+env['PATH'],
      PIP_CACHE_DIR=str(cache/'pip'),NPM_CONFIG_CACHE=str(cache/'npm'),XDG_CACHE_HOME=str(cache),
      PYTHONDONTWRITEBYTECODE='1',PYTHONUTF8='1',PLAYWRIGHT_BROWSERS_PATH=str(cache/'browsers'))
    return env

def artifact(name,spec,fetch):
    folder=WORK/'downloads';folder.mkdir(parents=True,exist_ok=True)
    file=folder/name
    if not file.exists():
        if not fetch:raise SystemExit(f'No cached archive {file}. Run with --fetch to download verified inputs.')
        partial=folder/(name+'.part')
        with urllib.request.urlopen(spec['url'],timeout=180) as src,partial.open('wb') as out:
            shutil.copyfileobj(src,out)
        with partial.open('rb') as f:digest=hashlib.file_digest(f,'sha256').hexdigest()
        if digest!=spec['sha256']:raise ValueError(f'{name} download digest differs')
        partial.replace(file)
    with file.open('rb') as f:digest=hashlib.file_digest(f,'sha256').hexdigest()
    if digest!=spec['sha256']:raise ValueError(f'{name} cached digest differs')
    print('Verified',file.name,digest,flush=True)
    return file

def unpack(file,dest):
    dest.mkdir(parents=True,exist_ok=True)
    if file.suffix=='.zip':
        with zipfile.ZipFile(file) as z:
            for name in z.namelist():
                if not (dest/name).resolve().is_relative_to(dest):raise ValueError(name)
            z.extractall(dest)
    else:
        with tarfile.open(file) as t:t.extractall(dest,filter='data')

def main(folder,fetch,check_only):
    host={'Windows':'windows','Linux':'linux','Darwin':'darwin'}.get(platform.system())
    supported=('arm64','aarch64') if host=='darwin' else ('x86_64','amd64')
    if host is None or architecture().lower() not in supported:
        raise SystemExit('Install the matching MoonBit SDK manually on this platform.')
    suffix='.zip' if host=='windows' else '.tar.gz'
    home=folder.resolve()
    if not home.is_relative_to(WORK.resolve()) or home==WORK.resolve():
        raise ValueError('Keep the isolated SDK inside work/')
    inputs={k:artifact(host+'-'+k+suffix,spec,fetch) for k,spec in LOCK['moon'][host].items()}
    if check_only:return
    if home.exists():raise FileExistsError(f'Refusing to replace {home}. Use a fresh folder or run tools/verify.py.')
    unpack(inputs['sdk'],home)
    unpack(inputs['core'],home/'lib')
    if host in ('linux','darwin'):
        for p in [*(home/'bin').iterdir(),home/'bin/internal/tcc']:
            if p.is_file():p.chmod(p.stat().st_mode|0o111)
    env=prepare(home)
    moon=home/'bin'/('moon.exe' if host=='windows' else 'moon')
    result=subprocess.check_output([moon,'version','--all'],env=env,encoding='utf-8')
    if LOCK['moon']['compiler'] not in result:raise ValueError(result)
    print(result,flush=True)
    subprocess.run([moon,'bundle','--warn-list','-a','--all'],cwd=home/'lib/core',check=True,env=env)
    print('Ready',home)

if __name__=='__main__':
    if sys.version_info<(3,12):raise SystemExit('Python 3.12+ required for safe archive handling')
    ap=argparse.ArgumentParser()
    ap.add_argument('--fetch',action='store_true')
    ap.add_argument('--check-only',action='store_true')
    ap.add_argument('--dest',type=Path,default=WORK/'sdk')
    a=ap.parse_args()
    main(a.dest,a.fetch,a.check_only)
