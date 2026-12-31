"""0.2.0 build inputs, from the local release commit. No Git or network needed."""
from pathlib import Path
import hashlib, subprocess, tempfile, zipfile
from run import ROOT, build
VERSION = '4957720db05f377223ab38125f6b1e17587e9ff1'
ARCHIVE = 'c82b1ddc0b1f4d049de378230352fe8d831152cb5685f61350b850467a1fc8be'
# JS built from ARCHIVE with the RC3 toolchain in toolchain.lock.json.
REBUILT_JS = '71254c3ecec2b050c9204cb54edf37c06c2fcb624b06271072a3a9fc9b57dba4'


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def previous():
    path = ROOT/'bench/baseline/4957720.zip'
    if sha(path) != ARCHIVE:
        raise ValueError('Changed 0.2.0 baseline')
    work = ROOT/'work'
    work.mkdir(exist_ok=True)
    temp = Path(tempfile.mkdtemp(dir=work, prefix='v020-'))
    with zipfile.ZipFile(path) as z:
        for name in z.namelist():
            if not (temp/name).resolve().is_relative_to(temp):
                raise ValueError(name)
        z.extractall(temp)
    return temp


def bundle(folder, dest):
    build(folder)
    subprocess.run(['node', 'tools/bundle.mjs', dest, '--lib-only'], cwd=folder, check=True)
    return dest/'lib/index.mjs'
