"""Inspect a local clone of https://mooncakes.io/git/index at a named snapshot."""
import argparse,json,re,subprocess
from collections import defaultdict
from pathlib import Path

REVISION='b303432a88aae87433e03fcb8309f7daa28d07f7'
TERMS=r'reflow|virtual(?:ized)?.?scroll|word.?wrap|soft.?wrap|scroll.?anchor|incremental.{0,25}(?:layout|wrap|transcript)|terminal.*(?:wrap|scroll|transcript|layout)|增量排版|阅读位置'
NEIGHBORS=set("""moonbit-community/displaytext moonbit-community/unicodewidth
moonbit-community/unicode-segmentation moonbitlang/openseek_tui mizchi/tui
mizchi/vivebox moonbitstack/moonetui wzzc-dev/moui_terminal
Milky2018/moon_cosmic moonbit-community/tui""".split())

def summarize(folder,commit):
    def git(*args,data=None):
        return subprocess.run(['git','--no-optional-locks','-C',folder,*args],
               input=data,capture_output=True,check=True).stdout
    sha=git('rev-parse','--verify',commit+'^{commit}').strip().decode()
    names=git('ls-tree','-r','--name-only',sha).decode().splitlines()
    items={}
    request=''.join(sha+':'+f+'\n' for f in names if f.endswith('.index'))
    buf=git('cat-file','--batch',data=request.encode())
    pos=0
    while pos<len(buf):
        end=buf.index(b'\n',pos)
        n=int(buf[pos:end].split()[-1])
        rows=buf[end+1:end+1+n].splitlines()
        pos=end+n+2
        for line in reversed(rows):
            if not line.strip():continue
            m=json.loads(line)
            if not m.get('yanked'):
                items[m['name']]=m
                break
    reverse=defaultdict(list)
    for name,m in items.items():
        for dep in m.get('deps',{}):reverse[dep].append(name)
    matches=[]
    for name,m in sorted(items.items()):
        hit=re.search(TERMS,name+' '+str(m.get('description','')),re.I)
        if not hit and name not in NEIGHBORS:continue
        matches.append(dict(name=name,version=m['version'],repository=m.get('repository',''),
            keyword=bool(hit),neighbor=name in NEIGHBORS,uses=sorted(reverse[name])))
    return dict(commit=sha,available=len(items),pattern=TERMS,matches=matches)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo',type=Path,required=True)
    p.add_argument('--commit',default=REVISION)
    p.add_argument('--out',type=Path,required=True)
    a=p.parse_args()
    d=summarize(a.repo,a.commit)
    a.out.parent.mkdir(parents=True,exist_ok=True)
    a.out.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n','utf8',newline='\n')
    print(d['commit'],d['available'],len(d['matches']))
    for m in d['matches']:print(m['name'],m['version'],len(m['uses']),m['keyword'])
