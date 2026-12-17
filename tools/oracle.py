"""Independent full-history terminal model. Never imports a MoonBit table or implementation."""
import argparse, collections, json, random, subprocess, sys, hashlib, platform, math
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'work/py'))
import regex, wcwidth
from functools import lru_cache

MONO=regex.compile(r"\X")
NL=regex.compile(r"\r\n?|\n")
CONTROL=regex.compile(r'[\p{Bidi_Control}\x00-\x1f\x7f-\x9f\u2028\u2029]')
# Deliberately bounded vocabulary for the comparison. Mixed-width policy:
# grapheme segmentation comes from regex, widths from wcwidth. Variation selectors
# and flag pairs may arrive after a frame has already been displayed.
ATOMS=["a","b","abc"," ","1234","moon.bit","(é)","ê","e\u0301","a\u0301\u0327","✅","台阶",
       "好","你","平假名","中！","🏠","🍎","👍🏽","👩🏽‍💻","👨‍👩‍👧‍👦","🇨🇳","🇯🇵",
       "✈️","❤️","🏳️‍🌈","ＡＢ","…","ß","→","-","\0","X\tz","\t","\x1b[31m","\u202e","\x9b",
       "\u061c","\u200f","\r","\n","\r\n","\n\n","\u200b"]
def u16(s):return len(s.encode("utf-16-le"))//2
@lru_cache(maxsize=8192)
def width(s):
    # wcwidth 0.9.6 assigns two cells to a lone regional indicator.
    # Our explicitly selected profile has one for a single RI and two for a flag.
    if regex.fullmatch(r'\p{Regional_Indicator}',s):return 1
    return wcwidth.wcswidth(s)
@lru_cache(maxsize=4096)
def hard(line,text,w,tab):
    rows=[]
    buf="";used=0;start=0;offset=0;loss=False
    for match in MONO.finditer(text):
        unit=match.group()
        if unit=="\t":
            col=used%w
            s=" "*min(w-col,tab-col%tab)
            n=len(s);changed=False
        else:
            changed=CONTROL.fullmatch(unit) is not None
            n=width(unit) if not changed else 1
            if n<0:raise AssertionError(("out of domain",unit))
            if n>w:changed=True;n=1
            s="?" if changed else unit
        if used+n>w:
            rows.append(dict(line=line,start=start,end=offset,columns=used,text=buf,substituted=loss))
            start=offset;buf="";used=0;loss=False
        used+=n;buf+=s;offset+=u16(unit);loss|=changed
    rows.append(dict(line=line,start=start,end=offset,columns=used,text=buf,substituted=loss))
    return rows

