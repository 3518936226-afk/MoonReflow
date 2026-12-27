"""Make one intentional error at a time in a disposable copy of the evidence."""
import contextlib
import io
import json
from pathlib import Path
import shutil
import tempfile

from audit import audit
from contracts import ROOT
from release_labels import version


PROBES_032 = [
    ('richlog.json', b'"strips": 3', b'"strips": 2'),
    ('edit.json', b'"script":"', b'"script":"wrong'),
    ('build-log.json', b'"chunkBytes": 7', b'"chunkBytes": 8'),
    ('repeat/paint-host.json', b'"calls": 1048577', b'"calls": 1048576'),
    ('release-labels.txt', version().encode(), b'0.3.0'),
    ('paired.json', b'"calls": 38', b'"calls": 39'),
    ('paint-host.json', b'"calls": 1048577', b'"calls": 1048576'),
    ('host-rejection.json', b'"executed": true', b'"executed": false'),
    ('ring.json', b'"rounds": 9', b'"rounds": 8'),
    ('bench-fit/summary.json', b'"resize_ms": ', b'"resize_ms": 99'),
    ('bench-interactive/current-1.json', b'"sha256": "', b'"sha256": "incorrect'),
    ('moonetui/conpty.json', b'> 193 18:06:24', b'> 192 18:06:24'),
    ('moonetui/js.ndjson', b'abcdefghijkl', b'abcdefghijkz'),
    ('mutation.json', b'"status": "killed"', b'"status": "survived"'),
    ('linux-native.txt', b'END-MOONREFLOW code=0', b'END-MOONREFLOW code=9'),
    ('terminal-chromium/report.json', b'"invalidTraceRejected": true', b'"invalidTraceRejected": false')
]


PROBES_040 = [
    ('report.json', b'"frames": 671690', b'"frames": 671689'),
    ('report.json', b'"events": 105000', b'"events": 104999'),
    ('report.json', b'"comparison_cases": 697', b'"comparison_cases": 0'),
    ('report.json', b'"page_errors": 0', b'"page_errors": 1'),
    ('report.json', b'"executed": true', b'"executed": false'),
    ('moonetui/result.json', b'"frames": 13', b'"frames": 12'),
    ('pilot.json', b'"moduleSHA256": "', b'"moduleSHA256": "wrong'),
    ('ci.json', b'"result": "success"', b'"result": "failure"'),
    ('report.json', b'"module_sha256": "', b'"module_sha256": "wrong'),
    ('report.json', b'"id": "selection"', b'"id": "missing"'),
    ('report.json', b'"js": 150', b'"js": 149'),
    ('report.json', b'"readerSHA256": "', b'"readerSHA256": "wrong'),
    ('selection.json', b'"librarySHA256": "', b'"librarySHA256": "wrong'),
    ('selection.json', b'"line": 29', b'"line": 36'),
    ('selection.json', b'Error: [4036]', b'Error: [4033]'),
    ('mutation.json', b'"status": "killed"', b'"status": "survived"'),
    ('selection-mutants.json', b'"status": "killed"', b'"status": "survived"'),
]


def control(folder):
    audit(folder)
    detected = []
    probes = {'0.3.2': PROBES_032, '0.4.0': PROBES_040}[version()]
    for name, before, after in probes:
        path = folder / name
        original = path.read_bytes()
        changed = original.replace(before, after, 1)
        if original == changed:
            raise ValueError('No matching test input in ' + name)
        if name.endswith('.json'):
            json.loads(changed)
        path.write_bytes(changed)
        try:
            with contextlib.redirect_stdout(io.StringIO()):
                audit(folder)
        except ValueError as e:
            if 'Evidence mismatch:' not in str(e):
                raise
            print('REJECT', name, str(e))
            detected.append(dict(path=name, reason=str(e)))
        else:
            raise AssertionError('No rejection for ' + name)
        finally:
            path.write_bytes(original)
    audit(folder)
    return detected


if __name__ == '__main__':
    work = ROOT / 'work'
    work.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='audit-controls-', dir=work) as tmp:
        copy = Path(tmp) / 'records'
        shutil.copytree(ROOT / 'evidence' / version(), copy)
        results = control(copy)
        print('PASS', len(results), 'negative controls')
