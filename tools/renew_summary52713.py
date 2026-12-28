"""Summarize unmodified RESULT events, counting each expiring treaty once."""
from pathlib import Path
from collections import Counter
import sys

def summary(folders):
    counts = Counter()
    for folder in folders:
        files = sorted(Path(folder).glob('*.log'))
        assert len(files)==29
        for file in files:
            lines = file.read_text().splitlines()
            assert 'DONE ' in lines[-1] and '] 40 ' in lines[-1], file
            assert not any('ERROR' in x or 'FAIL' in x for x in lines), file
            seen=set()
            for row in lines:
                if not row.startswith('RESULT '):
                    continue
                _,pair,group,no,day,x,y,front=row.split()
                tag=(day,*sorted([x,y]))
                assert tag not in seen and (group!='strong' or front=='direct')
                seen.add(tag)
                for k in (pair,'all'):
                    for cat in (group,'overall',front if group=='normal' else 'strong-direct'):
                        counts[k,cat,'n']+=1
                        counts[k,cat,'no']+=int(no)
    for cat in ['overall','normal','strong','none','indirect','direct']:
        cells=[]
        for pair in ['all','AP','AA']:
            n,fail=counts[pair,cat,'n'],counts[pair,cat,'no']
            cells.append(f'{fail}/{n} ({100*fail/n:.2f}%)' if n else '—')
        print(cat,*cells,sep=' | ')

if __name__=='__main__':
    summary(sys.argv[1:])
