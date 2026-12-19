"""Measure warm widget paints on a prepared MoonetUI suite. Never save log text."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent/'tools'))
from moonetui import invoke, sha, WORK


def sample(directory, log, counted):
    app = directory/'adapter'
    source = app/'log.mbt'
    if counted:
        code = source.read_text('utf8')
        mark = 'let value = @strip.Seg::new(text, style)'
        if code.count(mark) != 1:
            raise ValueError('Check the measurement site in ReflowLog')
        code = code.replace(mark, 'probe_call()\n        ' + mark)
        source.write_text(code + '''
///|
extern "js" fn probe_call() -> Unit =
  #| () => { globalThis.moonReflowProbes = (globalThis.moonReflowProbes ?? 0) + 1 }
''', 'utf8')
    command = ['moon', 'build', 'profile', '--release', '--target', 'js', '--frozen', '-d']
    plan, _ = invoke(app, [*command, '--dry-run'])
    if 'moonx ' in plan or 'pre-build' in plan:
        raise ValueError('Unexpected generator')
    invoke(app, command)
    entry, = (directory/'_build/js/release/build').rglob('profile.js')
    batches = []
    for _ in range(1 if counted else 4):
        log_data = subprocess.check_output(['node', entry], cwd=directory, input=log, timeout=180)
        batches.append([json.loads(line) for line in log_data.splitlines()])
    return batches


def run(suite):
    ui = suite/'moonetui'
    log = (suite/'openseek.log').read_bytes()
    if b'Total tests:' not in log:
        raise ValueError('Supply the full OpenSeek test log')
    with tempfile.TemporaryDirectory(dir=WORK, prefix='widget-') as tmp:
        base = Path(tmp)/'suite'
        shutil.copytree(ui, base, ignore=shutil.ignore_patterns('_build', '.git', '.mooncakes', 'target'))
        profile = base/'adapter/profile'
        profile.mkdir()
        for src in (here/'moonetui').glob('*.in'):
            shutil.copyfile(src, profile/src.stem)
        timed = sample(base, log, False)
        probes, = sample(base, log, True)
    for counts, *runs in zip(probes, *timed, strict=True):
        calls = counts.pop('calls')
        if not calls or counts.pop('samples_ms'):
            raise ValueError('Expected the counting build')
        series = []
        for trial in runs:
            times = trial.pop('samples_ms')
            if trial.pop('calls') or trial != counts or len(times) != 9:
                raise ValueError('Rendering metrics differ between builds')
            series.append(times)
        counts.update(calls=calls, samples_ms=series)
    return dict(logBytes=len(log), logSHA256=sha(log), adapterSHA256=sha((ui/'adapter/log.mbt').read_bytes()),
                package=json.loads((ui/'result.json').read_bytes())['moduleSHA256'],
                warmups=3, processes=4, samples=probes)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('suite', type=Path)
    cli.add_argument('--out', type=Path, required=True)
    args = cli.parse_args()
    result = run(args.suite.resolve())
    with args.out.open('x', encoding='utf8', newline='\n') as f:
        f.write(json.dumps(result, indent=2) + '\n')
    print('PASS', len(result['samples']), 'widget paints, timing and call counts measured separately')
