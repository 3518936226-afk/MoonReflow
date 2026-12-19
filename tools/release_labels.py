"""Make version labels agree with moon.mod before accepting a distribution."""
import argparse
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
MARK = '<!--version-->'


def version():
    found = re.findall(r'^version\s*=\s*"(\d+\.\d+\.\d+)"', (ROOT/'moon.mod').read_text('utf8'), re.M)
    if len(found) != 1:
        raise ValueError('Expected one numeric release version in moon.mod')
    return found[0]


def stamp(template):
    if template.count(MARK) != 1:
        raise ValueError('Missing or duplicate release label')
    return template.replace(MARK, version())


def check(kit, colors, replay):
    v = version()
    labels = {'MoonReflow.html': f'MoonReflow<span>{v}</span>',
              'lib/index.mjs': f'/*! MoonReflow {v}\n'}
    if colors:
        labels['ColorLogs.html'] = f'MoonReflow &nbsp; / &nbsp; {v}</b>'
    if replay:
        labels['TerminalReplay.html'] = f'<footer><span>MoonReflow {v}</span>'
    bad = []
    for path, label in labels.items():
        text = (kit / path).read_text('utf8')
        if MARK in text or text.count(label) != 1:
            bad.append(path)
    for option, expected in [('--help', 'MoonReflow '+v+' · UTF-8 transcript viewer'), ('--version', v)]:
        output = subprocess.run(['node', kit/'moonreflow.mjs', option], check=True,
                                capture_output=True, encoding='utf8', timeout=30).stdout.splitlines()
        if not output or output[0] != expected:
            bad.append(option)
    if bad:
        raise ValueError('Expected '+v+' in '+', '.join(bad))
    print('PASS', v, *labels, '--help --version')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('kit', type=Path)
    ap.add_argument('--colors', action='store_true')
    ap.add_argument('--replay', action='store_true')
    args = ap.parse_args()
    check(args.kit, args.colors, args.replay)
