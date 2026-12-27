"""Single-edit, non-equivalent, hand-selected mutants in a private fresh copy.

Only a real failing test following compilation is a kill. A compile error,
timeout or missing witness fails this job. The checkout is never edited.
"""
import argparse,hashlib,json,re,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
MUTANTS=[
 ('M01','store.mbt','self.cr && text[0].to_int() == 10','self.cr && text[0].to_int() == 13','split CRLF'),
 ('M02','store.mbt','if n == cap {','if n > cap {','one extra source unit admitted'),
 ('M03','layout.mbt','self.before + n > self.policy.width','self.before + n >= self.policy.width','exact fit wraps early'),
 ('M04','layout.mbt','self.widths[self.widths.length() - 1] = self.before\n','self.widths[self.widths.length() - 1] = self.before + 1\n','provisional cluster leaks one column'),
 ('M05','layout.mbt','(p.tab - col % p.tab).min(p.width - col)','(p.tab - col % p.tab).min(p.width)','tab crosses right margin'),
 ('M06','navigation.mbt','a.at.min(self.height - 1)','a.at.min(self.height)','height clamps one row too late'),
 ('M07','navigation.mbt','d.next = -1','d.next = self.first_line()','prematurely ready empty prefix'),
 ('M08','edit.mbt','self.store.cr = false','self.store.cr = true','collapse a newline across an edit'),
 ('M09','edit.mbt','d.invalidate(line)','d.invalidate(line + 1)','discard the wrong prior proof'),
 ('M10','cells/scanner.mbt','incb == 1 && self.indic == 2','incb == 1 && self.indic == 0','lose Indic linker context'),
 ('M11','cells/scanner.mbt','ep && self.pict == 2','ep && self.pict == 1','break an emoji ZWJ sequence'),
 ('M12','cells/scanner.mbt','!(g == 6 && self.ri_odd)','!(g == 6 && !self.ri_odd)','wrong flag parity'),
 ('M13','stream/decode.mbt','lo = 144','lo = 145','reject first valid supplementary range'),
 ('M14','stream/decode.mbt','hi = 159','hi = 158','reject the last valid pre-surrogate page'),
 ('M15','hit.mbt','x <= col && col < x + n','x <= col && col <= x + n','right boundary goes to previous cell'),
 ('M16','patch.mbt','let delta = i - j','let delta = j - i','reverse scroll translation'),
 ('M17','projection.mbt','slot.index.size >= n','slot.index.size > n','thrash on equal hot lines'),
 ('M18','rank.mbt','cells + 2 * (k - 1)','cells + (k - 1)','ignore slack due to wide clusters'),
 ('M19','rank.mbt','((-code >> 11) - 1) / (k - 1)','(-code >> 11) / (k - 1)','incorrect upper endpoint'),
 ('M20','find.mbt','max_lines.min(self.last_line() - from + 1)','(max_lines - 1).min(self.last_line() - from + 1)','skip the final line of the search budget'),
 ('M21','layout.mbt','separate = !pair.push(right)','separate = pair.push(right)','lose the break beside a synthetic glyph'),
 ('M22','edit.mbt','edited_pin(next, offset)','edited_pin(next, offset.min(start))','suffix pin wrongly clamped to start of edit'),
 ('M23','slice.mbt','!self.slicing && self.next == last','self.next == last','allow implicit full scans on pending tails'),
 ('M24','styles.mbt','bands[lo].end <= pos','bands[lo].end < pos','source run leaks one cluster'),
 ('M25','styles.mbt','if separate {','if !separate {','misplace a zero-width display separator'),
 ('M26','ansi/parser.mbt','code - 82','code - 81','shift the bright palette'),
 ('M27','ansi/parser.mbt','val > 255','val > 256','admit palette index 256'),
 ('M28','rank.mbt','(cells - 1) % w + k <= w','(cells - 1) % w + k <= w + 1','certify a row without its last wide-cell slack'),
 ('M29','rank.mbt','self.put(self.next, next)','self.put(self.next, if next == code { next } else { code })','retain stale height after reflow'),
 ('M30','slice.mbt','length >= 256 && printable_ascii(part)','length > 256 && printable_ascii(part)','miss the small plain-run threshold'),
 ('M31','slice.mbt','c.id == line && c.index.project(self.policy)','c.id != line && c.index.project(self.policy)','reuse the wrong projected source in a direct-mapped cache'),
 ('M32','viewport.mbt','!cursor.accept(run.text, cap)','!cursor.accept(run.text, cap + 1)','let a multi-run packet exceed its limit'),
 ('M33','ansi/reader.mbt','let next = self.parser.snapshot()','let next = if chunk is Some(_) { self.parser } else { self.parser.snapshot() }','leak speculative SGR state across a rejection'),
 ('M34','ansi/reader.mbt','let decoder = self.decoder.copy()','let decoder = self.decoder','count accepted UTF-8 bytes before source admission'),
 ('M35','stream/decode.mbt','lo: self.lo,','lo: 128,','drop a restricted continuation range on copy'),
 ('M36','styles.mbt','self.generation += 1L','self.generation += 0L','stale widget after style changes'),
 ('M37','paint_host.mbt','if width == columns {','if width >= columns {','accept a host span wider than the painted row'),
 ('M38','paint_host.mbt','left: max_probes,','left: max_probes.max(256),','ignore a small explicit host budget'),
 ('M39','paint_host.mbt','last_break.0 > 0','last_break.0 > len','lose the prefix before a giant last cluster'),
 ('M40','navigation.mbt','at < 0 {\n    return false','at < 0 {\n    self.evicted = false\n    return false','clear eviction on a rejected pin'),
]
SELECTION_MUTANTS = [
 ('S01','selection.mbt','if i > end {','if i >= end {','lose the inclusive end at a cluster boundary'),
 ('S02','selection.mbt','a.offset <= self.store.length(a.line)','a.offset < self.store.length(a.line)','reject the empty end-of-line position'),
 ('S03','selection.mbt','if i <= start {','if i < start {','include the cluster before the first hit'),
]

