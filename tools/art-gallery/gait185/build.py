"""Build Changsha 1.85 from the private HTML. Never publish the input bundle."""
from pathlib import Path
import hashlib,sys
def patch(s):
    edits=[]
    def edit(old,new):
        nonlocal s
        if s.count(old)!=1: raise ValueError(old[:60])
        s=s.replace(old,new)
        edits.append((old,new))
    code=Path(__file__).with_name('gait.js').read_text()
    edit('function ot(){let n=er()', '\n'+code+'\nfunction ot(){let n=er()')
    edit('function $(F,G,U,q,t1,A){C1.tick','function $(F,G,U,q,t1,A,dt185){C1.tick')
    edit('m.render(D,P,h.poses,N,K,g.a)','m.render(D,P,h.poses,N,K,g.a,A)')
    edit('w.pose(A?.phase??G.phase,G.moving&&!T.visible,A?.clock??F*.5,A)', 'A&&window.__ice?stride185(w,G,A,e,dt185,T.visible||window.__ice.skipStride()):w.pose(A?.phase??G.phase,G.moving&&!T.visible,A?.clock??F*.5,A)')
    edit('window.__ice={grove:true,','window.__ice={skipStride:()=>!!(busy||showing||inside||z?.feast||z?.portrait),grove:true,')
    if s.count("V1.84.0")!=3:raise ValueError('wrong version')
    return s.replace('V1.84.0','V1.85.0'),edits
if __name__=="__main__":
    data=Path(sys.argv[1]).read_bytes()
    assert hashlib.sha256(data).hexdigest()=='e6a646faf80603560ffb647f36c59c6e66f108630e27e0fa71a2f1a10f9dc27b'
    out,_=patch(data.decode())
    Path(sys.argv[2]).write_bytes(out.encode())
