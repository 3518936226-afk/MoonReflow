"""Build an isolated MoonetUI widget from a packaged core and pinned archives.

The default run is offline. Use --fetch once to populate the cache only.
Pass --widget-only to skip logs.zip, demo, reader, and xterm.
"""
import argparse, base64, hashlib, io, json, re, shutil, stat, subprocess
import tarfile, tempfile, time, urllib.request, zipfile
from pathlib import Path
from consumer import ROOT, package, unpack

WORK = ROOT / 'work'
LOCK = json.loads((ROOT / 'integration/moonetui/lock.json').read_bytes())
SAMPLE = ROOT / 'examples/moonetui'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def blob(cache, name, url, digest, fetch):
    path = cache / name
    if not path.resolve().is_relative_to(cache):
        raise ValueError(name)
    if path.is_file():
        data = path.read_bytes()
    elif fetch:
        for attempt in range(3):
            try:
                with urllib.request.urlopen(url, timeout=60) as response:
                    if not response.geturl().startswith('https://'):
                        raise ValueError('insecure redirect')
                    data = response.read(40_000_000)
                break
            except OSError:
                if attempt == 2:
                    raise
                time.sleep(1 + attempt)
    else:
        raise FileNotFoundError(f'{name} missing. Run tools/moonetui.py --fetch first.')
    got = ('sha512-' + base64.b64encode(hashlib.sha512(data).digest()).decode()
           if digest.startswith('sha512-') else sha(data))
    if got != digest:
        raise ValueError('archive digest mismatch for ' + name)
    if fetch and not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('xb') as dest:
            dest.write(data)
    return data


def extract(data, dest):
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        seen = set()
        size = 0
        for item in z.infolist():
            name = item.filename
            parts = name.rstrip('/').split('/')
            size += item.file_size
            if (':' in name or '\\' in name or name.casefold() in seen
                    or any(p in ('', '.', '..') or p.endswith(('.', ' ')) for p in parts)
                    or stat.S_ISLNK(item.external_attr >> 16) or size > 100_000_000
                    or not (dest / name).resolve().is_relative_to(dest)):
                raise ValueError(name)
            seen.add(name.casefold())
        z.extractall(dest)


def pins(cache, dest=None, widget_only=False):
    members = []
    for module, pin in LOCK['modules'].items():
        if not re.fullmatch(r'[\w-]+/[\w.-]+', module):
            raise ValueError(module)
        name = module + '/' + pin['version'] + '.zip'
        data = blob(cache, name, 'https://download.mooncakes.io/user/' + name,
                    pin['sha256'], dest is None)
        member = './' + module.split('/')[1]
        if member in members or member in ('./lib', './adapter'):
            raise ValueError(member)
        members.append(member)
        if dest is not None:
            extract(data, dest / member)
    if widget_only:
        print('Verified', len(members), 'Mooncakes modules')
        return members
    x = LOCK['xterm']
    url = 'https://registry.npmjs.org/@xterm/headless/-/headless-' + x['version'] + '.tgz'
    if x['url'] != url:
        raise ValueError('unexpected xterm origin')
    data = blob(cache, 'xterm/headless.tgz', url, x['integrity'], dest is None)
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as z:
        entry = z.extractfile('package/lib-headless/xterm-headless.mjs').read()
    if sha(entry) != x['entrySHA256']:
        raise ValueError('xterm module mismatch')
    if dest is not None:
        (dest / 'xterm.mjs').write_bytes(entry)
    print('Verified', len(members), 'Mooncakes modules and @xterm/headless', x['version'])
    return members


def invoke(cwd, command):
    p = subprocess.run(command, cwd=cwd, capture_output=True, encoding='utf8', timeout=300)
    if p.returncode:
        raise RuntimeError(f'{command}\n{p.stdout[-1800:]}\n{p.stderr[-2400:]}')
    return p.stdout, p.stderr


