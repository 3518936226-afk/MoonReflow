"""Independent transaction/SGR model with dense per-scalar colours.

Uses Python's incremental UTF-8 decoder, regex graphemes, wcwidth and the
existing full-history oracle. No MoonBit tables, SGR parser or snapshots.
"""
import argparse, codecs, collections, hashlib, json, platform, random, re, subprocess
from pathlib import Path
from oracle import ROOT, MONO, NL, CONTROL, u16, width, reference, shrink, regex, wcwidth

SGR = re.compile(r'\x1b\[([0-9;]{0,64})m')
PARTIAL = re.compile(r'\x1b(?:\[[0-9;]{0,64})?\Z')
ESC = '\x1b['


def color(params, previous):
    """Unsupported CSI stays literal. An empty parameter resets the palette."""
    parts = params.split(';')
    fg, bold = previous
    while parts:
        code = int(parts.pop(0) or 0)
        if code == 0:
            fg, bold = -1, False
        elif code in (1, 22):
            bold = code == 1
        elif code == 39:
            fg = -1
        elif 30 <= code <= 37:
            fg = code - 30
        elif 90 <= code <= 97:
            fg = code - 82
        elif code == 38 and len(parts) >= 2 and int(parts[0] or 0) == 5 and parts[1]:
            fg = int(parts[1])
            if fg > 255:
                return None
            del parts[:2]
        else:
            return None
    return fg, bold


DEFAULT = (-1, False)


def split_sgr(text, state, finish):
    match = None if finish else PARTIAL.search(text)
    carry = '' if match is None else match[0]
    body = text[:len(text)-len(carry)]
    output = []
    last = 0
    for m in SGR.finditer(body):
        new = color(m[1], state)
        if new is None:
            continue
        output.append((body[last:m.start()], state))
        last, state = m.end(), new
    output.append((body[last:], state))
    pairs = [(ch, fg + 1 + 512 * bold) for piece, (fg, bold) in output for ch in piece]
    return pairs, DEFAULT if finish else state, carry


def boundaries(text):
    cuts = {0: 0}
    n = 0
    for match in MONO.finditer(text):
        n += u16(match[0])
        cuts[n] = match.end()
    return cuts


class Source:
    def __init__(self, trace):
        self.lines, self.styles = [''], [[]]
        self.cr = False
        self.carry, self.partial = '', b''
        self.offset, self.style = 0, DEFAULT
        self.keep, self.limit = trace['keep'], trace['limit']

    def ingest(self, op, args):
        incoming = bytes(args[0]) if op == 'push' else b''
        data = self.partial + incoming
        base = self.offset - len(self.partial)
        if op != 'push' and self.partial:
            first = self.partial[0]
            need = (2 if first < 224 else 3 if first < 240 else 4) - len(self.partial)
            return ['noop'], ['truncated', base, need]
        try:
            chunk, used = codecs.utf_8_decode(data, 'strict', False)
        except UnicodeDecodeError as e:
            bad = e.end if e.reason == 'invalid continuation byte' else e.start
            return ['noop'], ['invalid', base + bad, 0]
        # CPython can defer ED A0 until a third byte. For any partial
        # scalar with its first continuation present, the remaining bytes
        # may all be 0x80 if any completion is legal (RFC 3629).
        pending = data[used:]
        if len(pending) >= 2:
            total = 3 if pending[0] < 240 else 4
            try:
                (pending + bytes([128]) * (total - len(pending))).decode('utf8')
            except UnicodeDecodeError as e:
                return ['noop'], ['invalid', base + used + e.end, 0]
        if op == 'append':
            chunk = args[0]
        pairs, style, carry = split_sgr(self.carry + chunk, self.style, op == 'finish')
        text = ''.join(ch for ch, _ in pairs)
        normalized = text[1:] if self.cr and text.startswith('\n') else text
        if max(map(u16, NL.split(self.lines[-1] + normalized))) > self.limit:
            return ['noop'], ['limit', self.offset, 0]
        for ch, index in pairs:
            if ch in '\r\n':
                if not (self.cr and ch == '\n'):
                    self.lines.append('')
                    self.styles.append([])
            else:
                self.lines[-1] += ch
                self.styles[-1].append(index)
            self.cr = ch == '\r'
        self.partial = data[used:]
        self.offset += len(incoming)
        self.style, self.carry = style, carry
        return ['append', text], None

    def apply(self, event):
        op, *args = event
        if op in ('push', 'append', 'finish'):
            return self.ingest(op, args)
        if op not in ('edit', 'restyle'):
            return event, None
        if op == 'edit' and self.partial:
            return self.ingest('finish', [])
        i, x, y = args[:3]
        if not max(0, len(self.lines)-self.keep) <= i < len(self.lines) or y < x:
            return ['noop'], False
        src = self.lines[i]
        cuts = boundaries(src)
        if x not in cuts or y not in cuts:
            return ['noop'], False
        a, b = cuts[x], cuts[y]
        if op == 'restyle':
            self.styles[i][a:b] = [args[3]] * (b-a)
            return ['noop'], True
        text, index = args[3:]
        if NL.search(text) or u16(src) - y + x + u16(text) > self.limit:
            return ['noop'], False
        if src[a:b] != text:
            self.lines[i] = src[:a] + text + src[b:]
            self.styles[i][a:b] = [index] * len(text)
            if i == len(self.lines)-1:
                self.cr = False
        return ['edit', i, x, y, text], True

    def retained(self):
        return self.lines[-self.keep:], [s[:] for s in self.styles[-self.keep:]]

