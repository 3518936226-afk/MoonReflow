"""Optional comparison of two real workloads after tools/pilot.py. No speed thresholds."""
import json
import os
from pathlib import Path
import shutil
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent/'tools'))
from bootstrap import prepare
from moonetui import WORK, invoke, sha
from pilot import check

if len(sys.argv) != 2:
    raise SystemExit('usage: python -B bench/pilot.py work/pilot')
root = Path(sys.argv[1]).resolve()
if not root.is_relative_to(WORK.resolve()) or not (root/'result.json').is_file():
    raise SystemExit('Use the output directory of tools/pilot.py')
if (WORK/'sdk/bin').is_dir():
    os.environ.update(prepare(WORK/'sdk'))
adapter = root/'widget/adapter'
app = adapter/'cost'
dest = root/'timing'
if dest.exists() or app.exists():
    raise SystemExit('Choose a fresh pilot workspace')
dest.mkdir()
app.mkdir()
shutil.copyfile(adapter/'pilot/moon.pkg', app/'moon.pkg')
shutil.copyfile(HERE/'moonetui/cost.mbt.in', app/'cost.mbt')
check(adapter, 'build', 'cost', '--target', 'js', '--release', '--frozen')
js, = (root/'widget/_build/js/release/build').rglob('cost.js')
shutil.copyfile(js, dest/'cost.mjs')
shutil.copyfile(HERE/'moonetui/measure.mjs', dest/'measure.mjs')
shutil.copyfile(HERE/'moonetui/retained.mjs', dest/'retained.mjs')
for name in ('compile.txt', 'history.txt'):
    shutil.copyfile(root/'trial'/name, dest/name)
stdout, _ = invoke(dest, ['node', 'measure.mjs'])
data = json.loads(stdout)
data['moduleSHA256'] = json.loads((root/'result.json').read_bytes())['moduleSHA256']
data['sha256'] = {f.name: sha(f.read_bytes()) for f in [app/'cost.mbt', adapter/'log.mbt', *sorted(dest.iterdir())]}
for task, details in data['tasks'].items():
    for mode, measures in details['times'].items():
        print(task, mode, 'p50/p95 us', *(f"{s}={v['p50']}/{v['p95']}" for s, v in measures.items()))
(dest/'measurements.json').write_text(json.dumps(data, indent=2) + '\n', 'utf8')
