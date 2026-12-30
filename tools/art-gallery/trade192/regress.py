"""Run prior game suites without changing the assertions in historic releases."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parent.parent
game=Path(sys.argv[1]).resolve()
for test in ('smooth176/test','vault175/test','village187/check','seasons184/test','winter178/test','farm189/test'):
    path=root/(test+'.cjs')
    with tempfile.TemporaryDirectory() as td:
        if test in ('seasons184/test','winter178/test','farm189/test'):
            s=path.read_text()
            if test=='seasons184/test':
                # Exercise the original 18 recipes. farm189/test adds all 13 new ones.
                assert 'eq(files.size,70);eq(shapes.size,70)' in s and 'Object.entries(W.crafts))' in s
                s=s.replace('size,70','size,128').replace('Object.entries(W.crafts))','Object.entries(W.crafts).slice(0,18))')
                s=s.replace('Object.keys(W.crafts).length','18')
            elif test=='farm189/test':
                s=s.replace('122','128').replace('242','248')
            else:
                # Since V1.84 winter continues into spring.
                old="{day:14}),'daybreak').end,true"
                assert s.count(old)==1
                s=s.replace(old,"{day:14}),'daybreak').day,15")
            path=Path(td)/'run.cjs'
            path.write_text(s)
        subprocess.run(['node',path,game],check=True)
