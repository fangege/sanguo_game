"""Rebuild the private standalone page without checking assets into Git."""
from hashlib import sha256
from pathlib import Path
import sys

def build(source):
    start=source.rindex('function grove(T')
    stop=source.index('const skin="body{overflow',start)
    expected='814ed714a4ae7f84f0a4baa8b38943c55586628231f64ffc9d28a08c9a5a7d52'
    if sha256(source[start:stop].encode()).hexdigest()!=expected:
        raise ValueError('Expected the V1.67.0 grove module')
    call='art=grove(T,z,W);'
    if source.count(call)!=1 or source.count('V1.67.0')!=3:
        raise ValueError('Unexpected V1.67.0 entry')
    module=(Path(__file__).resolve().parents[1]/'src/winter/grove.js').read_text(encoding='utf-8')
    patch=module.split('export ',1)[1]+'\n'
    result=source[:start]+patch+source[stop:]
    return result.replace(call,'art=grove(T,z,W,()=>showing&&cityView);').replace('V1.67.0','V1.67.1')

if __name__=='__main__':
    old,new=map(Path,sys.argv[1:])
    if old.resolve()==new.resolve():
        raise ValueError('Use a new output file')
    new.write_bytes(build(old.read_bytes().decode()).encode())
