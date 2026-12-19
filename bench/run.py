"""Alternating, checked release builds. No downloads or Git history required."""
import argparse, hashlib, json, os, statistics, subprocess, tempfile, zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BASE="fe9f14ea7ba84a2be484bfc0ecfd1bb51eb542c8"
ARCHIVE_SHA="4a63f2866764b9c00502bc844c8b4bfb8a69fe5849e04fe3f272e2879b96946b"
TARGET=Path('_build/js/release/build/bridge/bridge.js')

def build(base):
    subprocess.run(['moon','build','bridge','--target','js','--release','--frozen','-d'],cwd=base,check=True)
    p=base/TARGET
    if not p.is_file():raise RuntimeError("No JS module")
    return p

def run(out,quick,revision):
    source=ROOT/'bench/baseline/fe9f14e.zip'
    if hashlib.sha256(source.read_bytes()).hexdigest()!=ARCHIVE_SHA:raise ValueError("baseline differs")
    work=ROOT/'work';work.mkdir(exist_ok=True)
    ref=Path(tempfile.mkdtemp(dir=work,prefix="scale-"))
    with zipfile.ZipFile(source) as z:
        for name in z.namelist():
            if not (ref/name).resolve().is_relative_to(ref):raise ValueError(name)
        z.extractall(ref)
    builds={'base':build(ref),'current':build(ROOT)}
    out.mkdir(exist_ok=True,parents=True)
    raw={k:[] for k in builds}
    def profile(mode,key,num):
        dest=out/f'{mode}-{key}-{num}.json'
        cmd=['node','--expose-gc',str(ROOT/'bench/scale.mjs'),mode,str(dest),str(builds[key]),BASE if key=='base' else revision]
        subprocess.run(cmd,cwd=ROOT,check=True)
        r=json.loads(dest.read_bytes())
        if r['status']!='PASS':raise AssertionError(dest.name)
        return r
    for k in range(1 if quick else 5):
        for key in (['base','current'] if k%2==0 else ['current','base']):
            raw[key].append(profile('long',key,k+1))
    def median(v):return round(statistics.median(v),4)
    data={'baseline':BASE,'revision':revision,'runs':len(raw['base']),'lines':{},'scale':{}}
    for group in ['ascii','mixed']:
        signatures={r['line'][group]['frames_sha256'] for batch in raw.values() for r in batch}
        if len(signatures)!=1:raise AssertionError("Optimized and reference frames differ")
        g=data['lines'][group]={'frames_sha256':signatures.pop()}
        for key,batch in raw.items():
            records=[r['line'][group] for r in batch]
            g[key]={
              'first_ms':median([x['first_ms'] for x in records]),
              'first_resize_ms':median([x['initial_resizes_ms'][0] for x in records]),
              'resize_p50_ms':median([x['resize']['p50_ms'] for x in records]),
              'resize_p95_ms':median([x['resize']['p95_ms'] for x in records]),
              'append_p50_ms':median([x['append']['p50_ms'] for x in records]),
              'first_heap_bytes':median([x['first_frame_memory']['heapUsed'] for x in records]),
              'steady_heap_bytes':median([x['memory']['heapUsed'] for x in records]),
              'peak_rss_KiB':median([x['memory']['maxRSS_KiB'] for x in records]),
            }
    for name in (['small'] if quick else ['small','medium','million','retention']):
        batch=[profile(name,'current',i+1) for i in range(1 if quick else 3)]
        if name=='retention':
            data['scale'][name]={k:median([x[k]['heapUsed'] for x in batch]) for k in ('atPeak','after')}
            continue
        row=data['scale'][name]={k:median([x[k] for x in batch]) for k in
          ['lines','units','ingest_ms','generation_ms','wall_to_frame_ms','first_frame_ms','index_ms','physicalRows']}
        row['ingest_Munits_s']=round(row['units']/row['ingest_ms']/1000,3)
        row['cold_stats']=batch[0]['coldStats']
        for k in ('pin_and_frame','resize_and_frame','same_frame','seek_and_frame'):
            row[k]={q:median([x[k][q] for x in batch]) for q in ['p50_ms','p95_ms']}
        row['indexed_peak_KiB']=median([x['indexed']['maxRSS_KiB'] for x in batch])
        row['retained_heap_bytes']=median([x['retained']['heapUsed'] for x in batch])
        row['indexed_heap_bytes']=median([x['indexed']['heapUsed'] for x in batch])
    data.update(status='PASS',profile='quick' if quick else 'full')
    (out/'summary.json').write_text(json.dumps(data,indent=2)+'\n','utf-8',newline='\n')
    print('PASS',out)
if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--out',type=Path,default=ROOT/'work/bench')
    ap.add_argument('--revision',default='working-tree')
    ap.add_argument('--quick',action='store_true')
    args=ap.parse_args()
    run(args.out.resolve(),args.quick,args.revision)
