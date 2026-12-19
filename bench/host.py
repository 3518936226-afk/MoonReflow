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
    color_keys=['fresh','retained','linesRebuilt']
    keys=['all','boundedTail','direct','cached','manualAppend','linesRebuilt']
    for trial in range(repeats):
        run=subprocess.run(['moon','run','tui/compare','--target','wasm','--release','--frozen'],
                           cwd=base,encoding='utf-8',stdout=subprocess.PIPE,stderr=subprocess.PIPE)
        if run.returncode:
            print(run.stderr[:4200],run.stdout[-1000:]);raise SystemExit(run.returncode)
        samples=0
        for line in run.stdout.splitlines():
            if not line.startswith(("MR ","MRR ")):continue
            prefix,mode,n,w,*values=line.split()
            metrics=color_keys if prefix=='MRR' else keys
            if len(values)!=len(metrics):raise AssertionError(line)
            key=('colored-' if prefix=='MRR' else '')+mode+n
            item=groups.setdefault(key,{'mode':mode,'sourceLines':int(n),'samples':[]})
            rows=item['samples']
            sample=dict(zip(metrics,map(float,values)))
            if prefix=='MR' and mode=='resize':del sample['manualAppend']
            rows.append(dict(trial=trial,width=int(w),**sample));samples+=1
        if samples!=225:raise AssertionError((samples,run.stdout[-500:]))
    if len(groups)!=9:raise AssertionError('Incomplete results')
    for k,item in groups.items():
        item['summary']={}
        for key in (color_keys if k.startswith('colored-') else keys):
            if key not in item['samples'][0]:continue
            data=sorted(r[key] for r in item['samples'])
            if len(data)!=25*repeats or not all(math.isfinite(x) and x>=0 for x in data):
                raise ValueError(key)
            item['summary'][key]={'p50':round(statistics.median(data),4),'p95':round(data[math.ceil(.95*len(data))-1],4)}
        print(k,{q:r['p50'] for q,r in item['summary'].items()})
    result={'status':'PASS','hostCommit':pin['commit'],'target':'wasm release','height':24,
        'timer':'@bench.monotonic_clock_end','unit':'microseconds except linesRebuilt',
        'processes':repeats,'checkedFrames':repeats*9*30,'measuredFrames':repeats*9*25,
        'warmupPerProcessPerScenario':5,'coloredComparison':'independent viewports, fresh and retained renderer, equal OpenSeek Line and spans','groups':groups}
    out.parent.mkdir(exist_ok=True,parents=True)
    out.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8',newline='\n')

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'work/host.json')
    p.add_argument('--repeats',type=int,choices=range(1,21),default=3)
    a=p.parse_args()
    run(a.out,a.repeats)