def build(cache, out, archive, widget_only=False):
    out.mkdir(parents=True)
    unpack(archive, out / 'lib')
    members = pins(cache, out, widget_only=widget_only)
    adapter = out / 'adapter'
    if widget_only:
        adapter.mkdir()
        for name in ('log.mbt', 'moon.mod', 'moon.pkg'):
            shutil.copyfile(SAMPLE / name, adapter / name)
        sources = (SAMPLE / 'checks').rglob('*')
    else:
        # The registry package omits the upstream examples imported by the reader.
        logs = (ROOT / 'integration/moonetui/logs.zip').read_bytes()
        if sha(logs) != LOCK['logs']['sha256']:
            raise ValueError('MoonetUI logs snapshot mismatch')
        extract(logs, out / 'moonetui')
        sources = SAMPLE.rglob('*')
    for f in sources:
        if f.is_file() and (f.name in ('moon.mod', 'moon.pkg') or f.suffix == '.mbt'):
            rel = f.relative_to(SAMPLE)
            if any(p.startswith(('_', '.')) for p in rel.parts):
                continue
            (adapter / rel).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(f, adapter / rel)
    invoke(adapter if widget_only else SAMPLE, ['moon', 'fmt', '--check'])
    workspace = ['./lib', './adapter', *members]
    (out / 'moon.work').write_text('members = ' + json.dumps(workspace) + '\n', 'utf8')
    result = dict(moduleSHA256=sha(archive.read_bytes()), registry=LOCK['registry'],
                  officialPackages=len(members), moonetui=LOCK['modules']['moonbitstack/moonetui'],
                  targets={})
    if widget_only:
        result['mode'] = 'widget-only'
    else:
        result['xterm'] = LOCK['xterm']['version']
    reader = ['moon', 'build', 'readlogs', '--target', 'js', '--release', '--frozen']
    diagnostics = set()
    for target in ('js', 'wasm-gc', 'wasm'):
        common = ['--frozen', '--target', target]
        if widget_only:
            tests = ['moon', 'test', 'checks', *common]
            commands = [(adapter, tests)]
        else:
            tests = ['moon', 'test', 'checks', 'inspect', *common]
            upstream = ['moon', 'test', 'src/examples/logs', *common]
            demo = ['moon', 'run', 'demo', '--release', *common]
            commands = [(adapter, tests), (adapter, demo), (out/'moonetui', upstream)]
            if target == 'js':
                commands.append((adapter, reader))
        # Unused transitive tools (such as the parser generator) must not run.
        for cwd, cmd in commands:
            plan, _ = invoke(cwd, [*cmd, '--dry-run'])
            if re.search(r'\bmoonx\b|^.*\bpre-build\b', plan, re.M):
                raise ValueError('unexpected generator in selected build')
        if not widget_only:
            original, _ = invoke(out/'moonetui', [*upstream, '-d'])
            if 'Total tests: 1, passed: 1, failed: 0.' not in original:
                raise AssertionError(original)
        stdout, stderr = invoke(adapter, [*tests, '-d'])
        summary = re.search(r'Total tests: (\d+), passed: (\d+), failed: 0\b', stdout + stderr)
        minimum = 1 if widget_only else 11
        if not summary or int(summary[1]) < minimum or summary[1] != summary[2]:
            raise AssertionError(stdout + stderr)
        if widget_only:
            diagnostics.update(s for s in stderr.splitlines() if s.startswith('Warning:'))
            result['targets'][target] = dict(tests=int(summary[1]))
            print('PASS', target, summary[1], 'widget checks')
        else:
            stream, messages = invoke(adapter, [*demo, '-d'])
            diagnostics.update(s for s in (stderr + messages).splitlines() if s.startswith('Warning:'))
            result['targets'][target] = dict(tests=int(summary[1]), upstreamLogs=1, trace=sha(stream.encode()))
            (out / f'{target}.ndjson').write_text(stream, 'utf8', newline='\n')
            print('PASS', target, 'upstream logs,', summary[1], 'widget tests and App/VT replay')
    if not widget_only:
        if len({r['trace'] for r in result['targets'].values()}) != 1:
            raise AssertionError('different widget output across backends')
        invoke(ROOT, ['node', 'tools/xterm.mjs', out/'xterm.mjs', out/'js.ndjson', out/'xterm.json'])
        result['frames'] = json.loads((out/'xterm.json').read_bytes())['frames']
        invoke(adapter, [*reader, '-d'])
        program, = (out / '_build/js/release/build').rglob('readlogs.js')
        entry = out / 'ReadLogs.cjs'
        shutil.copyfile(program, entry)
        hint, _ = invoke(out, ['node', entry.name])
        if 'node ReadLogs.cjs' not in hint:
            raise AssertionError('Missing non-interactive terminal instructions')
        result['reader'] = dict(snapshot=LOCK['logs'], sha256=sha(entry.read_bytes()), nonTTY=hint.strip())
    result.update(status='PASS', warnings=sorted(diagnostics))
    (out/'result.json').write_text(json.dumps(result, indent=2) + '\n', 'utf8', newline='\n')
    if widget_only:
        print('PASS widget-only checks on js, wasm-gc, wasm')
    else:
        print('PASS xterm.js', result['frames'], 'independent terminal frames')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--fetch', action='store_true', help='only prepare pinned archives')
    ap.add_argument('--widget-only', action='store_true',
                    help='only prepare and check ReflowLog without logs.zip, demo, reader, or xterm')
    ap.add_argument('--cache', type=Path, default=WORK / 'moonetui-cache')
    ap.add_argument('--out', type=Path, help='new directory under work/')
    ap.add_argument('--archive', type=Path, help='use this local MoonReflow package')
    args = ap.parse_args()
    WORK.mkdir(exist_ok=True)
    if args.fetch:
        pins(args.cache.resolve(), widget_only=args.widget_only)
    else:
        out = args.out.resolve() if args.out else Path(tempfile.mkdtemp(dir=WORK)) / 'widget'
        if not out.is_relative_to(WORK.resolve()):
            raise ValueError('use a new folder under work/')
        build(args.cache.resolve(), out, args.archive or package(), widget_only=args.widget_only)