def run_tests(base,log):
    with log.open('wb') as output:
        proc=subprocess.run(['moon','test','--target','js','--frozen','-d'],cwd=base,stdout=output,stderr=subprocess.STDOUT,timeout=140)
    text=log.read_text('utf8',errors='replace')
    summary=re.search(r'Total tests: (\d+), passed: (\d+), failed: (\d+)',text)
    cases=re.findall(r'\] test ([\w/.-]+\.mbt:\d+) \("([^"\r\n]*)"\) failed:',text)
    tests,passed,failed=map(int,summary.groups()) if summary else (0,0,0)
    if proc.returncode==0 and tests==passed and passed and failed==0:
        status='passed'
    elif proc.returncode!=0 and failed>0 and cases:
        status='killed'
    else:status='tool_error'
    return dict(status=status,total=tests,failed=failed,witnesses=[dict(location=f,name=t) for f,t in cases[:3]])

def campaign(dest,mutants=MUTANTS):
    work=ROOT/'work'
    work.mkdir(exist_ok=True)
    tmp=Path(tempfile.mkdtemp(prefix='mutations-',dir=work))
    base=tmp/'module'
    digest=hashlib.sha256()
    for folder in (ROOT,ROOT/'cells',ROOT/'stream',ROOT/'bridge',ROOT/'ansi'):
        for f in sorted(folder.iterdir()):
            if f.suffix!='.mbt' and f.name not in ('moon.mod','moon.pkg'):continue
            rel=f.relative_to(ROOT)
            target=base/rel
            target.parent.mkdir(parents=True,exist_ok=True)
            data=f.read_bytes().replace(b'\r\n',b'\n')
            digest.update(rel.as_posix().encode('utf8')+b'\0'+data+b'\0')
            target.write_bytes(data)
    control=run_tests(base,tmp/'control.log')
    if control['status']!='passed':raise RuntimeError(('original failed',control,tmp))
    report={'type':'synthetic hand-selected faults','backend':'js','sources':digest.hexdigest(),'control':control,'mutants':[]}
    for name,file,old,new,why in mutants:
        p=base/file
        text=p.read_text('utf8')
        if text.count(old)!=1:raise AssertionError((name,'unique target required'))
        p.write_text(text.replace(old,new),'utf8',newline='\n')
        try:
            result=run_tests(base,tmp/(name+'.log'))
            if result['status']=='passed':result['status']='survived'
        finally:p.write_text(text,'utf8',newline='\n')
        report['mutants'].append(dict(id=name,file=file,original=old,replacement=new,intent=why,**result))
        print(name,result['status'],result['failed'],flush=True)
    report['restored']=run_tests(base,tmp/'restored.log')
    report['killed']=sum(q['status']=='killed' for q in report['mutants'])
    ok=report['killed']==len(mutants) and report['restored']==control
    report['status']='PASS' if ok else 'FAIL'
    dest.parent.mkdir(parents=True,exist_ok=True)
    dest.write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n','utf8',newline='\n')
    print(report['status'],report['killed'],'/',len(mutants),'raw logs:',tmp)
    if not ok:raise SystemExit(1)
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'work/mutations.json')
    p.add_argument('--selection',action='store_true',help='run only the source-selection fault cases')
    args=p.parse_args()
    campaign(args.out, SELECTION_MUTANTS if args.selection else MUTANTS)
