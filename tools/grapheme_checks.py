"""Emit conformance checks from the unmodified UCD test file."""
from pathlib import Path
from hashlib import sha256
import json,sys
root=Path(__file__).resolve().parents[1]
def generate(path):
    original=(root/'fixtures/GraphemeBreakTest.txt').read_bytes()
    lock=json.loads((root/'tools/unicode.lock.json').read_bytes())
    expected=next(i['sha256'] for i in lock if i['file'].endswith('GraphemeBreakTest.txt'))
    if sha256(original).hexdigest()!=expected:
        raise ValueError('GraphemeBreakTest fixture is not pristine')
    statements=[]
    for no,row in enumerate(original.decode('utf8').splitlines(),1):
        s=row.partition('#')[0].strip()
        if not s:continue
        codes=[]; offsets=[]; pos=0
        for token in s.split():
            if token=='÷':
                offsets.append(pos)
            elif token!='×':
                cp=int(token,16)
                codes.append('\\u{%x}'%cp)
                pos+=1+(cp>65535)
        statements.append('  @debug.assert_eq(@cells.boundaries("'+''.join(codes)+'"), '+str(offsets)+', msg="UCD 17 line '+str(no)+'")')
    if len(statements)!=766:raise ValueError('wrong count')
    blocks=['///|\ntest "Unicode 17 grapheme vectors '+str(i+1)+'..'+str(min(i+32,len(statements)))+'" {\n'+'\n'.join(statements[i:i+32])+'\n}' for i in range(0,len(statements),32)]
    path.write_text('\n\n'.join(blocks)+'\n',encoding='utf8',newline='\n')
    print('UAX #29 / Unicode 17.0.0:',len(statements),'vectors •',expected[:12])
if __name__=='__main__': generate(Path(sys.argv[1]))
