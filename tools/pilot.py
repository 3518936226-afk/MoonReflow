"""Check both standalone consumers against one core ZIP and assemble a local trial."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
from bootstrap import prepare
from consumer import ROOT, TARGETS, package, unpack
from moonetui import SAMPLE, WORK, build, invoke, sha


def check(cwd, *args):
    plan, _ = invoke(cwd, ['moon', *args, '--dry-run'])
    if re.search(r'\bmoonx\b|^.*\bpre-build\b', plan, re.M):
        raise ValueError('unexpected generator in consumer build')
    stdout, stderr = invoke(cwd, ['moon', *args])
    if args[0] == 'test':
        n = re.search(r'Total tests: ([1-9]\d*), passed: \1, failed: 0\b', stdout + stderr)
        if not n:
            raise AssertionError(stdout + stderr)
        print('PASS', cwd.name, *args, n[1], 'tests')
        return int(n[1])


def assemble(archive, cache, out):
    widget, reader, trial = out/'widget', out/'reader', out/'trial'
    out.mkdir(parents=True)
    build(cache, widget, archive, widget_only=True)
    adapter = widget/'adapter'
    shutil.copytree(SAMPLE/'pilot', adapter/'pilot', ignore=shutil.ignore_patterns('_build', '.mooncakes'))
    invoke(adapter, ['moon', 'fmt', 'pilot', '--check'])
    pilot_tests = check(adapter, 'test', 'pilot', '--target', 'js', '--frozen')
    check(adapter, 'build', 'pilot', '--release', '--target', 'js', '--frozen')
    pilot, = (widget/'_build/js/release/build').rglob('pilot.js')

    # The reader only sees the installed library. No widget or upstream modules.
    unpack(archive, reader/'lib')
    app = reader/'logreader'
    shutil.copytree(ROOT/'examples/logreader', app, ignore=shutil.ignore_patterns('_build', '.mooncakes'))
    (reader/'moon.work').write_text('members = [\n  "./lib",\n  "./logreader",\n]\n', 'utf8', newline='\n')
    invoke(app, ['moon', 'fmt', '--check'])
    tests = {t: check(app, 'test', '.', '--target', t, '--frozen') for t in TARGETS}
    check(app, 'build', 'cli', '--release', '--target', 'js', '--frozen')
    cli = reader/'_build/js/release/build/local/logreader/cli/cli.js'

    trial.mkdir()
    shutil.copyfile(pilot, trial/'pilot.mjs')
    shutil.copyfile(cli, trial/'LogReader.cjs')
    for name in ('compare.mjs', 'compile.txt', 'history.txt', 'README.md'):
        shutil.copyfile(SAMPLE/'pilot'/name, trial/name)
    for name in ('LICENSE', 'LICENSE-UNICODE', 'NOTICE-MOONBIT', 'THIRD_PARTY_NOTICES.md'):
        shutil.copyfile(ROOT/name, trial/name)
    notices = trial/'THIRD_PARTY_NOTICES.md'
    notices.write_text(
        '# 本试用包的程序和许可\n\n'
        'LogReader.cjs 由 local/logreader 与 MoonReflow 编译。pilot.mjs 另含 MoonetUI 0.6.1 '
        '和实际参与构建的 MoonBit 依赖。RichLog 原作者为 Leo Cheng，版权年份 2026。'
        '使用随包的 Apache-2.0 许可、Unicode 许可和 MoonBit 声明。'
        '下方保留完整项目的来源说明，ReadLogs.cjs、xterm.js 及浏览器示例未装入本试用包。\n\n'
        + notices.read_text('utf8'), 'utf8', newline='\n')
    # Both the raw compiler output and the shipped CLI must advertise a runnable name.
    for program in (cli, trial/'LogReader.cjs'):
        help_text, _ = invoke(program.parent, ['node', program.name, '--help'])
        if 'Usage: node ' + program.name + ' ' not in help_text:
            raise AssertionError('wrong entry in --help for ' + program.name)
    version, _ = invoke(trial, ['node', 'LogReader.cjs', '--version'])
    for module in (reader/'lib/moon.mod', app/'moon.mod'):
        expected = re.search(r'^version\s*=\s*"([^"]+)"', module.read_text('utf8'), re.M)[1]
        if expected not in version:
            raise AssertionError('stale version in ' + module.parent.name)
    print('PASS CLI help and version for source and packaged entry')
    result = dict(moduleSHA256=sha(archive.read_bytes()), pilotTests=pilot_tests, logReaderTests=tests)
    info, _ = invoke(trial, ['node', 'LogReader.cjs', '--json', '--find', 'Match', 'compile.txt'])
    found = json.loads(info)
    if found['match']['status'] != 'matched' or found['anchor'] != dict(line=3, offset=21, at=1):
        raise AssertionError('first diagnostic changed')
    for name, line in [('compile.txt', 29), ('history.txt', 50)]:
        text, _ = invoke(trial, ['node', 'compare.mjs', '--json', name, str(line)])
        data = json.loads(text)
        summary = data['summary']
        records = 221 if name == 'compile.txt' else 98
        if not (data['ok'] and data['target_line'] == line and data['initial_records'] == records
                and summary['append_only_tie'] and summary['reflow_log_all_aligned']
                and summary['rich_log_all_aligned'] and summary['all_fair']
                and summary['rich_log_resubmitted_records'] == (records + 2) * 3
                and summary['reflow_log_resubmitted_records'] == 0
                and [p['width'] for p in data['phases']] == [80, 80, 36, 20, 80]):
            raise AssertionError(name + ': comparison changed')
        result[name] = data
    (out/'result.json').write_text(json.dumps(result, indent=2) + '\n', 'utf8')
    print('PASS LogReader and both MoonetUI comparisons, see', trial)


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache', type=Path, default=WORK/'moonetui-cache')
    p.add_argument('--out', type=Path, default=WORK/'pilot', help='new folder under work/')
    p.add_argument('--archive', type=Path, help='use an existing local core ZIP')
    a = p.parse_args()
    if not a.out.resolve().is_relative_to(WORK.resolve()) or a.out.exists():
        p.error('choose a new folder under work/')
    if (WORK/'sdk/bin').is_dir():
        os.environ.update(prepare(WORK/'sdk'))
    assemble(a.archive or package(), a.cache.resolve(), a.out.resolve())
