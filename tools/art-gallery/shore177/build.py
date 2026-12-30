"""Upgrade a private V1.76.0 build. Do not commit the model bundle."""
from pathlib import Path
import hashlib,json,sys
root=Path(__file__).resolve().parent
def part(s):return (root/(s+'.js')).read_text().rstrip()
def patch(s):
    changes=[]
    def edit(a,b):
        nonlocal s
        if s.count(a)!=1:raise ValueError((a[:85],s.count(a)))
        changes.append([a,b])
        s=s.replace(a,b)
    def span(a,b,replacement):
        i=s.index(a);j=s.index(b,i)
        edit(s[i:j],replacement+'\n')
    first=s.index('function Winter(){')
    last=s.index(')({scene:lm',first)
    assert hashlib.sha256(s[first:last].encode()).hexdigest()=='5af1304b14cf36c6f2ee094d18b9171d9511a4e048208e1d6de27f884bfea952'
    edit('function journey(z,W){',part('solid')+'\nfunction journey(z,W){')
    edit('let me=()=>z.sim.s','const solid177=obstacles177(W,()=>s)\nlet me=()=>z.sim.s')
    edit('window.__ice={grove:true,','window.__ice={grove:true,tree177:solid177.forest,')
    edit('let B=Math.floor(M/o),j=Math.floor(T/o),X=B*256+j;', 'window.__ice?.tree177?.(M,T,S.size,H!=null,S.verge);let B=Math.floor(M/o),j=Math.floor(T/o),X=B*256+j;')
    for prefix in ['[-1.23,-8.32,1.1],','[3.78,-1.15,1.12],']:
        edit(prefix+'[-.45,-12.41,1.78]',prefix+'[-.45,-11.78,1.78]')
    edit('foot(x,d,2.25*s,1.89*s)','solid177.add(x+923,d+587,.132+s*.119,"tree")\n  foot(x,d,2.25*s,1.89*s)')
    edit('if(h>.25)W.reserveRock(x+923,d+587,w*.59+.36)','if(h>.25){W.reserveRock(x+923,d+587,w*.59+.36);solid177.add(923+x,587+d,w*.475+.13,"outcrop")}')
    edit('()=>showing&&cityView);land()', '()=>showing&&cityView);solid177.install(z.f);z.f.solid177=solid177.hit;land()')
    edit('if(Math.hypot(x-926,y-576)<1.74||','if(solid177.hit(x,y)||')
    edit('if(dist<step)return [a,b]', 'if(dist<step&&!solid177.crosses(a,b))return [a,b]')
    edit('let r=good(...b.slice(0,2),closed)?[b]:[]','let r=good(...b.slice(0,2),closed)&&!solid177.crosses(t.p,b)?[b]:[]')
    edit('if(!good(x,y,closed)||!good((x+t.p[0])/2,(y+t.p[1])/2,closed)||','if(!good(x,y,closed)||solid177.crosses(t.p,[x,y])||!good((x+t.p[0])/2,(y+t.p[1])/2,closed)||')
    edit('  let len=0,ps=[]','  if(legs.length){points=solid177.detour(points,local,closed);if(!points.length)return null}\n  let len=0,ps=[]')
    edit('if(h==null||z.f.afloat(x,d))outer:', 'if(h==null||z.f.afloat(x,d)||solid177.hit(x,d))outer:')
    edit('if(y!=null&&!z.f.afloat(a,c)){','if(y!=null&&!z.f.afloat(a,c)&&!solid177.hit(a,c)){')
    edit('if(blocked||W.dist(a,[926,576])<1.38)', 'if(blocked||!p.ride&&dist>0&&solid177.hit(a[0],a[1]))')
    edit("note('请绕过院墙再启程')","note('前面有障碍，请绕行')")
    span(' const wet=paint(new T.basic({side:2}),', " rangeMaterial(wet,'pond'", " const wet=new T.basic({side:2})")
    span('  if(W.dist(s.pos,[926,576])<20)for(', '  for(let m of [air,rain,mist,water])flush(m)', '')
    edit('function seasons(T,z,W){',part('water')+'\nfunction seasons(T,z,W){')
    edit('scene.traverse(dye)\n const warmSky', 'scene.traverse(dye)\n const water177=surface177(T,z,scene,wet)\n const warmSky')
    edit('  if(!root.visible)return\n  focus.value', '  water177(s,dt,mode,W.left(s,"fish")>0,u.zxNow.value+dt)\n  if(!root.visible)return\n  focus.value')
    edit('let cy=level(3,-11)+.053','let cy=level(3,-11)+.078')
    edit('  pebbles(x,cy-.027,d,w,w*F(.68,1.41),w*.93,','  const rimH=w*F(.68,1.41)\n  pebbles(x,cy-.027,d,w,Math.abs(x-3)<.47&&d>-10?.006:rimH,w*.93,')
    edit('1.22*a,cy+.009+.007','1.22*a,cy+.002+.007')
    edit('x.district.forest=vp(E,C,x.district,l)', 'play176&&(window.__ice.ferry177=(t,stop)=>ur(t,stop)[0]),x.district.forest=vp(E,C,x.district,l)')
    # Keep scattered forage clear of the same footprints.
    edit('if(h==null||terrain.afloat(x,d))return false','if(h==null||terrain.afloat(x,d)||terrain.solid177?.(x,d,.08))return false')
    # Remove intruding paddy banks and seed heads at the home pond.
    edit("const m=new e5(geo,mat||new S5({vertexColors:true,side:g5}))", """if(window.__ice?.grove&&Math.abs(geo.boundingSphere.center.x-28.637)<geo.boundingSphere.radius+.26&&Math.abs(geo.boundingSphere.center.z-2.99232)<geo.boundingSphere.radius+.19&&['稻行','塘岸、堤路与晒场','阡陌 · 1,371 畦'].includes(name)){
   const indices=data.i,xyz=data.p
   let n=0
   for(let i=0;i<indices.length;i+=3){
    let inside=false
    for(let j=0;j<3;j++){
     const k=indices[i+j]*3,x=(xyz[k]/k2-350)/2.71,d=(xyz[k+2]/L2-36)/1.86
     if(x*x+d*d<1){inside=true;break}
    }
    if(!inside){indices[n++]=indices[i];indices[n++]=indices[i+1];indices[n++]=indices[i+2]}
   }
   indices.length=n;geo.setIndex(indices)
  }
  const m=new e5(geo,mat||new S5({vertexColors:true,side:g5}))""")
    edit("    vert(g,x,height(x,z),z,c,v,(x-.14*z)/3.7,(z+.14*x)/3.25)", """    if(g===wet&&window.__ice?.grove){
     let edge=1
     for(let i=0;i<p.length;i++){
      const [a,b]=p[i],[X,Z]=p[(i+1)%p.length],u=X-a,d=Z-b
      const t=Math.max(0,Math.min(1,((x-a)*u+(z-b)*d)/(u*u+d*d||1)))
      edge=Math.min(edge,(x-a-t*u)**2+(z-b-t*d)**2)
     }
     vert(g,x,height(x,z),z,c,v,Math.sqrt(edge),0)
    }else vert(g,x,height(x,z),z,c,v,(x-.14*z)/3.7,(z+.14*x)/3.25)""")
    edit("g.u.push(u,v)", "g.u.push(g===wet&&window.__ice?.grove&&arguments.length<7?.55:u,v)")
    return s.replace('V1.76.0','V1.77.0'),changes
if __name__=='__main__':
    src,dst=sys.argv[1:]
    result,changes=patch(Path(src).read_bytes().decode())
    if dst=='--edits':print(json.dumps(changes,ensure_ascii=False))
    else:
        if Path(src).resolve()==Path(dst).resolve():raise ValueError('Provide a different output path')
        Path(dst).write_bytes(result.encode())
