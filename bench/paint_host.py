"""Host call and display quality comparison with the exact 0.3.0 package."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import statistics
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from consumer import unpack, package_path
from release_labels import version as release_version

BASE_SHA = 'c613f7a2b86bc55a92e8ea83464e495859c8a7d7f2c716a83425edb281a93098'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def prepare(root, archive, version, width, repeats):
    unpack(archive, root/'lib')
    app = root/'paint'
    app.mkdir()
    (root/'moon.work').write_text('members = ["./lib", "./paint"]\n', 'utf8')
    mod = 'name = "local/paint"\nversion = "0.1.0"\nimport { "3518936226-afk/moonreflow@'+version+'", }\n'
    (app/'moon.mod').write_text(mod, 'utf8')
    (app/'moon.pkg').write_text('import { "moonbitlang/core/bench", "3518936226-afk/moonreflow" @flow, }\npkgtype(kind: "executable")\n', 'utf8')
    template = (ROOT/'bench/paint.mbt.in').read_text('utf8')
    (app/'main.mbt').write_text(template.replace('@WIDTH@', str(width)).replace('@REPS@', str(repeats)), 'utf8')
    return app


def run(out, quick):
    packages = {'0.3.0': ROOT/'bench/baseline/paint-030.zip', release_version(): package_path()}
    if sha(packages['0.3.0']) != BASE_SHA:
        raise ValueError('Baseline package differs')
    work = ROOT/'work'
    work.mkdir(exist_ok=True)
    root = Path(tempfile.mkdtemp(prefix='host-paint-', dir=work))
    width, reps, processes = (16384, 3, 1) if quick else (1048576, 7, 4)
    apps = {v: prepare(root/v, p, v, width, reps) for v, p in packages.items()}
    samples = []
    for trial in range(processes):
        for version in list(apps)[::1 if trial % 2 == 0 else -1]:
            proc = subprocess.run(['moon', 'run', '.', '--target', 'js', '--release', '--frozen', '-d'],
                                  cwd=apps[version], encoding='utf8', capture_output=True, timeout=240)
            if proc.returncode:
                raise RuntimeError(proc.stderr[-1200:]+proc.stdout[-500:])
            for row in proc.stdout.splitlines():
                mark, case, step, inner, columns, calls, local, value = row.split()
                if (mark != 'paint' or local not in ('true', 'false') or not math.isfinite(float(value))
                        or float(value) < 0 or int(calls) < 1):
                    raise ValueError(row)
                if local != 'true':
                    raise ValueError('unexpected substitution: '+row)
                if version != '0.3.0' and int(calls) > 259:
                    raise ValueError('callback budget exceeded: '+row)
                samples.append(dict(version=version, trial=trial, case=case, step=int(step), inner=int(inner),
                                    columns=int(columns), calls=int(calls), local=local == 'true', us=float(value)))
    groups = {}
    for name in ('agree', 'small', 'sparse', 'dense'):
        groups[name] = {}
        for version in apps:
            data = [s for s in samples if s['version'] == version and s['case'] == name and s['step'] >= 2]
            keys = {(s['trial'], s['step']) for s in data}
            expected = {(t, i+2) for t in range(processes) for i in range(reps)}
            if keys != expected or len(data) != len(expected) or len({(s['calls'], s['local']) for s in data}) != 1:
                raise ValueError('inconsistent samples')
            values = sorted(s['us'] for s in data)
            groups[name][version] = dict(calls=data[0]['calls'], local=data[0]['local'], n=len(values),
                                         p50=statistics.median(values), p95=values[math.ceil(.95*len(values))-1])
        print(name, groups[name])
    result = dict(status='PASS', target='js release', unit='microseconds per call', processes=processes,
                  packages={v: sha(z) for v,z in packages.items()}, warmups=2, repeats=reps, groups=groups, samples=samples)
    out.parent.mkdir(exist_ok=True, parents=True)
    out.write_text(json.dumps(result, indent=2)+'\n', 'utf8', newline='\n')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--out', type=Path, required=True)
    cli.add_argument('--quick', action='store_true')
    args = cli.parse_args()
    run(args.out, args.quick)