def paint(row, src, styles, tab, cols):
    # Derive painted and original positions from the independent graphemes.
    cuts = boundaries(src)
    left, right = cuts[row['start']], cuts[row['end']]
    offset, x, rendered, spans = row['start'], 0, '', []
    inserted = False
    for m in MONO.finditer(src[left:right]):
        ident = styles[left + m.start()]
        g = m[0]
        before = u16(rendered)
        if g == '\t':
            cells = min(cols - x, tab - x % tab)
            glyph, synthetic = ' ' * cells, True
        elif CONTROL.fullmatch(g) or width(g) > cols:
            cells, glyph, synthetic = 1, '?', True
        else:
            cells, glyph, synthetic = width(g), g, False
        if (inserted or synthetic) and rendered and MONO.fullmatch(rendered[-1] + glyph[0]):
            rendered += '\u200b'
        inserted = synthetic
        if not spans or spans[-1]['style'] != ident:
            spans.append(dict(style=ident, start=offset, textStart=before, column=x))
        x += cells
        offset += u16(g)
        rendered += glyph
        spans[-1].update(end=offset, textEnd=u16(rendered), columns=x-spans[-1]['column'])
    if rendered != row['text'] or x != row['columns']:
        raise AssertionError(('inconsistent independent grid', src, row, rendered, x))
    return {**row, 'spans': spans}


def expected(trace):
    plain, states = [], []
    model = Source(trace)
    w = trace['width']
    for event in trace['events']:
        mapped, ret = model.apply(event)
        if event[0] == 'resize':
            w = event[1]
        plain.append(mapped)
        states.append((model.retained(), model.offset, w, ret))
    frames = reference({**trace, 'events': plain})
    for frame, state, event in zip(frames, states, trace['events']):
        (lines, styles), pos, w, ret = state
        if event[0] in ('push', 'append', 'finish', 'edit', 'restyle'):
            frame['ret'] = ret
        rows = []
        for row in frame['rows']:
            i = row['line'] - frame['first']
            rows.append(paint(row, lines[i], styles[i], trace['tab'], w))
        frame.update(rows=rows, replay=True, bytes=pos, src=lines)
    return frames


