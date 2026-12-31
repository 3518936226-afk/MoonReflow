"""Checked comparison to the rebuilt 0.2.0 library, alternating fresh Node processes."""
import argparse, json, math, statistics, subprocess, tempfile
from pathlib import Path
from previous import ROOT, VERSION, REBUILT_JS, bundle, previous, sha


def run(out, revision, quick):
    old = previous()
    work = Path(tempfile.mkdtemp(dir=ROOT/'work', prefix='interactive-'))
    builds = dict(previous=bundle(old, work/'old'), current=bundle(ROOT, work/'new'))
    if sha(builds['previous']) != REBUILT_JS:
        raise ValueError('Rebuilt 0.2.0 JS differs. Use the SDK in toolchain.lock.json')
    out.mkdir(parents=True, exist_ok=True)
    runs = 1 if quick else 5
    profile = 'quick' if quick else 'full'
    raw = {k: [] for k in builds}
    for rep in range(runs):
        for key in (list(reversed(builds)) if rep % 2 else builds):
            dest = out/f'{key}-{rep+1}.json'
            subprocess.run(['node', ROOT/'bench/interactive.mjs', builds[key], dest, profile],
                           cwd=ROOT, check=True)
            row = json.loads(dest.read_bytes())
            if row['sha256'] != sha(builds[key]):
                raise AssertionError(key)
            raw[key].append(row['groups'])
    result = dict(status='PASS', previous=VERSION, current=revision, profile=profile,
                  unit='milliseconds', processesPerVersion=runs, groups={},
                  hashes={k: sha(p) for k, p in builds.items()},
                  warmupFollowingFirst=row['warmup'], measuredPerProcess=row['repetitions'])

    def stat(xs):
        if not xs or not all(math.isfinite(x) and x >= 0 for x in xs):
            raise AssertionError(xs)
        return dict(n=len(xs), p50=round(statistics.median(xs), 6),
                    p95=sorted(xs)[math.ceil(.95*len(xs))-1])

    for name in raw['current'][0]:
        section = result['groups'][name] = {}
        signatures = {s['digest'] for entries in raw.values() for r in entries for s in r[name]}
        if len(signatures) != 1:
            raise AssertionError('Unequal frames, rows or coordinates for '+name)
        section['digest'] = signatures.pop()
        for key, batch in raw.items():
            samples = [s for r in batch for s in r[name]]
            metrics = section[key] = {'work': samples[0]['work']}
            if any(s['work'] != metrics['work'] for s in samples):
                raise AssertionError('Non-deterministic work '+name)
            for phase in ['first','measured']:
                metrics[phase] = {t: stat([s['timers'][t] for s in samples if s['phase']==phase])
                                  for t in samples[0]['timers']}
        print(name, [section[k]['measured'] for k in builds])
    ascii_rows = result['groups']['ascii-sliced']['current']['work']
    if ascii_rows['unitsWithFrame'] != 0 or ascii_rows['resizeCalls'] != 1:
        raise AssertionError(ascii_rows)
    (out/'summary.json').write_text(json.dumps(result, indent=2)+'\n', 'utf8', newline='\n')


if __name__=='__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out', type=Path, default=ROOT/'work/interactive')
    p.add_argument('--revision', default='working-tree')
    p.add_argument('--quick', action='store_true')
    a = p.parse_args()
    run(a.out.resolve(), a.revision, a.quick)
