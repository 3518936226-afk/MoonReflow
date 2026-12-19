"""Run an isolated RichLog control with the same pinned upstream modules."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import tempfile

from moonetui import ROOT, LOCK, WORK, pins, invoke


def run(cache, out):
    WORK.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='richlog-', dir=WORK) as tmp:
        project = Path(tmp)
        members = pins(cache, project)
        app = project/'control'
        app.mkdir()
        sources = {}
        for name in ('moon.pkg', 'moon.mod', 'main.mbt'):
            src = ROOT/'examples/richlog'/name
            shutil.copyfile(src, app/name)
            sources[name] = hashlib.sha256(src.read_bytes()).hexdigest()
        # Check just our example before attaching the pinned upstream modules.
        invoke(app, ['moon', 'fmt', '--check'])
        (project/'moon.work').write_text('members = '+json.dumps(['./control', *members])+'\n', 'utf8')
        targets = {}
        for target in ('js', 'wasm-gc', 'wasm'):
            stdout, _ = invoke(app, ['moon', 'run', '.', '--target', target, '--frozen', '-d'])
            targets[target] = [json.loads(s) for s in stdout.splitlines()]
        if any(records != targets['js'] for records in targets.values()):
            raise AssertionError('Reference differs across targets')
        report = dict(upstream=LOCK['modules']['moonbitstack/moonetui'], source=sources, targets=targets)
        with out.open('x', encoding='utf8', newline='\n') as file:
            file.write(json.dumps(report, indent=2)+'\n')
        for row in targets['js']:
            print(row)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--cache', type=Path, default=WORK/'moonetui-cache')
    ap.add_argument('--out', type=Path, required=True)
    args = ap.parse_args()
    run(args.cache.resolve(), args.out)
