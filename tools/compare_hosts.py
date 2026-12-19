"""Replay the same width and passive-input probes on two prepared host suites.

Inputs are trusted local build directories, one per version. This script works
on disposable copies and runs the same MoonBit compiler on both sides.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import host_rejection
from consumer import ROOT
from release_labels import version as release_version

WIDGET = r'''///|
test "reject oversize and passive widget input before changing the view" {
  let v = @flow.Viewport(width=5, height=2)
  v.append("1\n2\n3\n4")
  let w : &@widget.Widget = @adapter.ReflowLog::new(v)
  let size = @geom.Size::new(10, 2_000_000)
  let ctx = @widget.Ctx::new(7, size, focused=true)
  let rev = v.revision()
  let consumed = w.handle(ctx, Key(@event.Key::of(PageUp)))
  println("oversize consumed=\{consumed} repainted=\{!ctx.asked().is_empty()} changed=\{rev != v.revision()}")
  assert_false(consumed)
  assert_true(ctx.asked().is_empty() && rev == v.revision())
}

///|
test "a pass-through key cannot change layout" {
  let v = @flow.Viewport(width=5, height=2)
  v.append("1\n2\n3\n4")
  let w : &@widget.Widget = @adapter.ReflowLog::new(v)
  let ctx = @widget.Ctx::new(7, @geom.Size::new(10, 3), focused=true)
  let rev = v.revision()
  let consumed = w.handle(ctx, Key(@event.Key::of(Left)))
  println("passive consumed=\{consumed} repainted=\{!ctx.asked().is_empty()} changed=\{rev != v.revision()}")
  assert_false(consumed)
  assert_true(ctx.asked().is_empty() && rev == v.revision())
}

'''
WIDE = r'''///|
test "sparse host-width disagreement in a wide row" {
  let n = 1048576
  let v = @flow.Viewport(width=n, height=1, ambiguous_wide=true)
  let mut calls = 0
  let text = "a".repeat(524287) + "·" + "b".repeat(524287)
  let fit = v.fit_paint(text, columns=n, render=s => {
    calls += 1
    (s, s.length())
  }).unwrap()
  println("calls=\{calls} width=\{fit.value.length()}")
  assert_true(fit.value == "a".repeat(524287) + "??" + "b".repeat(524287))
  assert_true(calls <= 128)
}

'''


def test(app, name, legacy):
    p = subprocess.run(['moon', 'test', 'checks', '--target', 'js', '--frozen', '-d'],
                       cwd=app, encoding='utf8', capture_output=True, timeout=240)
    raw = p.stdout + '\n' + p.stderr
    summary = re.search(r'Total tests: (\d+), passed: (\d+), failed: (\d+)', raw)
    target = ((8, 6, 2) if legacy else (10, 10, 0)) if name == 'widget' else (
        (1, 0, 1) if legacy else (1, 1, 0))
    if (not summary or (p.returncode != 0) != legacy
            or tuple(map(int, summary.groups())) != target):
        raise ValueError((name, raw[-1200:]))
    return raw


def run(source, version, dest):
    old = version == '0.3.0'
    if not (source/'moonetui/adapter/log.mbt').is_file():
        raise ValueError('Expected a verification directory containing both prepared hosts')
    for name in ('moonetui', 'openseek'):
        shutil.copytree(source/name, dest/name, ignore=shutil.ignore_patterns(
            '_build', '.git', '.mooncakes', 'target'))
    ui = dest/'moonetui'
    for module in (ui/'lib', dest/'openseek/reflow'):
        if ('version = "'+version+'"') not in (module/'moon.mod').read_text('utf8'):
            raise ValueError('Wrong MoonReflow version')
    reader = ui/'reader'
    (reader/'checks').mkdir(parents=True)
    (reader/'moon.mod').write_text('name = "local/reader"\nversion = "0.1.0"\n'
        'import { "3518936226-afk/moonreflow@'+version+'", }\n', 'utf8')
    (reader/'checks/moon.pkg').write_text(
        'import { "3518936226-afk/moonreflow" @flow, } for "test"\n', 'utf8')
    (reader/'checks/wide_test.mbt').write_text(WIDE, 'utf8', newline='\n')
    (ui/'adapter/checks/state_test.mbt').write_text(WIDGET, 'utf8', newline='\n')
    workspace = ui/'moon.work'
    config = workspace.read_text('utf8')
    if config.count('"./lib"') != 1:
        raise ValueError('Unexpected MoonetUI workspace')
    workspace.write_text(config.replace('"./lib"', '"./lib", "./reader"'), 'utf8', newline='\n')
    wide = test(reader, 'width', old)
    widget = test(ui/'adapter', 'widget', old)
    calls = re.search(r'calls=(\d+) width=1048576', wide)
    if not calls or (int(calls[1]) != 1048577 if old else not 1 <= int(calls[1]) <= 128):
        raise ValueError('Missing width probe result')
    events = {}
    for name in ('oversize', 'passive'):
        event = re.search(name+r' consumed=(true|false) repainted=(true|false) changed=(true|false)', widget)
        expected = [old and name == 'oversize', old and name == 'oversize', old]
        if not event or [x == 'true' for x in event.groups()] != expected:
            raise ValueError(name)
        events[name] = dict(zip(('consumed', 'repainted', 'changed'), expected))
    # The old adapters fail exactly the two incompatible-host probes.
    try:
        host_rejection.main(dest)
    except SystemExit as error:
        if not old or error.code != 1:
            raise
    rejection = json.loads((dest/'host-rejection.json').read_bytes())
    for host in ('moonetui', 'openseek'):
        row = rejection[host]
        if not row['executed'] or row['passed'] == old or (row['exit'] == 0) == old:
            raise ValueError(host)
    return dict(calls=int(calls[1]), events=events, incompatible=rejection)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('previous', type=Path)
    parser.add_argument('current', type=Path)
    parser.add_argument('--out', type=Path, required=True)
    a = parser.parse_args()
    work = ROOT/'work'
    work.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='pair-', dir=work) as scratch:
        results = {}
        for version, source in [('0.3.0', a.previous), (release_version(), a.current)]:
            print('Running', version, '(expected failures)' if version == '0.3.0' else '')
            results[version] = run(source.resolve(), version, Path(scratch)/version)
        results['probes'] = {k: hashlib.sha256(v.encode()).hexdigest()
                             for k, v in [('input', WIDGET), ('width', WIDE)]}
    a.out.parent.mkdir(exist_ok=True, parents=True)
    a.out.write_text(json.dumps(results, indent=2)+'\n', 'utf8', newline='\n')
    print('PASS reproduced old failures and checked both current hosts')
