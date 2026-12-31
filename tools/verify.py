"""One entry point. No downloads, network operations or account access."""
import argparse,hashlib,json,os,platform,re,shutil,subprocess,sys,tempfile,time
from pathlib import Path
from bootstrap import architecture,prepare,LOCK,ROOT,WORK
from contracts import module_hash
from consumer import package_path
from release_labels import version as release_version

def read(path):return json.loads(path.read_bytes())
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def relative(path):return path.relative_to(ROOT).as_posix()

def run(a):
    WORK.mkdir(parents=True,exist_ok=True)
    home=a.sdk
    if not home:
        if (WORK/'sdk/bin').is_dir():home=WORK/'sdk'
        elif os.environ.get('MOON_HOME'):home=Path(os.environ['MOON_HOME'])
        elif shutil.which('moon'):home=Path(shutil.which('moon')).resolve().parents[1]
        else:raise SystemExit('Cannot find moon. See tools/bootstrap.py --help.')
    home=home.resolve()
    os.environ.update(prepare(home))
    mode=a.native
    if mode=='auto':
        mode=('mingw' if sys.platform=='win32' else 'stock') if a.full else 'skip'
    if mode=='mingw' and sys.platform!='win32':raise SystemExit('Use --native stock on this system.')
    out=a.out.resolve() if a.out else Path(tempfile.mkdtemp(dir=WORK,prefix='verify-'))
    if a.out:
        if not out.is_relative_to(WORK.resolve()):raise ValueError('Choose a new folder under work/')
        out.mkdir(parents=True)
    print('Logs:',out,flush=True)
    report={'status':'RUNNING','module_sha256':module_hash(),'profile':'full' if a.full else 'smoke',
       'environment':{'os':platform.system(),'arch':architecture(),'python':platform.python_version()},
       'native':mode,'stages':[],'tests':{},'viewer':a.viewer,'typecheck':a.typecheck,
       'benchmarks':'full' if a.bench else ('quick' if a.full else 'transport')}
    def save():
        (out/'report.json').write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n','utf8',newline='\n')
    def stage(name,*args,timeout=600):
        item={'id':name,'status':'RUNNING'}
        report['stages'].append(item)
        save()
        started=time.perf_counter()
        path=out/(name+'.log')
        print('  '+name,flush=True)
        with path.open('wb') as log:
            p=subprocess.run(list(map(str,args)),cwd=ROOT,stdout=log,stderr=subprocess.STDOUT,timeout=timeout)
        output=path.read_text('utf-8',errors='replace')
        item.update(status='PASS' if p.returncode==0 else 'FAIL',exit=p.returncode,
                    seconds=round(time.perf_counter()-started,3))
        save()
        if p.returncode!=0:
            print(output[:1100],output[-900:] if len(output)>1100 else '')
            raise RuntimeError(f'{name} failed. See {path}')
        return output
    def py(name,path,*args,**kw):return stage(name,sys.executable,'-B',path,*args,**kw)
    def tests(target):
        log=stage('test-'+target,'moon','test','--target',target,'--frozen','-d')
        m=re.search(r'Total tests: (\d+), passed: (\d+), failed: (\d+)',log)
        if not m or m[1]!=m[2] or m[3]!='0' or int(m[1])<150:raise ValueError(log[-500:])
        report['tests'][target]=int(m[1])
    try:
        version=stage('version','moon','version','--all')
        for key in ['compiler','version','revision']:
            if LOCK['moon'][key] not in version:raise ValueError('Toolchain mismatch: '+key)
        node=stage('node','node','--version').strip().lstrip('v')
        report['environment'].update(moon=LOCK['moon']['version'],moonc=LOCK['moon']['compiler'],node=node)
        if int(node.split('.')[0])<22:raise ValueError('Use Node 22 or newer')
        if a.exact and (node!=LOCK['node'] or platform.python_version()!=LOCK['python']):
            raise ValueError('Node or Python version differs from toolchain.lock.json')
        stage('format','moon','fmt','--check')
        py('unicode','tools/unicode_data.py','--check')
        py('contracts','tools/contracts.py')
        stage('check','moon','check','--frozen','-d')
        stage('build','moon','build','--frozen','-d')
        for target in ['js','wasm-gc','wasm']:tests(target)
        if mode=='stock':tests('native')
        elif mode=='mingw':
            report['environment']['gcc']=stage('gcc','gcc','-dumpfullversion').strip()
            log=py('native-windows','tools/native_windows.py')
            m=re.search(r'Native \(MinGW synchronous subset\): (\d+)',log)
            if not m:raise ValueError('No native test summary')
            report['tests']['native-windows-synchronous']=int(m[1])
        if len(set(report['tests'].values()))!=1:raise ValueError('Backend test count differs')
        stage('bridge','moon','build','bridge','--target','js','--release','--frozen','-d')
        for case in ['emoji','utf8','foreign','certificates']:
            opts=[out/(case+'.json')] if case in ('utf8','certificates') else []
            log=stage(case,'node','tools/'+case+'.mjs',*opts)
            if case=='emoji':report['emoji']=json.loads(log)['checked']
        report['decoder']=read(out/'utf8.json')['checks']
        report['ranks']=read(out/'certificates.json')['probes']
        stage('slices','node','tools/slices.mjs',out/'slices.json')
        report['slices']=read(out/'slices.json')
        stage('paint','node','tools/paint.mjs',out/'paint.json')
        report['paint']=read(out/'paint.json')
        stage('transport','node','bench/transport.mjs',out/'transport.json')
        kit=out/'kit'
        stage('standalone','node','tools/bundle.mjs',kit)
        for key,script,target in [('js-api','js/index.test.mjs','lib/index.mjs'),('cli','bin/cli.test.mjs','moonreflow.mjs')]:
            stage(key,'node',script,kit/target)
        selection=json.loads(stage('selection','node','bench/selection.mjs',kit/'lib/index.mjs'))
        if selection['librarySHA256']!=sha(kit/'lib/index.mjs'):
            raise ValueError('Selection checks ran against another library')
        report['selection']=selection['cases']
        stage('ring','node','tools/ring.mjs',kit/'lib/index.mjs',out/'ring.json')
        report['ring']=read(out/'ring.json')
        if report['ring']['librarySHA256']!=sha(kit/'lib/index.mjs'):
            raise ValueError('Ring checks used a different JS build')
        report['assets']={k:{'sha256':sha(kit/k),'bytes':(kit/k).stat().st_size} for k in [
            'MoonReflow.html','lib/index.mjs','lib/index.d.mts','lib/ordered-example.mjs',
            'moonreflow.mjs','sample.ansi','THIRD_PARTY_NOTICES.md']}
        if a.typecheck:
            compiler=WORK/'typetools/node_modules/typescript/bin/tsc'
            if not compiler.exists():raise ValueError('Prepare work/typetools first. See docs/VERIFICATION.md')
            if LOCK['typescript'] not in stage('tsc-version','node',compiler,'--version'):raise ValueError('TypeScript version differs')
            stage('typecheck','node',compiler,'--module','NodeNext','--target','ES2022','--strict','--noEmit','js/types.test.mts')
        example=out/'consumer'
        py('packaged-consumer','tools/consumer.py','--out',example, *(['--native'] if mode=='stock' else []))
        report['consumer']=read(example/'result.json')
        py('doc-examples','tools/snippets.py','--out',out/'snippets','--archive',package_path(),'--kit',kit)
        report['examples']=read(out/'snippets/result.json')
        if (report['examples']['moduleSHA256']!=report['consumer']['moduleSHA256'] or
                report['examples']['bundleSHA256']!=report['assets']['lib/index.mjs']['sha256']):
            raise ValueError('Documentation samples did not use the same artifacts')
        if a.moonetui:
            py('moonetui','tools/moonetui.py','--out',out/'moonetui','--cache',a.moonetui)
            report['moonetui']=read(out/'moonetui'/'result.json')
            if report['moonetui']['moduleSHA256']!=report['consumer']['moduleSHA256']:
                raise ValueError('MoonetUI and standalone consumers used different packages')
            reader=kit/'ReadLogs.cjs'
            shutil.copyfile(out/'moonetui'/reader.name,reader)
            report['assets'][reader.name]={'sha256':sha(reader),'bytes':reader.stat().st_size}
            replay=kit/'TerminalReplay.html'
            py('terminal-replay','tools/replay.py',out/'moonetui',replay)
            report['assets'][replay.name]={'sha256':sha(replay),'bytes':replay.stat().st_size}
            if a.viewer:
                report['replay']={}
                for engine in ['chromium',*a.extra_browser]:
                    label='terminal-'+engine
                    py(label,'tools/replay_check.py',replay,'--out',out/label,'--engine',engine)
                    report['replay'][engine]=read(out/label/'report.json')
        if a.full:
            host=out/'openseek'
            raw=py('openseek','tools/openseek.py','--out',host)
            if not re.search(r'Total tests: 19, passed: 19, failed: 0',raw):
                raise ValueError('Review OpenSeek test count')
            report['openseek']={'passed':19,'comparison_cases':697,'commit':read(ROOT/'integration/openseek/lock.json')['commit']}
            if a.moonetui:
                py('host-rejection','tools/host_rejection.py',out)
                report['hostRejection']=read(out/'host-rejection.json')
            py('styled-oracle','tools/style_oracle.py','--kit',kit/'lib/index.mjs',
               '--cases',1000,'--steps',105,'--seed',20261219,'--out',out/'styled.json',timeout=1200)
            styled=read(out/'styled.json')
            if (styled['status']!='PASS' or styled['events']!=105000 or
                    styled['moduleSHA256']!=report['assets']['lib/index.mjs']['sha256'] or
                    any(styled[k]!=LOCK[k] for k in ['regex','wcwidth']) or
                    min(styled['coverage'].get(k,0) for k in ('limit','invalid','truncated','evictedFrames',
                        'editAccepted','restyleAccepted','multicolorFrames','substitutedWithZWSP'))<1):
                raise ValueError('Incomplete styled reference traces')
            report['styled']=styled
            for name in ['source-before','interrupted-cr','partial']:
                py('replay-'+name,'tools/oracle.py','--replay',ROOT/'evidence/bugs'/(name+'.json'),
                   '--out',out/('replay-'+name+'.json'))
            report['oracles']=[]
            for tag,profile,seed,cases,steps in [
                ('history','history',20261218,2500,120),('scroll','history',38839,1200,160),
                ('projection','projection',71314,120,42),('directory','directory',130062,800,120),
                ('partial','partial',88883,400,110),('alternate','partial',64911,330,105)]:
                dest=out/('oracle-'+tag+'.json')
                py('oracle-'+tag,'tools/oracle.py','--profile',profile,'--seed',seed,
                   '--cases',cases,'--steps',steps,'--out',dest,timeout=1200)
                data=read(dest)
                for key in ['regex','wcwidth']:
                    if data[key]!=LOCK[key]:raise ValueError('Oracle dependency differs: '+key)
                if data['events']!=cases*steps or data['status']!='PASS':raise ValueError(tag)
                report['oracles'].append(data)
            report['frames']=sum(r['events'] for r in report['oracles'])
            py('mutations','tools/mutate.py','--out',out/'mutation.json',timeout=1200)
            report['killed']=read(out/'mutation.json')['killed']
        if a.full or a.bench:
            for script in ('run','fit','interactive'):
                py('bench-'+script,'bench/'+script+'.py','--out',out/('bench-'+script),
                   '--revision',report['module_sha256'], *([] if a.bench else ['--quick']),timeout=1800)
            if read(out/'bench-interactive/summary.json')['hashes']['current']!=report['assets']['lib/index.mjs']['sha256']:
                raise ValueError('Benchmarked JS bundle differs from release')
            py('bench-host','bench/host.py','--out',out/'host.json','--repeats',3 if a.bench else 1,timeout=1200)
            py('bench-paint-host','bench/paint_host.py','--out',out/'paint-host.json',
               *([] if a.bench else ['--quick']),timeout=900)
            if read(out/'paint-host.json')['packages'][release_version()]!=report['consumer']['moduleSHA256']:
                raise ValueError('Host benchmark package differs from consumer')
        if a.viewer:
            py('palette','tools/colors.py',kit/'ColorLogs.html','--check',out/'palette/report.json')
            report['palette']=read(out/'palette/report.json')
            report['assets']['ColorLogs.html']={'sha256':sha(kit/'ColorLogs.html'),'bytes':(kit/'ColorLogs.html').stat().st_size}
            py('viewer','tools/viewer.py',kit/'MoonReflow.html','--out',out/'browser','--stress')
            report['browser']=read(out/'browser/report.json')
        for engine in a.extra_browser:
            if not a.viewer:raise ValueError('Use --viewer with --extra-browser')
            name='browser-'+engine
            py(name,'tools/viewer.py',kit/'MoonReflow.html','--out',out/name,'--stress','--engine',engine)
            report.setdefault('otherBrowsers',{})[engine]=read(out/name/'report.json')
        py('release-labels','tools/release_labels.py',kit,
           *(['--colors'] if a.viewer else []),*(['--replay'] if a.moonetui else []))
        if module_hash()!=report['module_sha256']:raise ValueError('Sources changed during verification')
        report['status']='PASS'
    except BaseException:
        report['status']='FAIL'
        raise
    finally:save()
    print('PASS',len(report['stages']),'stages',report['tests'],'report',out/'report.json')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--sdk',type=Path,help='MoonBit HOME, default work/sdk then MOON_HOME')
    p.add_argument('--out',type=Path,help='a new folder under work/')
    p.add_argument('--moonetui',type=Path,help='optional directory with MoonetUI pins, see tools/moonetui.py --fetch')
    p.add_argument('--native',choices=['auto','skip','stock','mingw'],default='auto')
    p.add_argument('--exact',action='store_true',help='require the original Node and Python patch versions')
    p.add_argument('--full',action='store_true',help='also run native, integration, external oracles, mutations and quick benchmarks')
    p.add_argument('--viewer',action='store_true',help='also run local headless Chromium tests')
    p.add_argument('--extra-browser',action='append',choices=['firefox','webkit'],default=[],help='repeat the viewer suite with another installed engine')
    p.add_argument('--typecheck',action='store_true',help='also verify TypeScript contracts')
    p.add_argument('--bench',action='store_true',help='run all large benchmarks instead of the quick subset')
    run(p.parse_args())
