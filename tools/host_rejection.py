"""Inject a host width failure into disposable copies of our two adapters."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
from consumer import ROOT


TUI = r'''///|
test "declining a painted span blanks only its own line" {
  let v = @flow.Viewport(width=5, height=2)
  assert_true(v.try_append("ok", style=1))
  assert_true(v.try_append("x\nok", style=2))
  let log = ReflowLog::new(v)
  let w : &@widget.Widget = log
  let size = @geom.Size::new(5, 2)
  assert_eq(w.render_line(0, size).text(), "     ")
  assert_eq(log.fallback_spans(), 1)
  assert_eq(w.render_line(1, size).text(), "ok   ")
  assert_true(v.source(0) == Some("okx"))
}
'''

SEEK = r'''///|
test "an incompatible host never shifts a later span or another row" {
  let v = @flow.Viewport(width=5, height=2)
  assert_true(v.try_append("ok", style=1))
  assert_true(v.try_append("x\nok", style=2))
  let plain = render(v, width=5, height=2)
  let cache = Renderer()
  let rich = RichRenderer()
  for _ in 0..<2 {
    let retained = cache.frame(v, width=5, height=2)
    let colors = rich.frame(v, width=5, height=2, palette=_ => @style.default)
    for screen in [plain, retained, colors] {
      assert_eq(screen.line_at(0).text(), "")
      assert_eq(screen.line_at(1).text(), "ok")
    }
    assert_eq(rich.fallback_spans(), 1)
  }
  assert_true(v.source(0) == Some("okx"))
}
'''


def inject(host, sources, needle, test, target):
    # Only "ok" measures correctly. All other results, even ASCII fallback,
    # disagree by one column. Keep upstream code and the real module unchanged.
    with tempfile.TemporaryDirectory(prefix='width_probe_', dir=sources) as scratch:
        probe = Path(scratch)
        # Use only the ordinary imports. Test-only imports and other
        # settings from the adapters do not apply to this white-box probe.
        imports = (sources/'moon.pkg').read_text('utf8').split('}', 1)[0] + '}\n'
        if not imports.startswith('import {'):
            raise ValueError('unexpected imports')
        (probe/'moon.pkg').write_text(imports, 'utf8', newline='\n')
        count = 0
        names = ['log.mbt'] if host == 'MoonetUI' else ['adapter.mbt', 'persistent.mbt', 'rich.mbt']
        for name in names:
            src = sources/name
            body = src.read_text('utf8')
            count += body.count(needle)
            altered = body.replace(needle, '('+needle+' + (if text == "ok" { 0 } else { 1 }))')
            (probe/src.name).write_text(altered, 'utf8', newline='\n')
        if count != 1:
            raise ValueError((host, 'measurement site count', count))
        (probe/'incompatible_wbtest.mbt').write_text(test, 'utf8', newline='\n')
        run = subprocess.run(['moon', 'test', probe.name, '--target', target, '--frozen'],
                             cwd=sources, capture_output=True, encoding='utf8', timeout=240)
        output = run.stdout + run.stderr
        passed = run.returncode == 0 and 'Total tests: 1, passed: 1, failed: 0.' in output
        print(host, 'PASS' if passed else 'FAIL')
        if not passed:
            print(run.stdout[:720], run.stdout[-48:], run.stderr[:220])
        return dict(passed=passed, target=target, exit=run.returncode,
                    executed='Total tests: 1,' in output,
                    testSHA256=hashlib.sha256(test.encode()).hexdigest())


def main(suite):
    if not suite.is_relative_to((ROOT/'work').resolve()):
        raise ValueError('Use a prepared output under work/')
    tui = suite/'moonetui/adapter'
    seek = suite/'openseek/openseek_tui/tui/reflow'
    if not all(src.resolve().is_relative_to(suite) for src in (seek, tui)):
        raise ValueError('Adapter folders outside the prepared suite')
    records = [inject('MoonetUI', tui, 'value.cells', TUI, 'js'),
               inject('OpenSeek', seek, 'd.width()', SEEK, 'wasm')]
    result = dict(status='PASS' if all(r['passed'] for r in records) else 'FAIL',
                  moonetui=records[0], openseek=records[1])
    (suite/'host-rejection.json').write_text(json.dumps(result, indent=2)+'\n', 'utf8', newline='\n')
    if result['status'] != 'PASS':
        raise SystemExit(1)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('suite', type=Path)
    main(cli.parse_args().suite.resolve())
