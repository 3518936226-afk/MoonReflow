"""0.2.0 build inputs, from the local release commit. No Git or network needed."""
from pathlib import Path
import hashlib, subprocess, tempfile, zipfile
from run import ROOT, build
VERSION = '4957720db05f377223ab38125f6b1e17587e9ff1'
ARCHIVE = 'c82b1ddc0b1f4d049de378230352fe8d831152cb5685f61350b850467a1fc8be'
RELEASE = 'b81fba1575b3d117baf054f1a3e922a5d79a67ffe448f7691d2d1a0fb597ffbb'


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
