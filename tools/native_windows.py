"""Run pure MoonBit black-box and white-box tests on Windows without the MSVC-only async runtime.

Only the moonc gen-test-info / build-package / link-core and moon generate-test-driver steps are
taken from the official dry-run plan. Never invoke a shell on compiler output.
"""
import os, json, shlex, subprocess as sub
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]

def run(*args, capture=False):
    p=sub.run(list(map(str,args)),check=True,stdout=sub.PIPE if capture else None,encoding='utf-8')
    return p.stdout

def native(root=ROOT, package=None, out=None):
    sdk=Path(os.environ["MOON_HOME"]).resolve()
    moon=sdk/'bin/moon.exe'
    compiler=sdk/'bin/moonc.exe'
    if not (sdk/'lib/core/_build/native/release/bundle/json/json.mi').is_file():
        sub.run([moon,'bundle','--target','native','--warn-list','-a'],cwd=sdk/'lib/core',check=True)
    args=['build',package] if package else ['test']
    plan=run(moon,*args,'--release','--target','native','--dry-run',capture=True)
    # -all-pkgs also supplies compiler-generated dependencies (e.g.
    # #derive(Debug)). A dry run does not materialize that manifest.
    run(moon,'check','--target','native','--release','-d')
    folder=root/'_build/native/release'
    manifest=json.loads((folder/'check/all_pkgs.json').read_bytes())
    output_dir=folder/args[0]
    output_dir.mkdir(parents=True,exist_ok=True)
    for item in manifest['packages']:
        artifact=Path(item['artifact'])
        if artifact.is_relative_to(folder/'check'):
            item['artifact']=str(output_dir/artifact.relative_to(folder/'check'))
    local_manifest=output_dir/'native_packages.json'
    local_manifest.write_text(json.dumps(manifest,ensure_ascii=False),'utf-8')
    binaries=[]
    for line in plan.splitlines():
        if ' gen-test-info ' not in line and ' build-package ' not in line and ' link-core ' not in line and ' generate-test-driver ' not in line:continue
        args=shlex.split(line)
        if len(args)<3:continue
        stage=args[1]
        if any('internal_test' in a for a in args):continue
        if stage=='generate-test-driver':
            program=moon; key='--output-driver'
        elif stage in ['gen-test-info','build-package','link-core']:
            program=compiler;key='-o'
        else:continue
        if '-all-pkgs' in args:
            args[args.index('-all-pkgs')+1]=local_manifest.as_posix()
        args=[a.replace('$MOON_HOME',sdk.as_posix()) for a in args]
        output=(root / args[args.index(key)+1]).resolve()
        if not output.is_relative_to(root/'_build'): raise ValueError(output)
        output.parent.mkdir(exist_ok=True,parents=True)
        run(program,*args[1:])
        if stage=='link-core':binaries.append(output)
    if not binaries: raise RuntimeError("No MoonBit C source generated")
    runtime=sdk/'lib/runtime'
    count=0
    for c in binaries:
        exe=out or c.with_suffix('.exe')
        run('gcc','-O2','-fwrapv','-fno-strict-aliasing','-ffp-contract=off',
            '-DMOONBIT_ALLOCATOR=MOONBIT_ALLOCATOR_SYSTEM','-I'+str(sdk/'include'),
            c,*(runtime/f for f in ['runtime.c','env.c','utf.c','backtrace.c']),'-lm','-lshell32','-o',exe)
        if package:continue
        kind='whitebox' if c.stem.endswith('.whitebox_test') else 'blackbox'
        tests=json.loads((c.parent/f'__{kind}_test_info.json').read_bytes())['tests']
        selectors='/'.join(f'{f}:0-{len(items)}' for f,items in tests.items() if items)
        wanted={(f,t['index']) for f,items in tests.items() for t in items}
        if not wanted: continue
        size=len(wanted)
        lines=sub.run([exe,selectors],stdout=sub.PIPE,stderr=sub.STDOUT,encoding="utf-8",check=True).stdout
        for line in lines.splitlines():
            if not line.startswith('{'):continue
            ev=json.loads(line)
            if ev.get('type')=='result':
                wanted.remove((ev['file'],ev['index']))
                if ev.get('message')!='':raise RuntimeError(ev)
        if wanted:raise RuntimeError(wanted)
        count+=size
        print(c.name,size,'passed')
    if not package and not count:raise RuntimeError("No tests executed")
    return count
if __name__=="__main__":
    os.chdir(ROOT)
    print("Native (MinGW synchronous subset):",native())
