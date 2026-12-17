"""Wasm comparison using the upstream OpenSeek Doc and Surface code."""
import argparse,json,statistics,math,sys,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from openseek import assemble,pin,ref

def run(out,repeats=3):
    work=ROOT/'work'; work.mkdir(exist_ok=True)
    temp=Path(tempfile.mkdtemp(prefix='openseek-bench-',dir=work))
    base=assemble(temp/'members',ref/'sources.zip',ROOT)
    folder=base/'tui/compare'; folder.mkdir()
    for f in (ROOT/'bench/openseek').glob('*.in'):
        (folder/f.stem).write_bytes(f.read_bytes())
    groups={}
    keys=['all','boundedTail','direct','cached','manualAppend','linesRebuilt']
    for trial in range(repeats):
        run=subprocess.run(['moon','run','tui/compare','--target','wasm','--release','--frozen'],
                           cwd=base,encoding='utf-8',stdout=subprocess.PIPE,stderr=subprocess.PIPE)
        if run.returncode:
            print(run.stderr[:4200],run.stdout[-1000:]);raise SystemExit(run.returncode)
        samples=0
        for line in run.stdout.splitlines():
            if not line.startswith("MR "):continue
            parts=line.split()
            if len(parts)!=10:raise AssertionError(line)
            _,mode,n,w,*values=parts
            item=groups.setdefault(mode+n,{'mode':mode,'sourceLines':int(n),'samples':[]})
            rows=item['samples']
            sample=dict(zip(keys,map(float,values)))
            if mode=='resize':del sample['manualAppend']
            rows.append(dict(trial=trial,width=int(w),**sample));samples+=1
        if samples!=100:raise AssertionError((samples,run.stdout[-500:]))
    if len(groups)!=4:raise AssertionError('Incomplete results')
    for k,item in groups.items():
        item['summary']={}
        for key in keys:
            if key not in item['samples'][0]:continue
            data=sorted(r[key] for r in item['samples'])
            if len(data)!=25*repeats or not all(math.isfinite(x) and x>=0 for x in data):
                raise ValueError(key)
            item['summary'][key]={'p50':round(statistics.median(data),4),'p95':round(data[math.ceil(.95*len(data))-1],4)}
        print(k,{q:r['p50'] for q,r in item['summary'].items()})
    result={'status':'PASS','hostCommit':pin['commit'],'target':'wasm release','height':24,
        'timer':'@bench.monotonic_clock_end','unit':'microseconds except linesRebuilt',
        'processes':repeats,'checkedFrames':repeats*4*30,'measuredFrames':repeats*4*25,'groups':groups}
    out.parent.mkdir(exist_ok=True,parents=True)
    out.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8',newline='\n')

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'work/host.json')
    p.add_argument('--repeats',type=int,choices=range(1,21),default=3)
    a=p.parse_args()
    run(a.out,a.repeats)
