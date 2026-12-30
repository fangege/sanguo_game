"""Update the private Changsha V1.85.0 file. No model data in this patch."""
import hashlib,sys,json
from pathlib import Path
def patch(s):
    edits=[]
    def edit(a,b):
        nonlocal s
        if s.count(a)!=1: raise ValueError((a[:70],s.count(a)))
        edits.append([a,b]);s=s.replace(a,b)
    # Convert ground offsets and animation targets through the NPC mesh's scale.
    edit('const local=v=>vec(v.x*cs-v.z*sn,v.y,v.z*cs+v.x*sn)', '''const npc=rig.resident===true
  const local=v=>{
    const p=vec(v.x*cs-v.z*sn,v.y,v.z*cs+v.x*sn)
    return npc?p.divide(rig.shape):p
  }''')
    edit('const world=v=>vec(v.x*cs+v.z*sn,v.y,v.z*cs-v.x*sn)', '''const world=v=>{
    const p=npc?v.clone().multiply(rig.shape):v
    return vec(p.x*cs+p.z*sn,p.y,p.z*cs-p.x*sn)
  }''')
    edit('const {root,bones:b}=rig, pos=root.position, yaw=root.rotation.y, scale=root.scale.x','''const {root}=rig, pos=root.position, yaw=root.rotation.y, scale=root.scale.x
  let b=rig.bones''')
    edit('b.Hip.rotation.z=0\n    for(const leg of g.legs)leg.lock=null','if(b)b.Hip.rotation.z=0\n    for(const leg of g.legs)leg.lock=null')
    edit('const hip=b.Hip\n  hip.rotation.z=', '''b=rig.bones
  const hip=b.Hip, spine=b.Spine||b.Chest,sole=npc?.105:.1
  hip.rotation.z=''')
    edit('b.Spine.rotation.z+=g.lean*g.amount*.35','spine.rotation.z+=g.lean*g.amount*.35')
    edit('b.Spine.rotation.x+=.062*run*g.amount','spine.rotation.x+=.062*run*g.amount')
    edit('const d=(h-pos.y)/scale','const d=(h-pos.y)/(scale*(npc?rig.shape.y:1))')
    edit('.837-(.039+.041*run)*g.amount','(npc?.803:.837)-(.039+.041*run)*g.amount')
    edit('pitch=slope+roll, pivot=roll>0?.188:-.064','pitch=slope+roll, pivot=roll>0?(npc?.194:.188):(npc?-.078:-.064)')
    edit('+.1*cos(pitch)','+sole*cos(pitch)')
    edit('+.1*sin(pitch)','+sole*sin(pitch)')
    edit("b['Toe'+side].rotation.x=0","if(npc)continue\n    b['Toe'+side].rotation.x=0")
    edit('function ot(){let n=er()',Path(__file__).with_name('folk.js').read_text()+'\nfunction ot(){let n=er()')
    # Reset residual twist on returning to a stock pose, including wardrobe changes.
    edit('E.Hip.rotation.y=-.062*B','E.Hip.rotation.set(0,-.062*B,0)')
    edit('E["Calf"+e1].rotation.x=.5934*Y','E["Calf"+e1].rotation.set(.5934*Y,0,0)')
    edit('function Z(F,G,U,q,t1,A){let P=F.gate','function Z(F,G,U,q,t1,A,dt186){let P=F.gate')
    edit('D.pose(A,q*.5+F.i,q*3.4+F.i,!!U.walk,U.activity)','window.__ice?folk186(D,A,q*.5+F.i,!!U.walk,U.activity,dt186,e,U.p,U.boat!=null):D.pose(A,q*.5+F.i,q*3.4+F.i,!!U.walk,U.activity)')
    edit('b[r1.i].root.removeFromParent();continue}Z(r1,W(n1.p),n1,F,r1.i===G.follow,M1)','b[r1.i].motion186=null;b[r1.i].root.removeFromParent();continue}Z(r1,W(n1.p),n1,F,r1.i===G.follow,M1,dt185)')
    edit('function o(c,l,u){return i++,Lp(c,l,u)}','function o(c,l,u){return i++,sample186(c,l,u)}')
    edit('function l(_=!1){if(r.ride?.river)','function l(_=!1,sub186=0){if(r.ride?.river)')
    edit('o=t.compute(r,_);let C=new Map','o=t.compute(sub186?{...r,sub186}:r,_);let C=new Map')
    edit('p.t=s.t%1440;z.sim.update()','p.t=s.t%1440;z.sim.update(false,clock)')
    edit("mom.pose(0,clock*1.9,clock,r>.08,cooking?'烹饪':'')","folk186(mom,0,clock*1.9,r>.001,cooking?'烹饪':'',dt,f,mp,!!z.feast)")
    edit('if(!p.root.visible)return\n   if(i>2)','if(!p.root.visible){p.motion186=null;return}\n   if(i>2)')
    edit("p.pose(0,clock*4,clock,i>3,i===0?'清点':'')","folk186(p,0,clock*4,i>3,i===0?'清点':'',dt,f)")
    if s.count('V1.85.0')!=3:raise ValueError('wrong version')
    return s.replace('V1.85.0','V1.86.0'),edits
if __name__=='__main__':
    data=Path(sys.argv[1]).read_bytes()
    assert hashlib.sha256(data).hexdigest()=='fddc738e6089901094ca7c9a9413c18f709a6a262c51b8ead64bbf5673acab15'
    out,_=patch(data.decode())
    Path(sys.argv[2]).write_bytes(out.encode())