# An explicit overlap profile. Include split selectors, lone marks, tabs,
# unknown controls, CRLF with an intervening SGR, controls exceeding the cap,
# and styles changing between two scalars of a single cluster.
WORDS = ['a', '中', 'e', ' ', 'abc', '📎', '👩🏽\u200d💻', 'e\u0301', '\u0301',
         '\x00', '\t', '\x1b', '✈️', '\u200b', '👋', 'x123', '\u202e', '\u2066',
         '\x1b\u0301', '\t\u0301', '👨\u200d👩\u200d👧', '🇨🇳', '⭐']
PACKETS = WORDS + ['\r', '\n', '\r\n', 'a\nb\n', '\r\x1b[32m\n', '\x1b[', '\x1b[38;5;',
                   '31m', 'm', 'e\x1b[33m\u0301', '✈\x1b[1m️', '\x1b[2J',
                   '\n\x1b[32mOK\r\n\x1b[0m', ESC + '1;'*31 + '31m',
                   ESC + '1;'*31 + '31;m', 'A'*70 + '\n']
PARAMS = ['0','1','22','39','1;0;38;5;255','38;5;0','38;5;123','90','97','31',
          '32','33','34','35','36','37','39;1','1;4m','22;31','1;;91','',
          '1;38;5;256','38;5;','38;2;0;1;2',';;;;','38;05;0003']
IDS = [0, -1, 1, 2, 3, 514, 721, 768, -2147483648, 2147483647]


