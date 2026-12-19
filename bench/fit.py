"""Verify width-change fit certificates against the previous full rebuild."""
import argparse,hashlib,json,statistics,subprocess,tempfile,zipfile
from pathlib import Path
from run import build,ROOT
from previous import previous,VERSION
BASE="dfb8d189c002351f671c2d5833607996ae44eedb"
SHA="6644c5520c98f6010c298394624bc3a493ca20170d51607208ddd709b88f6443"

def main(out,revision,quick):
    data=ROOT/'bench/baseline/dfb8d18.zip'
    if hashlib.sha256(data.read_bytes()).hexdigest()!=SHA:raise ValueError("baseline differs")
    work=ROOT/'work';work.mkdir(exist_ok=True)
    ref=Path(tempfile.mkdtemp(dir=work,prefix='fit-'))
    with zipfile.ZipFile(data) as z:
        for name in z.namelist():
            if not (ref/name).resolve().is_relative_to(ref):raise ValueError(name)
        z.extractall(ref)
    builds={'base':build(ref),'previous':build(previous()),'current':build(ROOT)}
    out.mkdir(parents=True,exist_ok=True)
    raw={k:[] for k in builds}
    for i in range(1 if quick else 3):
        order=list(builds)
        for key in order[i:]+order[:i]:
            path=out/f'{key}-{i+1}.json'
            cmd=['node',ROOT/'bench/index.mjs',builds[key],path,'25000' if quick else '1000000']
            subprocess.run(cmd,check=True,cwd=ROOT)
            raw[key].append(json.loads(path.read_bytes()))
    result={'status':'PASS','profile':'quick' if quick else 'full','base':BASE,'previous':VERSION,'current':revision,'profiles':{}}
    for i,mode in enumerate(['flat','sparse','wrapped','churn','tabs','boundary']):
        sig={r['profiles'][i]['sha256'] for seq in raw.values() for r in seq}
        if len(sig)!=1:raise AssertionError('Frame mismatch')
        section=result['profiles'][mode]={'sha256':sig.pop()}
        for key,seq in raw.items():
            first=[r['profiles'][i]['actions'][0] for r in seq]
            warm=[v for r in seq for v in r['profiles'][i]['actions'][1:]]
            def median(batch,k):return statistics.median([a[k] for a in batch])
            section[key]=dict(lines=seq[0]['profiles'][i]['lines'],
                cold_ms=median(first,'directory_ms'),resize_ms=median(warm,'directory_ms'),
                resize_p95_ms=sorted(r['directory_ms'] for r in warm)[(95*len(warm)-1)//100],
                builds_with_frame=median(warm,'builds_with_frame'),units_with_frame=median(warm,'units_with_frame'))
        print(mode,section)
    (out/'summary.json').write_text(json.dumps(result,indent=2)+'\n','utf8',newline='\n')

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'work/fit')
    p.add_argument('--revision',default='working-tree')
    p.add_argument('--quick',action='store_true')
    args=p.parse_args()
    main(args.out.resolve(),args.revision,args.quick)
