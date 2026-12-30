"""Upgrade a private V1.78.0 build. Do not commit the model bundle."""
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
    assert hashlib.sha256(s[first:last].encode()).hexdigest()=='951bb02b38bf755733c9a8bdc68c014b0ef2548d5cf4fcac2036c36603ef0df7'
    edit("function em(n,e){",part('plants')+"\nfunction em(n,e){")
    edit('u=9668980;function d(m,g,p,x,v,E){',"""u=9668980;
 const game179=window.__ice?.grove,green179=new S5({side:2,vertexColors:true})
 const rice179=[],seasons179=new Map()
 if(game179)s.push(plant179('tea'),plant179('rice'))
 function d(m,g,p,x,v,E){""")
    edit('let M=new i2(s[S],r,b.length);','''let M=new i2(s[S],S>=4?green179:r,b.length);
 if(S>=4){M.name=S===4?'茶山 · 茶树':'稻香驿 · 稻行';M.userData.noDye=true;if(S===5)rice179.push(M)}''')
    marker='if(M){let b1=.4+i()*.16;'
    old=s[s.index(marker):s.index('}else if(p==="camp"){for(let d1=0;d1<6;')]
    edit(old,"if(game179){"+part('rows')+"}else "+old)
    edit('return{update(m){for(let{x:g,z:p,g:x,radius:v}of o)',"""return{update(m){
 if(game179){
  const season=window.__ice?.season178??3
  if(season!==3&&!seasons179.has(season))seasons179.set(season,plant179('rice',season))
  const geo=season===3?s[5]:seasons179.get(season)
  for(const batch of rice179)if(batch.geometry!==geo){batch.geometry=geo;batch.boundingSphere=null;batch.boundingBox=null}
 }
 for(let{x:g,z:p,g:x,radius:v}of o)""")
    edit('for(let m of s)m.dispose();r.dispose()}}}function tm','for(let m of s)m.dispose();for(let m of seasons179.values())m.dispose();green179.dispose();r.dispose()}}}function tm')
    edit('let ground=batch(poly,2400),stems=batch(box,1900),leaves=batch(poly,1200),rocks=batch(poly,640)',"""let ground=batch(plant179('litter'),2400),stems=batch(plant179('blade'),1900),leaves=batch(plant179('rush'),1200),rocks=batch(poly,640)
 for(const m of [ground,stems,leaves])m.material.side=2""")
    span('   const scale=rand()*.11+.038,height=small?', '  }\n }\n function publish()',part('ground'))
    span(" const shrubs=[0,1,2].map", " const freshMat=new T.mat()", """ const briar179=plant179('briar'),twig179=new T.mat({vertexColors:true,side:2})
 const shrubs=[0,1,2].map(j=>{
  const g=batch(...W.point('brush',j),()=>{})
  const plant=new T.Mesh(briar179,twig179)
  plant.rotation.y=j*2.4;plant.userData.noDye=true;plant.castShadow=plant.receiveShadow=true
  g.scale.multiplyScalar(.87);g.add(plant)
  return g
 })""")
    span("    if(id==='rock')k(0,.21", "   });props.push({g,id,j})",part('resources'))
    # Never display an opaque loading cuboid in place of a person, fence or prop.
    edit('if(!f)return h(c,l,u,i+l/2,d===55||d===33?5406599:d>=28&&d<=32||d===52?9148746:9462592);',"""if(!f){
 const low=h(c,l,u,i+l/2,d===55||d===33?5406599:d>=28&&d<=32||d===52?9148746:9462592)
 if(window.__ice?.grove&&![10,26,28,29,30,32,33,36,52,55,57,58,59,60,61].includes(d))low.setDrawRange(0,0)
 return low
}""")
    # Keep furniture, signs and the gallery preview on their own material.
    edit("function em(n,e){",part('stops')+"\nfunction em(n,e){")
    def game(old,replacement):
        edit(old,"if(game179){"+replacement+"}else{"+old+"}")
    game("for(let z=-1;z<2;z++)S(.78*z,.49,2.54,.8,.83,.8,z?13936196:12092994)","for(let j=-1;j<2;j++)sheaf179(w,.78*j,.145,2.54,.94)")
    game("S(2.4,.51,3.05,1,1,1,13738825),w(3,2.4,1.23,3.05,1.22,.58,1.22,14725972)","""const a=z*2.65,h=(e.base(m+v*a+x*3.05,g-x*a+v*3.05)-_)/.082
 sheaf179(w,a,h,3.05,1.28)""")
    game("for(let z=0;z<4;z++)w(1,0,.26+z*.16,3,1.61-z*.15,.36,.91,7819570)","wood179(w,-.38,.152,2.72,4)")
    begin='for(let d1=0;d1<6;d1++)S(z*(2.16'
    game(s[s.index(begin):s.index('}else if(p==="fish"){for(let d1=0;d1<3')],"""const a=z*2.44,d=2.65,h=(e.base(m+v*a+x*d,g-x*a+v*d)-_)/.082
 wood179(w,a,h,d)""")
    # Discard only the decorative lookout stones. Keep RNG for other roads.
    edit('else for(let d1=0;d1<8;d1++)w(1,z*(2+i()),','else if(game179){for(let k=0;k<24;k++)i()}else for(let d1=0;d1<8;d1++)w(1,z*(2+i()),')
    begin='for(let j=0;j<6;j++)B(1,Math.sin(j*2)'
    game(s[s.index(begin):s.index('}else{for(let j=0;j<5;j++){let X=j*.18;')],"lantern179(B)")
    edit('B(2,.92,.82,.12,.39,.48,.39,11170111)',"""B(2,.92,.82,.12,.39,.48,.39,11170111)
 if(game179){B(2,.92,1.104,.12,.026,.19,.026,0x765431)
 for(const h of [.69,.98])B(2,.92,h,.12,.41,.035,.41,0x4e4438)}""")
    edit('w(1,1.46+z%3*.38,.24+Math.floor(z/3)*.33,1.46,.51,.54,.56,z%2?10778183:13737056);',"""{
 const A=1.46+z%3*.41,D=1.46+Math.floor(z/3)*.42
 if(game179){
  w(1,A,.32,D,.465,.46,.478,z%2?12421958:13737056)
  S(A,.508,D,.112,.08,.112,0x81552e)
  w(3,A,.576,D,.184,.124,.169,0xd2ad6c,Math.PI)
 }else w(1,1.46+z%3*.38,.24+Math.floor(z/3)*.33,1.46,.51,.54,.56,z%2?10778183:13737056)
}""")
    edit('z%2&&w(1,d1,.71,1.48,.113,.316,.076,11187118,-.15)',"""z%2&&w(1,d1,.71,1.48,.113,.316,.076,11187118,-.15)
 if(game179&&z%2){
  w(3,d1-.021,.87,1.48,.131,.127,.048,0x637a79,3.29)
  w(1,d1+.041,.634,1.448,.028,.03,.023,0x30342d)
  S(d1,1.109,1.48,.009,.458,.009,0xc5a775)
 }""")
    # Smaller, tapered stubble on the massed fields. No new per-frame work.
    edit('let dx=Math.cos(ang)*.079,dz=Math.sin(ang)*.079',"""const radius=window.__ice?.grove ? .038 : .079
   let dx=Math.cos(ang)*radius,dz=Math.sin(ang)*radius""")
    edit('else for(let k=0;k<6;k++)fruit(x+F(-.135,.135),y+h*F(.74,1.27),d+F(-.127,.13),.054,.043,.058,k%3?0xf1db8a:0xf3b689)', 'else for(let k=0;k<18;k++)R() // Retain the grove layout without floating dots')
    # The base of each reed follows the bank, even on a steep slope.
    game('S(g1,a1/2,p1,.032,a1,.032,9343041),w(1,g1,a1,p1,.067,.24,.082,15519118,.3)',"""const q=(e.base(m+v*g1+x*p1,g-x*g1+v*p1)-_)/.082
 w(6,g1,q,p1,.62,a1,.62,0xffffff,0,0,d1*2.4)""")
    edit("if(game179)s.push(plant179('tea'),plant179('rice'))","if(game179)s.push(plant179('tea'),plant179('rice'),plant179('reed'))")
    edit("M.name=S===4?'茶山 · 茶树':'稻香驿 · 稻行'", "M.name=['茶山 · 茶树','稻香驿 · 稻行','芦湾 · 岸苇'][S-4]")
    return s.replace('V1.78.0','V1.79.0'),changes
if __name__=='__main__':
    src,dst=sys.argv[1:]
    result,changes=patch(Path(src).read_bytes().decode())
    if dst=='--edits':print(json.dumps(changes,ensure_ascii=False))
    else:
        if Path(src).resolve()==Path(dst).resolve():raise ValueError('Provide a different output path')
        Path(dst).write_bytes(result.encode())