def reference(trace):
    w,h,tab,keep=(trace[k] for k in ('width','height','tab','keep'))
    anchor=None;gone=False;lines=[""];pending=False
    out=[]
    for op,*args in trace["events"]:
        ret=None
        if op in ('append','bounded'):
            chunk=args[0]
            s=chunk[1:] if pending and chunk.startswith('\n') else chunk
            tail=NL.split(lines[-1]+s)
            if op=='bounded':ret=max(map(u16,tail))<=args[1]
            if ret is not False:
                lines[-1:]=tail
                if chunk:pending=chunk.endswith('\r')
        if op=="resize":w,h=args
        if op=="edit":
            i,x,y,insert=args
            ret=False
            if max(0,len(lines)-keep)<=i<len(lines) and x<=y and NL.search(insert) is None:
                s=lines[i]
                cuts={0:0,**{u16(s[:m.end()]):m.end() for m in MONO.finditer(s)}}
                if x in cuts and y in cuts:
                    ret=True
                    alt=s[:cuts[x]]+insert+s[cuts[y]:]
                    if alt!=s:
                        if i==len(lines)-1:pending=False
                        if anchor and anchor['line']==i and anchor['offset']>=x:
                            pos=anchor['offset']
                            anchor={**anchor,'offset':x if pos<y else pos+u16(insert)-(y-x)}
                        lines[i]=alt
        last=len(lines)-1;first=max(0,len(lines)-keep)
        flat=[r for i in range(first,last+1) for r in hard(i,lines[i],w,tab)]
        if anchor and anchor['line']<first:
            anchor=dict(line=first,offset=0,at=0);gone=True
        if op=='pin':
            i,x,y=args
            ret=bool(first<=i<=last and 0<=x<=u16(lines[i]) and y>=0)
            if ret:
                if x>0 and x==u16(lines[i]):
                    x-=u16(MONO.findall(lines[i])[-1])
                anchor=dict(line=i,offset=x,at=y);gone=False
        if op=='source':
            i=args[0];ret=lines[i] if first<=i<=last else None
        if op=='follow':anchor=None;gone=False
        bottom=max(0,len(flat)-h)
        if anchor:
            pos=max(i for i,r in enumerate(flat) if r['line']==anchor['line'] and r['start']<=anchor['offset'])
            top=max(0,pos-min(h-1,anchor['at']))
        else:top=bottom
        if op=="scroll" and args[0]:
            dest=max(0,top+args[0])
            if args[0]>0 and dest>=bottom:
                anchor=None;gone=False;top=bottom
            elif dest!=top:
                r=flat[dest];top=dest
                anchor=dict(line=r['line'],offset=r['start'],at=0);gone=False
        if op=='hit':
            y,x=args
            if 0<=y<h and top+y<len(flat) and x>=0:
                r=flat[top+y];line=r['line'];left=r['start'];right=r['end']
                row=lines[line].encode('utf-16-le')[left*2:right*2].decode('utf-16-le')
                at=0
                for unit in MONO.findall(row):
                    n=width(unit)
                    if unit=='\t':n=min(w-at,tab-at%tab)
                    elif CONTROL.fullmatch(unit) or n>w:n=1
                    if at<=x<at+n:
                        ret=dict(line=line,offset=left,at=y);break
                    left+=u16(unit);at+=n
        out.append(dict(rows=flat[top:top+h],anchor=anchor,first=first,last=last,evicted=gone,ret=ret))
    return out

def generate(rng,steps):
    trace=dict(width=rng.randrange(1,26),height=rng.randrange(1,10),tab=rng.choice([1,2,4,8,12]),
               cache=rng.choice([1,2,5,32]),keep=rng.choice([1,3,10,200]),events=[])
    es=trace["events"]; raw=''
    while len(es)<steps:
        choice=rng.random()
        if choice<0.06:
            es.append(['hit',rng.randint(-1,6),rng.randint(-1,13)])
        elif choice<0.13:
            i=rng.choice([0,len(NL.split(raw))-1,rng.randrange(len(NL.split(raw)))])
            x=rng.choice([0,0,1,2,4])
            es.append(['edit',i,x,x+rng.choice([0,0,1,2]),rng.choice(["xyz","你","⭐️","\r","e\u0301","b",""])])
        elif choice<0.18:es.append(['bounded',rng.choice(['\r','\n','abc','\r\n你','X\nlong','']),rng.choice([2,4,12,50])])
        elif choice<0.49:
            text=''.join(rng.choices(ATOMS,k=rng.randint(0,7)))
            cuts=sorted(rng.sample(range(1,len(text)),k=min(max(len(text)-1,0),rng.randrange(4))))
            for a,b in zip([0]+cuts,cuts+[len(text)]):
                piece=text[a:b];raw+=piece;es.append(["append",piece])
        elif choice<0.65:es.append(["resize",rng.randint(1,21),rng.randint(1,7)])
        elif choice<0.78:es.append(["scroll",rng.choice([-100,-8,-3,-2,-1,0,1,2,4,100])])
        elif choice<0.84:es.append(["follow"])
        else:
            lines=NL.split(raw);limit=len(lines)
            line=rng.randrange(max(0,limit-trace['keep']),limit)
            if choice<0.88:es.append(['source',line+rng.choice([-2,0,0,2])])
            else:
                x=rng.randint(0,u16(lines[line]))
                es.append(["pin",line,x,rng.randrange(5)])
    trace["events"]=es[:steps]
    return trace

