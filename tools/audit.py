"""Check the internal consistency of the release evidence without executing a bundle."""
import argparse
import hashlib
import json
import math
import statistics
from pathlib import Path

from contracts import ROOT, module_hash, normalized
from release_labels import version as release_version


def check(ok, what):
    if not ok:
        raise ValueError('Evidence mismatch: ' + str(what))


def sha(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def times(values, places):
    ordered = sorted(values)
    check(all(math.isfinite(x) and x >= 0 for x in ordered), 'sample range')
    return dict(p50=round(statistics.median(ordered), places),
                p95=round(ordered[math.ceil(.95*len(ordered))-1], places))


def benchmark(read, core, js):
    # Recompute from individual records, independently of the benchmark drivers.
    fit = read('bench-fit/summary.json')
    check(fit['current'] == core and fit['profile'] == 'full', 'directory version')
    modes = {'flat', 'sparse', 'wrapped', 'churn', 'tabs', 'boundary'}
    check(set(fit['profiles']) == modes, 'directory modes')
    for version in ('base', 'previous', 'current'):
        runs = [read(f'bench-fit/{version}-{i}.json')['profiles'] for i in range(1, 4)]
        for name, saved in fit['profiles'].items():
            batches = [next(s for s in run if s['mode'] == name) for run in runs]
            check(all(s['sha256'] == saved['sha256'] and len(s['actions']) == 6
                      and s['lines'] == saved[version]['lines'] for s in batches), name)
            cold = [s['actions'][0]['directory_ms'] for s in batches]
            warm = [a for s in batches for a in s['actions'][1:]]
            resize = times([a['directory_ms'] for a in warm], 6)
            row = saved[version]
            check((statistics.median(cold), resize['p50'], resize['p95']) ==
                  (row['cold_ms'], row['resize_ms'], row['resize_p95_ms']), (name, version))
            for field in ('builds_with_frame', 'units_with_frame'):
                check(statistics.median(a[field] for a in warm) == row[field], field)
    interactive = read('bench-interactive/summary.json')
    check(interactive['current'] == core and interactive['hashes']['current'] == js
          and len(interactive['groups']) == 9, 'interactive version')
    for version in ('previous', 'current'):
        runs = [read(f'bench-interactive/{version}-{i}.json') for i in range(1, 6)]
        check(all(r['warmup'] == 3 and r['repetitions'] == 9 and
                  r['sha256'] == interactive['hashes'][version] for r in runs), version)
        for name, saved in interactive['groups'].items():
            rows = [s for r in runs for s in r['groups'][name]]
            check(all(r['digest'] == saved['digest'] and r['work'] == saved[version]['work']
                      for r in rows), (name, 'output or work'))
            for phase, count in [('first', 5), ('measured', 45)]:
                rows_at_phase = [r['timers'] for r in rows if r['phase'] == phase]
                check(len(rows_at_phase) == count, (name, phase))
                for timer, summary in saved[version][phase].items():
                    t = times([r[timer] for r in rows_at_phase], 6)
                    check(dict(n=count, **t) == summary, (name, phase, timer))
    host = read('host.json')
    check(len(host['groups']) == 9 and host['measuredFrames'] == 675, 'host sample count')
    for name, group in host['groups'].items():
        check(len(group['samples']) == 75, (name, 'samples'))
        for key, summary in group['summary'].items():
            check(times([r[key] for r in group['samples']], 4) == summary, (name, key))
    print('PASS directory 3 versions x 6 profiles, interaction 2 x 9, OpenSeek 9')
    for name in ('churn', 'tabs', 'boundary'):
        row = fit['profiles'][name]
        print(f"  {name} 0.2.0 -> {release_version()} p50 ms: {row['previous']['resize_ms']} -> {row['current']['resize_ms']}")


def paint_benchmark(read, package):
    data = read('paint-host.json')
    baseline = ROOT / 'bench/baseline/paint-030.zip'
    check(data['packages'] == {'0.3.0': sha(baseline), release_version(): package} and
          data['processes'] == 4 and data['warmups'] == 2 and data['repeats'] == 7
          and data['status'] == 'PASS', 'paint inputs')
    cases = {'agree': (1048576, 256, 1), 'small': (6, 256, 7),
             'sparse': (1048576, 1, 1048577), 'dense': (4095, 1, 2732)}
    check(set(data['groups']) == set(cases) and len(data['samples']) == 288, 'paint groups')
    for name, (columns, inner, previous) in cases.items():
        for version in data['packages']:
            samples = [s for s in data['samples'] if s['case'] == name and s['version'] == version]
            keys = {(s['trial'], s['step']) for s in samples}
            check(len(samples) == 36 and keys == {(t, i) for t in range(4) for i in range(9)},
                  (name, version, 'paint series'))
            calls = samples[0]['calls']
            check(all(s['columns'] == columns and s['inner'] == inner and s['calls'] == calls
                      and s['local'] is True and math.isfinite(s['us']) and s['us'] >= 0 for s in samples),
                  (name, version, 'paint result'))
            check(calls == previous if version == '0.3.0' else 1 <= calls <= min(259, previous),
                  (name, version, 'paint budget'))
            observed = sorted(s['us'] for s in samples if s['step'] >= 2)
            expected = dict(n=28, calls=calls, local=True, p50=statistics.median(observed),
                            p95=observed[math.ceil(.95*len(observed))-1])
            check(data['groups'][name][version] == expected, (name, version, 'paint latency'))
    print('PASS host paint 288 raw samples, including warmups')


def host_checks(read, report):
    from host_rejection import TUI, SEEK
    failure = read('host-rejection.json')
    check(failure == report['hostRejection'] and failure['status'] == 'PASS', 'host rejection')
    for name, case, target in [('moonetui', TUI, 'js'), ('openseek', SEEK, 'wasm')]:
        check(failure[name] == dict(passed=True, target=target, exit=0, executed=True,
              testSHA256=hashlib.sha256(case.encode()).hexdigest()), (name, 'incompatible host'))
    from compare_hosts import WIDGET, WIDE
    pair = read('paired.json')
    check(pair['probes'] == {k: hashlib.sha256(v.encode()).hexdigest()
                            for k, v in [('input', WIDGET), ('width', WIDE)]}, 'host probes')
    for version in ('0.3.0', release_version()):
        old = version == '0.3.0'
        row = pair[version]
        check(row['calls'] == (1048577 if old else 38), ('sparse repair', version))
        check(row['events'] == dict(oversize=dict(consumed=old, repainted=old, changed=old),
              passive=dict(consumed=False, repainted=False, changed=old)), (version, 'passive input'))
        expected = json.loads(json.dumps(failure))
        if old:
            expected['status'] = 'FAIL'
            for name in ('moonetui', 'openseek'):
                expected[name].update(passed=False, exit=2)
        check(row['incompatible'] == expected, (version, 'host fallback'))
    ring = read('ring.json')
    check(ring == report['ring'] and ring['status'] == 'PASS' and ring['continuations'] == 60,
          'ring records')
    for metric, value in dict(rounds=54, rankChecks=59608, seeks=49288, edits=162, rotations=48).items():
        check(value == ring[metric] == sum(g[metric] for g in ring['groups']), metric)
    targets = report['moonetui']['targets']
    check(set(targets) == {'js', 'wasm-gc', 'wasm'} and all(t['tests'] == 11 and t['upstreamLogs'] == 1 for t in targets.values())
          and report['moonetui'] == read('moonetui/result.json'), 'widget targets')
    print('PASS host rejection, widget tests and ring totals')


def check_replays(base, report):
    # Cross-check independent files as well as totals within the full report.
    def read(name):
        return json.loads((base / name).read_bytes())

    plain, styled = report['oracles'], report['styled']
    check(len(plain) == 6 and sum(s['events'] for s in plain) == report['frames'] and
          all(s['status'] == 'PASS' and s['events'] == s['steps'] * s['cases'] ==
              sum(s['distribution'].values()) for s in [*plain, styled]), 'oracle events')
    check(styled['moduleSHA256'] == report['assets']['lib/index.mjs']['sha256'], 'styled bundle')
    for engine, result in [('chromium', report['browser']),
                           ('firefox', report['otherBrowsers']['firefox']),
                           ('webkit', report['otherBrowsers']['webkit'])]:
        check(result.get(engine) and result['status'] == 'PASS' and result['offline'] and
              result['page_errors'] == result['external_requests'] == 0 and
              len(result['checks']) >= 10, engine)

    tui, seek, rejection = read('moonetui/result.json'), report['openseek'], report['hostRejection']
    check(tui == report['moonetui'] and tui['status'] == 'PASS' and tui['frames'] == 13, 'MoonetUI')
    check(seek['passed'] == 19 and seek['comparison_cases'] == 697, 'OpenSeek')
    check(rejection['status'] == 'PASS' and
          all(rejection[k]['executed'] and rejection[k]['passed'] and rejection[k]['exit'] == 0
              for k in ('moonetui', 'openseek')), 'host rejection')
    pilot = read('pilot.json')
    check(pilot['moduleSHA256'] == tui['moduleSHA256'] and pilot['pilotTests'] == 9 and
          pilot['logReaderTests'] == dict.fromkeys(['js', 'wasm-gc', 'wasm'], 19), 'pilot')
    jobs = read('ci.json')['jobs']
    for name in ('verification', 'windows-native', 'macos-native'):
        job = jobs[name]
        check(job['result'] == 'success' and
              job['passed'] == dict.fromkeys(['js', 'wasm-gc', 'wasm', 'native'], 150), name)
    check(jobs['verification']['starter_zip_tested'] and
          jobs['verification']['native_trace_matches_js'], 'CI integration')


def audit_selection(base, report, kit, archive):
    """Check the 0.4 candidate's local runs separately from the 0.3.2 archive."""
    check(report['status']=='PASS' and report['module_sha256']==module_hash(rc2_info=True), 'source')
    runs=report['stages']
    stages={s['id'] for s in runs}
    check(len(stages)==len(runs) and all(s['status']=='PASS' and s['exit']==0 for s in runs), 'stages')
    check({'contracts','selection','typecheck','packaged-consumer','doc-examples','moonetui',
           'mutations','bench-paint-host','viewer','browser-firefox','browser-webkit',
           'release-labels'} <= stages, 'candidate coverage')
    check(report['tests']==dict.fromkeys(['js','wasm','wasm-gc','native-windows-synchronous'],150),
          'core suite')
    check_replays(base, report)
    lib=report['consumer']['moduleSHA256']
    check(report['moonetui']['moduleSHA256']==report['examples']['moduleSHA256']==lib, 'package')
    check(report['consumer']['readerSHA256']==sha(ROOT/'examples/consumer/main.mbt'), 'consumer')
    for target in ('js','wasm','wasm-gc'):
        check(report['moonetui']['targets'][target]['tests']==14, target)
    data=json.loads((base/'selection.json').read_bytes())
    check(data['librarySHA256']==report['assets']['lib/index.mjs']['sha256'], 'selection bundle')
    check(data['cases']==report['selection'] and
          [(c['line'],c['code']) for c in data['cases']]==[(29,'Error: [4036]'),(36,'Error: [4033]')],
          'duplicate source addresses')
    for file, count in [('mutation.json',40),('selection-mutants.json',3)]:
        m=json.loads((base/file).read_bytes())
        check(m['status']=='PASS' and m['control']==m['restored'] and
              len(m['mutants'])==m['killed']==count and
              all(case['status']=='killed' and case['failed']>0 for case in m['mutants']), file)
    if archive:
        check(sha(archive)==lib, archive)
    if kit:
        for path, asset in report['assets'].items():
            check(sha(kit/path)==asset['sha256'], path)
    print('PASS stored 0.4.0 candidate, source selection and package references')


def audit(base, kit=None, archive=None):
    def read(rel):
        return json.loads((base / rel).read_bytes())
    report = read('report.json')
    if release_version()=='0.4.0':
        return audit_selection(base, report, kit, archive)
    stages = report['stages']
    # The archived 0.3.2 run predates the addition of the public repository URL.
    # Check that exact field, then compare all other module bytes with the historical digest.
    manifest = normalized(ROOT / 'moon.mod')
    field = b'repository = "https://github.com/3518936226-afk/MoonReflow"\n\n'
    check(manifest.count(field) == 1, 'public repository')
    candidate_hash = module_hash(manifest.replace(field, b'', 1))
    check(report['status'] == 'PASS' and report['module_sha256'] == candidate_hash, 'source')
    check(len({s['id'] for s in stages}) == len(stages) and
          all(s['status'] == 'PASS' and s['exit'] == 0 for s in stages), 'stages')
    check(set(report['tests'].values()) == {141}, 'core totals')
    check(len(stages) == 52 and {'release-labels', 'host-rejection', 'bench-paint-host', 'ring', 'mutations', 'terminal-webkit', 'packaged-consumer'}
          <= {s['id'] for s in stages}, 'release stages')
    check(report['consumer']['readerSHA256'] == sha(ROOT / 'examples/consumer/main.mbt'),
          'standalone reader')
    lib = report['consumer']['moduleSHA256']
    js = report['assets']['lib/index.mjs']['sha256']
    check(lib == report['examples']['moduleSHA256'] == read('palette/report.json')['module']
          == read('moonetui/result.json')['moduleSHA256'], 'package linkage')
    check(js == report['examples']['bundleSHA256'] == read('styled.json')['moduleSHA256']
          == read('ring.json')['librarySHA256'], 'JS linkage')
    if kit:
        for rel, item in report['assets'].items():
            check(sha(kit / rel) == item['sha256'] and
                  (kit / rel).stat().st_size == item['bytes'], rel)
    if archive:
        check(sha(archive) == lib, archive)
    print(f'PASS {len(stages)} recorded stages, package {lib[:12]}, JS {js[:12]}')
    traces = [read('oracle-' + name + '.json') for name in
              ('history', 'scroll', 'projection', 'directory', 'partial', 'alternate')]
    check(sum(t['events'] for t in traces) == report['frames'] == 671690 and
          all(t['status'] == 'PASS' for t in traces), 'history')
    styled = read('styled.json')
    check(styled['events'] == styled['steps'] * styled['cases'] == 105000 and
          styled['status'] == 'PASS' and styled == report['styled'], 'color events')
    m = read('mutation.json')
    check(m['control'] == m['restored'] and m['control']['status'] == 'passed'
          and len(m['mutants']) == 40 and all(item['status'] == 'killed'
          and item['total'] == 141 and item['failed'] > 0 for item in m['mutants']), 'mutations')
    print('PASS 671690 history events, 105000 styled events, 40 mutation witnesses')
    reference = read('richlog.json')
    for name in ('main.mbt', 'moon.mod', 'moon.pkg'):
        check(reference['source'][name] == sha(ROOT/'examples/richlog'/name), name)
    check(reference['upstream'] == report['moonetui']['moonetui'] and
          set(reference['targets']) == {'js', 'wasm-gc', 'wasm'}, 'RichLog origin')
    wide = ['abcdefghijkl', ' '*12, ' '*12]
    narrow = ['abcd', 'efgh', 'ijkl']
    control = [
        ('write-wide', 12, 1, wide), ('shrink', 4, 1, ['abcd', ' '*4, ' '*4]),
        ('restore', 12, 1, wide), ('rewrite-narrow', 4, 3, narrow),
        ('expand', 12, 3, [s.ljust(12) for s in narrow]), ('rewrite-wide', 12, 1, wide),
    ]
    expected = [dict(event=e, width=w, strips=n, rows=r) for e, w, n, r in control]
    check(all(v == expected for v in reference['targets'].values()), 'RichLog baseline and rewrite')
    trace = base / 'moonetui/js.ndjson'
    entries = [json.loads(line) for line in trace.read_bytes().splitlines()]
    observed = read('moonetui/xterm.json')['observed']
    check(len(entries) == len(observed) == 13 and
          all(t['trace'] == sha(trace) for t in report['moonetui']['targets'].values()), 'VT trace')
    check(entries[1]['rows'] == expected[1]['rows'] and entries[3]['rows'] == expected[3]['rows'],
          'component versus full-app results')
    for src, dest in zip(entries, observed):
        check(src['rows'] == dest['grid'] and src['event'] == dest['event']
              and src['widget'] == dest['widget'] and len(src['stream'].encode()) == dest['bytes'],
              src['event'])
    for engine in ('chromium', 'webkit'):
        record = read(f'terminal-{engine}/report.json')
        check(record['invalidTraceRejected'] and record['pageErrors'] == 0
              and record['htmlSHA256'] == report['assets']['TerminalReplay.html']['sha256'], engine)
    trial = read('moonetui/conpty.json')
    reader = report['moonetui']['reader']
    check(reader['sha256'] == trial['programSHA256'] == report['assets']['ReadLogs.cjs']['sha256']
          and reader['snapshot']['sha256'] == trial['upstreamSHA256'] == sha(ROOT/'integration/moonetui/logs.zip'),
          'terminal reader linkage')
    screens = {e['frame']: e['grid'] for e in trial['reader']}
    original = {e['frame']: e['grid'] for e in trial['before']}
    check(len(original) == 5 and len(screens) == 15 and original['narrow'] == original['enter']
          and all('job 8412' in ''.join(g) and 'sent in 240ms' not in ''.join(g)
                  for g in [original['narrow'], screens['narrow']]), 'clipped host')
    check(all('> 200 18:06:38 INFO job 8412 sent in 240ms' in ''.join(screens[k])
              for k in ['expand', 'tighter', 'wider'])
          and all('> 193 18:06:24 INFO job 8412 sent in 240ms' in ''.join(screens[k])
                  for k in ['enter-filter', 'narrow-filter', 'wide-filter'])
          and screens['up'] != screens['down'] == screens['expand']
          and screens['open'] == screens['back'] and screens['previous'] == screens['close'],
          'terminal reading and return')
    print('PASS 13 VT frames, 5 + 15 ConPTY screens, browser records and negative control')
    if (base / 'linux-native.txt').is_file() or (base / 'linux-native.json').is_file():
        metadata = read('linux-native.json')
        inputs = read('linux-inputs.json')
        check(inputs['moonetui/js.ndjson'] == sha(trace), 'Linux trace input')
        for src in (ROOT / 'integration/openseek').glob('*.mbt.in'):
            check(inputs['openseek/openseek_tui/tui/reflow/' + src.stem] == sha(src), src.name)
        adapter = ROOT / 'examples/moonetui'
        for src in (adapter / 'log.mbt', adapter / 'checks/widget_test.mbt', *sorted((adapter/'inspect').glob('*.mbt'))):
            check(inputs['moonetui/adapter/' + src.relative_to(adapter).as_posix()] == sha(src),
                  src.name)
        log = (base / 'linux-native.txt').read_text('utf8')
        for pattern in ['package-sha256 ' + lib, 'reader-sha256 ' + report['consumer']['readerSHA256'],
                        'limits-sha256 ' + sha(ROOT / 'examples/consumer/checks/reader_limits_test.mbt'),
                        'host-files-manifest-sha256 ' + sha(base / 'linux-inputs.json'),
                        sha(trace) + '  ../native.ndjson', 'END-MOONREFLOW code=0']:
            check(pattern in log, pattern)
        for count in (141, 1, 19, 11):
            check(log.count(f'Total tests: {count}, passed: {count}, failed: 0.') == (2 if count == 1 else 1), count)
        check(metadata['logSHA256'] == sha(base / 'linux-native.txt'), 'Linux serial log')
        print('PASS Linux package, reader, host inputs and native trace')
    else:
        raise ValueError('Evidence mismatch: missing Linux records')
    trial = read('build-log.json')
    count = trial['bytes']
    check(trial['status'] == 'PASS' and trial['module'] == js and
          trial['cli'] == report['assets']['moonreflow.mjs']['sha256'] and
          trial['summary'] == 'Total tests: 19, passed: 19, failed: 0.' and
          trial['sourceLine'] > 0 and count > len(trial['summary']), 'compiled log')
    widths = [80, 27, 13, 7, 40]
    check(trial['results'] == [dict(width=w, summaryRows=math.ceil(len(trial['summary'])/w))
                               for w in widths], 'build log wrapping')
    check(trial['streaming'] == [dict(chunkBytes=n, checks=math.ceil(count/n)+1+len(widths))
                                 for n in (1, 7, 97)], 'build log chunks')
    if (base/'moonetui/paint.json').is_file():
        widget = read('moonetui/paint.json')
        check(widget['logSHA256'] == trial['logSHA256'] and widget['package'] == lib
              and widget['adapterSHA256'] == sha(ROOT/'examples/moonetui/log.mbt'),
              'widget measurement inputs')
    edits = read('edit.json')
    check(edits['script'] == sha(ROOT/'bench/edit.mjs')
          and all(run['sha256'] == js for run in edits['runs'][release_version()]),
          'JS edit benchmark inputs')
    host_checks(read, report)
    paint_benchmark(read, lib)
    paint_benchmark(lambda rel: read('repeat/' + rel), lib)
    labels = (base / 'release-labels.txt').read_text('utf8').split()
    check(labels == ['PASS', release_version(), 'MoonReflow.html', 'lib/index.mjs', 'ColorLogs.html',
                     'TerminalReplay.html', '--help', '--version'], 'release labels')
    benchmark(read, report['module_sha256'], js)
    print('Only stored records were checked. Use tools/verify.py to execute the tests.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--evidence', type=Path, default=ROOT / 'evidence' / release_version())
    parser.add_argument('--kit', type=Path)
    parser.add_argument('--archive', type=Path)
    args = parser.parse_args()
    audit(args.evidence, args.kit, args.archive)