def generate(rng, steps):
    pick = rng.choice
    trace = dict(width=rng.randint(1, 12), height=rng.randint(1, 8), cache=pick([1, 2, 4, 10]),
                 tab=pick([1, 3, 4, 8, 12]), keep=pick([1, 2, 3, 5, 9]),
                 limit=pick([8, 16, 36, 64, 128, 256]), events=[])
    model = Source(trace)
    events = trace['events']
    while len(events) < steps:
        first = max(0, len(model.lines) - trace['keep'])
        i = rng.randrange(first, len(model.lines))
        cuts = list(boundaries(model.lines[i]))
        a, b = sorted((pick(cuts), pick(cuts)))
        if rng.random() < .17:
            b += 1
        if rng.random() < .06:
            i = max(0,first-1)
        n = rng.randrange(100)
        if model.partial and rng.random() < .55:
            # Let a stream that rejected the previous chunk recover instead
            # of spending the rest of the trace on one truncated scalar.
            prefix = model.partial
            size = 2 if prefix[0] < 224 else 3 if prefix[0] < 240 else 4
            fill = 160 if prefix == bytes([224]) else 144 if prefix == bytes([240]) else 128
            default = bytes([fill]) + bytes([128]) * (size - len(prefix) - 1)
            tail = next((ch.encode()[len(prefix):] for word in WORDS for ch in word
                         if ch.encode().startswith(prefix)), default)
            batch = [['push', list(tail + b'\n')]]
        elif n < 47:
            if n < 22:
                text = ESC + pick(PARAMS) + 'm' + pick(PACKETS) + pick(WORDS)
            else:
                text = ''.join(rng.choices(PACKETS, k=rng.randint(1, 3)))
            if n % 4 == 0:
                batch = [['append', text]]
            else:
                data = text.encode()
                if n in (1, 29):
                    data += pick([b'\xff', b'\xe4\x80\xff', b'\xed\xa0', b'\xf0\x9f'])
                indices = [0, *sorted(rng.choices(range(len(data)+1), k=n % 3)), len(data)]
                batch = [['push', list(data[x:y])] for x,y in zip(indices, indices[1:])]
        elif n < 53:
            batch = [['finish']]
        elif n < 62:
            batch = [['edit', i, a, b, pick(WORDS + ['', '\n']), pick(IDS)]]
        elif n < 72:
            batch = [['restyle', i, a, b, pick(IDS)]]
        elif n < 79:
            batch = [['resize', rng.randint(1, 15), rng.randint(1, 8)]]
        elif n < 83:
            batch = [['scroll', pick([-9, -1, 1, 3])]]
        elif n < 89:
            batch = [['pin', i, a, rng.randint(0, 8)]]
        elif n < 91:
            batch = [['follow']]
        elif n < 93:
            batch = [['seek', rng.randint(0, 9)]]
        elif n < 96:
            batch = [['slice', pick([1, 2, 3, 5, 9, 50])]]
        elif n < 99:
            batch = [['hit', rng.randrange(4), rng.randrange(8)]]
        else:
            batch = [['reset']]
        for e in batch:
            model.apply(e)
            events.append(e)
    trace['events'] = events[:steps]
    return trace

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--seed', type=int, default=20261219)
    ap.add_argument('--cases', type=int, default=1000)
    ap.add_argument('--steps', type=int, default=105)
    ap.add_argument('--out', type=Path, required=True)
    ap.add_argument('--replay', type=Path)
    ap.add_argument('--kit', type=Path)
    a = ap.parse_args()
    if a.steps < 1 or a.cases < 1:
        ap.error('positive counts required')
    rng = random.Random(a.seed)
    counts, features = collections.Counter(), collections.Counter()
    digest = hashlib.sha256()
    report = dict(status='PASS', seed=a.seed, steps=a.steps, cases=0, events=0,
                  python=platform.python_version(), regex=regex.__version__, wcwidth=wcwidth.__version__)
    command = ['node', ROOT/'tools/style_probe.mjs']
    if a.kit:
        command.append(a.kit)
        report['moduleSHA256'] = hashlib.sha256(a.kit.read_bytes()).hexdigest()
    proc = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, encoding='utf8')

    def compare(t, collect=False):
        proc.stdin.write(json.dumps(t, separators=(',', ':')) + '\n')
        proc.stdin.flush()
        frames = expected(t)
        got = json.loads(proc.stdout.readline())
        if not isinstance(got, list):
            return dict(step=max(0, len(frames)-1), category='engine', expected='frames', actual=got)
        if len(frames) != len(got):
            raise RuntimeError('transport length mismatch')
        for i, (left, right) in enumerate(zip(frames, got)):
            if collect:
                op = t['events'][i][0]
                features['evictedFrames'] += left['evicted']
                features['pinnedFrames'] += left['anchor'] is not None
                if op in ('edit','restyle') and left['ret'] is True:
                    features[op+'Accepted'] += 1
                if isinstance(left['ret'], list):
                    features[left['ret'][0]] += 1
                if any(len(r['spans']) > 1 for r in left['rows']):
                    features['multicolorFrames'] += 1
                if any(r['substituted'] and '\u200b' in r['text'] for r in left['rows']):
                    features['substitutedWithZWSP'] += 1
            if left != right:
                key = next((k for k in left if left[k] != right.get(k)), 'shape')
                if key == 'rows' and len(left[key]) == len(right[key]):
                    key += '.' + next((k for r,s in zip(left[key],right[key]) for k in r if r[k]!=s.get(k)), 'shape')
                return dict(step=i, category=key, expected=left, actual=right)
        return None

    try:
        for i in range(1 if a.replay else a.cases):
            t = json.loads(a.replay.read_bytes())['reduced']['trace'] if a.replay else generate(rng, a.steps)
            counts.update(e[0] for e in t['events'])
            digest.update(json.dumps(t,sort_keys=True,separators=(',', ':')).encode('ascii'))
            bad = compare(t, True)
            if bad:
                reduced = shrink(t, bad, compare)
                reduced['diff'] = compare(reduced['trace'])
                report.update(status='FAIL',case=i,original=t,diff=bad,reduced=reduced)
                break
            report['cases'] += 1
            report['events'] += len(t['events'])
    finally:
        proc.stdin.close()
        if proc.wait(timeout=20):
            raise RuntimeError('Node transport terminated')
    report.update(distribution=dict(counts), coverage=dict(features), corpusSHA256=digest.hexdigest())
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text(json.dumps(report, indent=2)+'\n', 'utf8', newline='\n')
    print(report['status'],report['cases'],'traces',report['events'],'styled frames',digest.hexdigest()[:16])
    if report['status'] != 'PASS':
        print(json.dumps(report['reduced'])[:1600])
        raise SystemExit(1)


if __name__ == '__main__':
    main()