class Engine:
    def __init__(self):
        self.proc=subprocess.Popen(['node',str(ROOT/'tools/probe.mjs')],stdin=subprocess.PIPE,stdout=subprocess.PIPE,encoding='utf-8')
    def compare(self,t):
        self.proc.stdin.write(json.dumps(t,ensure_ascii=True,separators=(',',':'))+'\n');self.proc.stdin.flush()
        resp=self.proc.stdout.readline()
        if not resp:raise RuntimeError("Node transport exited")
        got=json.loads(resp);exp=reference(t)
        if not isinstance(got,list):raise RuntimeError(str(got))
        if len(got)!=len(exp):raise RuntimeError("event count mismatch")
        for i,(a,b) in enumerate(zip(exp,got)):
            if a!=b:
                key=next(k for k in a if a[k]!=b.get(k))
                category=key
                if key=='rows':
                    category+='.'+('count' if len(a[key])!=len(b[key]) else next(x for r,s in zip(a[key],b[key]) for x in r if r[x]!=s.get(x)))
                return dict(step=i,category=category,expected=a,actual=b)
        return None
    def close(self):
        self.proc.stdin.close()
        if self.proc.wait(timeout=20):raise RuntimeError("Node exited with error")

def shrink(t,bad,check,budget=200):
    seq=t["events"][:bad['step']+1]
    n=2;calls=0
    while len(seq)>1 and calls<budget:
        chunk=math.ceil(len(seq)/n)
        for i in range(0,len(seq),chunk):
            if calls>=budget:break
            short=seq[:i]+seq[i+chunk:];calls+=1
            detail=check({**t,'events':short})
            if detail and detail['category']==bad['category']:
                seq=short[:detail['step']+1];n=max(2,n-1);break
        else:
            if n==len(seq):break
            n=min(n*2,len(seq));continue
        if calls>=budget:break
    return dict(trace={**t,'events':seq},calls=calls)

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--seed',type=int,default=20261218)
    ap.add_argument('--cases',type=int,default=500)
    ap.add_argument('--steps',type=int,default=80)
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--replay',type=Path)
    a=ap.parse_args()
    if a.steps<1 or a.cases<1:raise ValueError("positive counts required")
    rng=random.Random(a.seed)
    digest=hashlib.sha256()
    engine=Engine()
    result=dict(seed=a.seed,steps=a.steps,python=platform.python_version(),regex=regex.__version__,wcwidth=wcwidth.__version__,
                versions=wcwidth.list_versions(),policyOverrides=["one cell per lone regional indicator"],status="PASS",cases=0,events=0)
    counts=collections.Counter()
    try:
        for i in range(1 if a.replay else a.cases):
            t=json.loads(a.replay.read_bytes())['reduced']['trace'] if a.replay else generate(rng,a.steps)
            digest.update(json.dumps(t,sort_keys=True,separators=(',',':')).encode('ascii'))
            counts.update(e[0] for e in t['events'])
            bad=engine.compare(t)
            if bad:
                reduced=shrink(t,bad,engine.compare)
                reduced['diff']=engine.compare(reduced['trace'])
                result.update(status='FAIL',case=i,original=t,diff=bad,reduced=reduced)
                break
            result['cases']+=1;result['events']+=len(t["events"])
    finally:
        engine.close()
    result['distribution']=dict(counts)
    result['corpusSHA256']=digest.hexdigest()
    a.out.parent.mkdir(exist_ok=True,parents=True)
    a.out.write_text(json.dumps(result,indent=2,ensure_ascii=True)+'\n','utf8',newline='\n')
    print(result['status'],result['cases'],'traces',result['events'],'frames',digest.hexdigest()[:16])
    if result['status']!='PASS':
        print(json.dumps(result['reduced'],ensure_ascii=True)[:1450]);raise SystemExit(1)
if __name__=='__main__':main()
