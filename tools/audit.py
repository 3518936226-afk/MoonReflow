"""Check the internal consistency of the 0.3.0 evidence without executing a bundle."""
import argparse
import hashlib
import json
import math
import statistics
from pathlib import Path

from contracts import ROOT, module_hash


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
        print(f"  {name} 0.2.0 -> 0.3.0 p50 ms: {row['previous']['resize_ms']} -> {row['current']['resize_ms']}")


def audit(base, kit=None, archive=None):
    def read(rel):
        return json.loads((base / rel).read_bytes())
    report = read('report.json')
    stages = report['stages']
    check(report['status'] == 'PASS' and report['module_sha256'] == module_hash(), 'source')
    check(len({s['id'] for s in stages}) == len(stages) and
          all(s['status'] == 'PASS' and s['exit'] == 0 for s in stages), 'stages')
    check(set(report['tests'].values()) == {133}, 'core totals')
    check(len(stages) == 49 and {'ring', 'mutations', 'terminal-webkit', 'packaged-consumer'}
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
          and len(m['mutants']) == 37 and all(item['status'] == 'killed'
          and item['total'] == 133 and item['failed'] > 0 for item in m['mutants']), 'mutations')
    print('PASS 671690 history events, 105000 styled events, 37 mutation witnesses')
    trace = base / 'moonetui/js.ndjson'
    entries = [json.loads(line) for line in trace.read_bytes().splitlines()]
    observed = read('moonetui/xterm.json')['observed']
    check(len(entries) == len(observed) == 13 and
          all(t['trace'] == sha(trace) for t in report['moonetui']['targets'].values()), 'VT trace')
    for src, dest in zip(entries, observed):
        check(src['rows'] == dest['grid'] and src['event'] == dest['event']
              and src['widget'] == dest['widget'] and len(src['stream'].encode()) == dest['bytes'],
              src['event'])
    for engine in ('chromium', 'webkit'):
        record = read(f'terminal-{engine}/report.json')
        check(record['invalidTraceRejected'] and record['pageErrors'] == 0
              and record['htmlSHA256'] == report['assets']['TerminalReplay.html']['sha256'], engine)
    print('PASS 13 VT frames, browser records and negative control')
    if (base / 'linux-native.txt').is_file() or (base / 'linux-native.json').is_file():
        metadata = read('linux-native.json')
        log = (base / 'linux-native.txt').read_text('utf8')
        for pattern in ['package-sha256 ' + lib, 'reader-sha256 ' + report['consumer']['readerSHA256'],
                        'limits-sha256 ' + sha(ROOT / 'examples/consumer/checks/reader_limits_test.mbt'),
                        'host-files-manifest-sha256 ' + sha(base / 'linux-inputs.json'),
                        sha(trace) + '  ../native.ndjson', 'END-MOONREFLOW code=0']:
            check(pattern in log, pattern)
        for count in (133, 1, 18, 6):
            check(f'Total tests: {count}, passed: {count}, failed: 0.' in log, count)
        check(metadata['logSHA256'] == sha(base / 'linux-native.txt'), 'Linux serial log')
        print('PASS Linux package, reader, host inputs and native trace')
    benchmark(read, report['module_sha256'], js)
    print('Only stored records were checked. Use tools/verify.py to execute the tests.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--evidence', type=Path, default=ROOT / 'evidence/0.3.0')
    parser.add_argument('--kit', type=Path)
    parser.add_argument('--archive', type=Path)
    args = parser.parse_args()
    audit(args.evidence, args.kit, args.archive)
