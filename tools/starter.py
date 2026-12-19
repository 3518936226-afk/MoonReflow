"""Assemble and test a portable two-module workspace from the local package."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile
import zipfile

from consumer import ROOT, SAMPLE, TARGETS, assemble, invoke, package


def build(archive, out, verify):
    if out.exists():
        raise FileExistsError('Choose an unused file: ' + str(out))
    work = ROOT / 'work'
    work.mkdir(exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix='starter-', dir=work))
    source = folder / 'source'
    app, info = assemble(archive, source)
    (app / 'checks').mkdir()
    for name in ('moon.pkg', 'reader_limits_test.mbt'):
        shutil.copyfile(SAMPLE / 'checks' / name, app / 'checks' / name)
    (app / 'quick').mkdir()
    for name in ('moon.pkg', 'main.mbt'):
        shutil.copyfile(SAMPLE / 'quick' / name, app / 'quick' / name)
    shutil.copyfile(SAMPLE / 'START_HERE.md', source / 'README.md')
    for name in ('LICENSE', 'NOTICE-MOONBIT', 'LICENSE-UNICODE'):
        shutil.copyfile(source / 'lib' / name, source / name)
    module = (source / 'lib/moon.mod').read_text('utf8')
    version = re.search(r'version\s*=\s*"([0-9]+\.[0-9]+\.[0-9]+)"', module)[1]
    title = f'MoonReflow-{version}-starter'
    filename = folder / (title + '.zip')
    with zipfile.ZipFile(filename, 'x') as z:
        for file in sorted(source.rglob('*')):
            if not file.is_file():
                continue
            name = title + '/' + file.relative_to(source).as_posix()
            member = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            member.create_system = 3
            member.external_attr = 0o100644 << 16
            z.writestr(member, file.read_bytes(), compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    if verify:
        clean = folder / '独立试用 clean'
        with zipfile.ZipFile(filename) as z:
            if z.testzip() is not None:
                raise ValueError('Corrupted starter archive')
            z.extractall(clean)
        reader = clean / title / 'reader'
        invoke(['moon', 'fmt', '--check'], reader)
        expected = (reader / 'expected.txt').read_text('utf8').splitlines()
        for target in TARGETS:
            cmd = ['--target', target, '--frozen', '-d']
            rows = invoke(['moon', 'run', '.', '--release', *cmd], reader).splitlines()
            quick = invoke(['moon', 'run', 'quick', *cmd], reader).splitlines()
            if len(quick) < 2 or not quick[1].startswith('检查'):
                raise ValueError((target, quick))
            checks = invoke(['moon', 'test', 'checks', *cmd], reader)
            if rows != expected or 'Total tests: 1, passed: 1, failed: 0.' not in checks:
                raise ValueError((target, rows, checks))
            info['results'][target] = rows
    out.parent.mkdir(exist_ok=True, parents=True)
    data = filename.read_bytes()
    with out.open('xb') as f:
        f.write(data)
    print(json.dumps(dict(archive=out.name, sha256=hashlib.sha256(data).hexdigest(),
                          package=info['moduleSHA256'], targets=list(info['results'])), indent=2))


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--archive', type=Path, help='local MoonReflow library ZIP')
    cli.add_argument('--out', type=Path, required=True, help='new ZIP file')
    cli.add_argument('--check', action='store_true', help='compile and test the extracted workspace')
    args = cli.parse_args()
    build(args.archive or package(), args.out, args.check)
