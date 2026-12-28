import {campusPlan,flights,guides} from './yuelu-plan.js'
const academy={tile:0x454c51,tip:0x292f35,wood:0x432920,gold:0xb98a40,red:0x612319,teal:0x49372c,white:0xf4ecd6}
const temple={tile:0xd08636,tip:0x773820,wood:0x461f19,gold:0xe5b249,red:0x9c271e,teal:0x214c47,white:0xeee2c3}
export function campus(id){
 const scholar=id===8,colors=scholar?academy:temple
 return {scholar,colors,guide:guides[id],name:scholar?'岳麓书院':'古麓山寺',
  intro:scholar?'左侧为南园，右侧为文庙。沿正中的庭院向西望去，是讲堂与御书楼。':'从石象守护的山门开始，越过放生池，沿石阶登上观音阁前的松坪。',
  palette:[['roof',scholar?'青灰瓦':'琉璃瓦',colors.tile],['flag','柱漆',colors.red],['paint','木作',colors.wood],['wall','墙身',scholar?colors.white:0xb24430]],
  plan:()=>campusPlan(scholar),build:kit=>buildCampus(kit,scholar)}
}
function buildCampus(kit,school){
 const {gateOnly,shut,plan,C,rnd,tint,put,ball,box,post,ring,line,path,face,plaque,roof,lantern,col,figure,lotus}=kit
 const {ground,half,deck,box:block}=plan,pm=[-1,1],{sin,cos,PI}=Math
 const stone=0x9a998c,basalt=0x616569,brick=0x757a78,wall=school?C.white:0xb24430,ink='#171e24',gold='#f5d99a'
 const sign=(x,y,z,w,h,t,bg=ink,fg=gold)=>plaque(x,y,z,w,h,t,bg,fg,h>w)
 const beam=(x,y,z,w,h,d,c=C.wood)=>box(x,y,z,w,h,d,c)
 function pier(x,y,z,h,r=.2,c=C.red){
  col(x,y,z,h,r,c);block(x,z,r*2.2,r*2.2,y+h,y)
 }
 function slab(x,z,w,d,y,h,c){
  box(x,y+h/2,z,w,h,d,c);block(x,z,w,d,y+h,y)
 }
 function arch(x,y,z,r,u,h,color){
  const at=(a,b)=>[x+r*cos(a),y+u+r*sin(a),b]
  for(let j=0;j<28;j++){
   const a=j*PI/28,b=(j+1)*PI/28
   for(const f of [z-.18,z+.18])face(at(a,f),at(b,f),[x+r*cos(b),h,f],[x+r*cos(a),h,f],color)
   face(at(a,z+.18),at(a,z-.18),at(b,z-.18),at(b,z+.18),stone)
   line(at(a,z+.2),at(b,z+.2),.095,stone)
  }
  block(x,z,2*r,.4,h,y+u+r*.76,false)
 }
 function rail(x,y,z,w,along=false,c=stone){
  const n=Math.ceil(w/1.65),p=t=>[x+(along?0:t),z+(along?t:0)]
  for(let i=0;i<=n;i++){
   const [a,b]=p(w*(i/n-.5))
   box(a,y+.51,b,.19,1.02,.19,c);ball(a,y+1.08,b,.13,.135,.13,c)
  }
  for(const h of [.2,.76])box(x,y+h,z,along?.12:w,.115,along?w:.12,c)
  for(let i=0;i<n;i++){
   const [a,b]=p(w*((i+.5)/n-.5))
   box(a,y+.49,b,along?.08:w/n,.46,along?w/n:.08,tint(c,1.07))
  }
  block(x,z,along?.16:w,along?w:.16,y+1.17,y)
 }
 function steps(x,z,w,d,h,y,n){
  for(let k=0;k<n;k++){
   const a=z+(k+.5)*d/n,b=h*(1-k/n)
   box(x,y+b/2,a,w,b,d/n+.012,k%2?stone:0xa39f92)
   deck(x,a,w,d/n+.01,y+b+.026)
  }
  for(const s of pm){
   const a=x+s*w/2
   line([a,y+h+.28,z],[a,y+.28,z+d],.19,stone)
   block(a,z,.24,.24,y+h+.36,y)
  }
 }
 function paving(z1,z2,y){
  // Cut paving at the pond banks so the pool is visible and solid ground
  // and collision use the same boundary.
  const zs=[z1,z2,...plan.ponds.flatMap(([,a,z,w,d])=>[z-d/2,z+d/2]).filter(z=>z>z1&&z<z2)].sort((a,b)=>a-b)
  for(let j=1;j<zs.length;j++){
   const a=zs[j-1],b=zs[j];let left=-half
   if(b-a<.01)continue
   const strip=(l,r)=>{
    if(r<=l)return
    const w=r-l,d=b-a
    box(l+w/2,y-.52,a+d/2,w,1.08,d,school?0xa4a39a:0xaaa295)
    // Offset joints, individual stone variation and moss along the margins.
    const n=Math.ceil(d/1.6)
    for(let i=0;i<n;i++){
     const f=a+d*(i+.5)/n
     for(let p=l;p<r-.02;){
      const len=Math.min(r-p,p===l&&i%2?1.45:2.9)
      if(len>.035)box(p+len/2,y+.024,f,len-.026,.02,d/n-.022,tint(school?0xaaa9a0:0xb5afa0,.87+rnd()*.15))
      p+=len
     }
    }
   }
   for(const [x,py,z,w,d] of [...plan.ponds].sort((u,v)=>u[0]-v[0])){
    if(Math.abs((a+b)/2-z)>=d/2)continue
    strip(left,x-w/2);left=x+w/2
   }
   strip(left,half)
  }
 }
 function pond(x,z,w,d){
  const y=ground(z)
  plan.ponds.push([x,y-.31,z,w,d])
  for(const s of pm){
   box(x+s*w/2,y-.25,z,.4,.77,d,stone);box(x,y-.25,z+s*d/2,w,.77,.4,stone)
  }
  for(let k=0;k<w*d*.17;k++){
   const a=x+(rnd()-.5)*(w-1),b=z+(rnd()-.5)*(d-1)
   post(a,y-.27,b,.13+.31*rnd(),.03,k%2?0x58864d:0x3c7042)
   if(!(k%8))lotus(a,y-.17,b,.21,0xe49098)
  }
 }
 function bridge(x,z,w,d,along=true){
  const y=ground(z)
  box(x,y-.19,z,w,.56,d,stone);deck(x,z,w,d,y+.115)
  for(const s of pm)rail(x+(along?s*w/2:0),y+.1,z+(along?0:s*d/2),along?d:w,along)
 }
 function surround(x,z,w,d,y,h,paint=wall){
  slab(x,z,w,d,y,h,paint)
  box(x,y+.4,z,w+.08,.78,d+.08,brick)
  box(x,y+h,z,w+.45,.17,d+.45,C.tip)
  box(x,y+h+.19,z,w+.18,.21,d+.18,C.tile)
  const n=Math.ceil(Math.max(w,d)/.44)
  for(let i=0;i<n;i++){
   const f=(i+.5)/n-.5
   put('post',x+(w>d?w*f:0),y+h+.12,z+(d>w?d*f:0),.105,1.1,.105,C.tile,PI/2,w>d?0:PI/2)
  }
 }
 function tree(x,z,h,type='green',outside=false,y=ground(z)){
  const maple=type==='maple',pine=type==='pine',autumn=type==='ginkgo'
  const base=pine?0x244932:maple?0xa84823:autumn?0xd99a26:0x426137
  const trunk=pine?0x564634:0x504332,r=h*(pine?.049:.034),bend=(rnd()-.5)*h*.16
  post(x,y+h*.16,z,r,h*.32,trunk,'cup')
  const mid=[x,y+h*.30,z]
  line(mid,[x+bend,y+h*.78,z+.28],r*.61,trunk)
  if(!outside)block(x,z,r*1.9,r*1.9,y+h*.7,y)
  for(let j=0;j<(outside?5:10);j++){
   const a=j*2.39,rad=(1-j/15)*h*(pine?.37:.255)
   const X=x+bend*.7+cos(a)*rad,Z=z+sin(a)*rad,Y=y+h*(.57+j*.044)
   if(!outside){
    const elbow=[x+cos(a)*rad*.69,y+h*(.42+j*.036),z+sin(a)*rad*.69]
    line([x+bend*j*.04,y+h*(.31+j*.033),z],elbow,r*.39,trunk)
    line(elbow,[X,Y,Z],r*.22,trunk)
   }
   for(let k=0;k<(outside?2:8);k++){
    const v=(outside?.32:(k?.092:.159))*h*(.8+rnd()*.4)
    const b=k?rnd()*PI*2:0,m=k?h*.154*rnd():0
    put('leaf',X+m*cos(b),Y+(rnd()-.5)*h*.095,Z+m*sin(b),v*1.18,v*(pine?.42:.9),v,tint(base,(.65+.08*j)*(.73+rnd()*.73)),.16,b,.12)
   }
  }
  if(outside)return
  for(let i=0;i<6;i++){
   const a=i*PI/3
   line([x,y+.89,z],[x+r*2*cos(a),y+.05,z+r*2*sin(a)],r*.37,trunk)
  }
  if(maple||autumn)for(let k=0;k<110;k++){
   const a=x+(rnd()-.5)*h*.92,b=z+(rnd()-.5)*h*.7
   if(!plan.water(a,b))put('leaf',a,ground(b)+.055,b,.061,.017,.118,tint(base,.78+rnd()*.72),0,rnd()*PI)
  }
 }
 function hedge(x,z,w,d){
  const y=ground(z)
  box(x,y+.12,z,w,.23,d,brick);box(x,y+.25,z,w-.23,.11,d-.23,0x697d3b)
  for(let i=0;i<w*d*.8;i++)put('leaf',x+(rnd()-.5)*(w-.5),y+.58,z+(rnd()-.5)*(d-.5),.61,.38+rnd()*.29,.6,tint(0x547434,.64+rnd()*.76),0,rnd()*PI)
  block(x,z,w,d,y+1,y)
 }
 function lattice(x,y,z,w,h){
  box(x,y+h/2,z,w,h,.105,C.wood)
  box(x,y+.60*h,z+.058,w-.19,h*.64,.06,0x231f1b)
  const n=Math.ceil(w/.21)
  for(let i=0;i<n;i++)beam(x+w*((i+.5)/n-.5),y+.6*h,z+.13,.044,h*.67,.07)
  for(let i=0;i<7;i++)beam(x,y+h*(.29+.1*i),z+.14,w,.042,.059)
  box(x,y+.155*h,z+.067,w*.8,h*.18,.071,C.red)
 }
 function desk(x,y,z,w=2,tea=false){
  slab(x,z,w,.92,y,.76,C.wood)
  box(x,y+.76,z,w+.22,.13,1.01,0x744730)
  for(let j=0;j<4;j++)box(x-.23,y+.86+j*.049,z,.64,.045,.44,j%2?C.cream:0x2f465e,0,.1)
  post(x+.54,y+1,z,.12,.32,tea?0xebddbc:0x39362c)
  if(!tea)for(const s of pm)line([x+.54,y+1,z],[x+.54+s*.12,y+1.51,z+.04],.023,C.wood)
  box(x,y+.29,z-.89,.75,.54,.56,0x5a3422);block(x,z-.89,.75,.56,y+.57,y)
 }
 function shelf(x,y,z,w){
  slab(x,z,w,.76,y,2.85,C.wood)
  for(let j=0;j<4;j++){
   for(let k=0;k<Math.floor(w/.17)-1;k++){
    const a=x-w/2+.18+k*.17
    const h=.37+.19*rnd()
    box(a,y+.12+j*.65+h/2,z+.43,.156,h,.29,[0x354958,0x685a44,0xbd9963,0x646957][k%4])
    box(a,y+.4+j*.65,z+.588,.051,.17,.014,0xe0d6b8)
   }
   beam(x,y+.13+j*.65,z+.44,w,.07,.31)
  }
 }
 // Main buildings have a traversable front bay and circulation behind the altar.
 function hall(name,x,z,w,d,h,kind='study',rise=.48){
  const g=ground(z),y=g+rise,f=z+d/2,b=z-d/2,H=y+h
  const teaching=kind==='lecture',library=kind==='library',buddha=kind==='buddha',guanyin=kind==='guanyin'
  const bays=teaching?7:w>=19?5:3
  const tone=kind==='confucius'?0x8d251e:wall
  plan.rooms.push([name,x,f-2.5])
  box(x,g+rise/2,z,w+1.7,rise,d+1.6,basalt)
  box(x,y-.06,z,w+1.8,.13,d+1.75,stone)
  deck(x,z,w+1.8,d+1.75,y+.023)
  steps(x,f+.84,w*.44,Math.max(1.54,rise*2.25),rise,g,Math.ceil(rise/.17))
  for(const s of pm){
   slab(x+s*w/2,z+.04,.3,d,y,h,tone)
   slab(x+s*w*.36,b,w*.28,.29,y,h,tone)
   const open=teaching||buddha||library||kind==='maitreya'||guanyin
   if(!open)slab(x+s*w*.18,b,w*.17,.31,y,h,tone)
   const gap=guanyin?1.5:teaching?3.8:2
   const a=x+s*(w/4+gap/2),l=w/2-gap
   slab(a,f-1.66,l,.36,y,h,tone)
   box(a,y+.42,f-1.66,l,.85,.41,brick)
   if(guanyin){
    ring(a,y+2.8,f-1.43,1.32,C.tip)
    put('post',a,y+2.8,f-1.454,1.27,.066,1.27,0x271f19,PI/2)
    for(let k=-4;k<=4;k++)for(const j of [0,1]){
     const u=k*.26,v=Math.sqrt(1.55-u*u)
     box(a+j*u,y+2.8+(1-j)*u,f-1.39,j?.06:v*2,j?v*2:.06,.059,C.wood)
    }
   }else{
    const n=Math.ceil(l/2.08)
    for(let i=0;i<n;i++)lattice(a+l*((i+.5)/n-.5),y+.34,f-1.42,l/n-.07,h*.75)
   }
   for(const t of pm)pier(x+s*w*.335,y,z+t*d*.212,h,.19,school?C.wood:stone)
   if(!school)lantern(x+s*w*.33,H-1.21,f+.42)
  }
  if(guanyin)arch(x,y,f-1.66,1.5,2.42,H,tone)
  else box(x,H-.44,f-1.66,Math.min(w,8),.85,.38,tone)
  slab(x,b,w*.24,.31,y,h,tone)
  for(let k=0;k<=bays;k++)pier(x+w*(k/bays-.5),y,f,h,.226,school?C.wood:stone)
  beam(x,H-.27,f,w+.92,.56,.48,C.red)
  for(let j=-5;j<=5;j++){
   const u=x+w*j/11
   beam(u,H-.09,z,.19,.35,d+1.63)
   beam(u,H-.29,f+.255,w/12,.26,.05,school?0x824431:C.teal)
  }
  beam(x,H+.14,z,w+1,.28,d+1)
  block(x,z,w+3,d+3,H+8,H-.68,false)
  const two=library||buddha
  roof(x,H+.28,z,w+3.4,d+3.2,two?2.1:Math.min(3.65,w*.18))
  if(two){
   const up=library?4.96:3.65
   box(x,H+up*.5+1,z,w*.86,up,d*.84,C.red)
   for(let i=-5;i<=5;i++)lattice(x+w*.075*i,H+1.69,z+d*.42,w*.071,up-1.12)
   beam(x,H+1.93,z+d*.435,w*.93,.26,1.2)
   for(let i=-20;i<=20;i++)beam(x+w*.022*i,H+2.37,z+d*.44+.39,.065,.86,.07)
   beam(x,H+2.78,z+d*.44+.39,w*.9,.1,.14)
   roof(x,H+up+1.12,z,w+1.04,d+1.1,library?3.7:4.26)
   for(const s of pm)for(const t of pm)pier(x+s*w*.46,y,z+t*d*.43,h,.22,school?C.wood:stone)
  }
  const label=teaching?'學達性天':name
  const lw=Math.min(w*.52,label.length*1.02+1.01),fz=f+.39
  sign(x,H-.79,fz,lw,1.28,label,teaching?'#352633':ink)
  if(library){
   sign(x,H+4.4,z+d*.42+.27,1,2.63,'御書樓')
   shelf(x,y,b+.91,w*.31)
  }
  if(teaching){
   sign(x,H-1.02,z+.5,4.2,1.12,'道南正脈','#8b391b')
   const a=z-2.1
   box(x,y+2.75,a-1.56,9.1,5.5,.28,C.wood)
   block(x,a-1.56,9.1,.28,y+5.5,y)
   box(x,y+2.81,a-1.39,8.12,3.92,.08,C.white)
   for(let i=-22;i<=22;i++)for(let j=0;j<17;j++){
    const len=.05+rnd()*.074
    if(j===0||j<4&&!(i%6))continue
    for(let q=0;q<3;q++)box(x+i*.166+.013*sin(j*i+q),y+1.23+j*.19+q*.044,a-1.34,len,.022,.016,0x57493e,0,0,.21*sin(q+j+i))
   }
   box(x,y+.17,a,7.8,.34,3.32,C.wood);deck(x,a,7.8,3.32,y+.37)
   for(const s of pm){
    desk(x+s*1.54,y+.34,a+.24,2.53)
    for(const t of pm)sign(x+s*(w*.32+t*1.11),y+2.68,f-1.16,1.78,2.68,(s>0?(t>0?'忠':'孝'):(t>0?'廉':'節')),ink,'#ece3d3')
    lantern(x+s*4.7,H-1.31,z+3.5)
   }
  }else if(buddha||guanyin||kind==='maitreya'){
   slab(x,z-1,w*.58,d*.33,y,1.08,0x662f21)
   box(x,y+1.09,z-1,w*.59,.14,d*.34,C.gold)
   if(buddha){
    for(const i of [-1,0,1])figure(x+i*4.66,y+1.18,z-1,i?2.02:2.29,'金佛')
    for(const s of pm){
     for(let i=0;i<12;i++)for(let j=0;j<5;j++){
      const X=x+s*(w/2-.37),Z=z+i*1.16-7
      box(X,y+j*.96+.97,Z,.38,.92,1.08,C.wood)
      ball(X-s*.21,y+j*.96+.96,Z,.21,.32,.24,C.gold)
      ball(X-s*.2,y+j*.96+1.26,Z,.14,.15,.14,C.gold)
     }
    }
   }else{
    figure(x,y+1.18,z-1,guanyin?1.82:1.42,guanyin?'菩薩':'弥勒',guanyin)
    for(const s of pm)figure(x+s*w*.2,y+1.18,z-1,1.06,guanyin?'侍':'天王',true)
   }
  }else if(kind==='confucius'||kind==='shrine'){
   slab(x,z-1,w*.49,1.44,y,1.23,C.wood)
   sign(x,y+h*.49,z-1,1.04,h*.51,kind==='confucius'?'至聖先師孔子神位':name,'#641c14')
   for(const s of pm)for(const q of [1,2])post(x+s*1.22*q,y+1.47,z-.74,.204,.49,0x5a5942,'cup')
  }else if(kind==='bell'||kind==='drum'){
   if(kind==='bell'){
    post(x,y+2.61,z,1.14,2.36,0x485047,'cup')
    for(const j of [1.51,1.74,3.48])post(x,y+j,z,j>3?.91:1.17,.073,C.gold)
    post(x,y+4.32,z,.096,1.31,C.wood)
   }else{
    put('post',x,y+2.23,z,1.19,1.96,1.19,C.red,PI/2)
    put('post',x,y+2.23,z+1,1.12,.1,1.12,C.cream,PI/2)
    for(const s of pm)post(x+s*.8,y+.84,z,.12,1.68,C.wood)
   }
   block(x,z,2.41,2.38,y+4.1,y)
  }else{
   if(kind!=='dining')for(const s of pm)shelf(x+s*w*.253,y,b+.79,w*.39)
   if(library)for(const s of pm)for(const q of pm)shelf(x+s*5.5,y,z+q*2.25,4)
   else for(const s of pm)for(const i of [-1,1])desk(x+s*w*.197,y,z+i*d*.142,kind==='dining'?3.77:1.94,kind==='dining'||kind==='tea')
  }
 }
 function corridor(x,a,b){
  const z=(a+b)/2,n=Math.ceil((b-a)/4)
  box(x,.11,z,3.72,.18,b-a,stone);deck(x,z,3.72,b-a,.23)
  for(const s of pm){
   for(let j=0;j<=n;j++)pier(x+s*1.44,.18,a+(b-a)*j/n,3.35,.13,C.wood)
   beam(x+s*1.44,3.44,z,.24,.31,b-a)
   for(let j=0;j<7;j++)box(x+s*(j+.5)*.31,4.42-j*.135,z,.38,.17,b-a,C.tile,0,0,-s*.41)
  }
  block(x,z,4.37,b-a,4.6,3.18,false)
 }
 function pavilion(x,z,w,h,g=ground(z)){
  box(x,g+.1,z,w,.24,w,stone);deck(x,z,w,w,g+.24)
  for(const s of pm)for(const k of pm)pier(x+s*(w/2-.5),g+.22,z+k*(w/2-.5),h,.17)
  roof(x,g+h+.25,z,w+1.55,w+1.55,2.83,C.tile,true)
  block(x,z,w+1,w+1,g+h+4,g+h-.26,false)
 }
 function academyGate(z,w,name,verse,h=5.46){
  const f=z+1.3,base=verse?1.26:0
  if(verse){
   // The street supplies its own approach steps. Cut back the centre landing.
   if(gateOnly){
    box(0,base/2,z-.94,24.2,base,2.56,brick)
    for(const s of pm)box(s*7.09,base/2,z+1.28,10.02,base,1.88,brick)
   }else{
    box(0,base/2,z,24.2,base,4.44,brick)
    deck(0,z,24.2,4.44,base+.03)
   }
   if(!gateOnly)steps(0,z+2.22,6.1,3.29,base,0,8)
   if(!gateOnly)for(let j=0;j<8;j++){
    const y=base*(1-j/8),b=z-2.22-(j+.5)*.38
    box(0,y/2,b,6.1,y,.39,stone)
    deck(0,b,6.1,.39,y+.03)
   }
   for(const s of pm){
    block(s*7.62,z+2.28,9,.18,base+.28)
    block(s*7.62,z-2.28,9,.18,base+.28)
    block(s*12.1,z,.17,4.4,base+.28)
    slab(2.58*s,z+1.42,1.28,.77,base,4.8,0x202023)
    pier(s*4.1,base,z+1.87,h-base,.27,stone)
    slab(s*3.34,z+2.31,.56,.47,base,.59,stone)
    put('post',s*3.34,base+.73,z+2.47,.38,.37,.38,stone,PI/2)
    ring(s*3.34,base+.73,z+2.68,.299,0xc3b899)
    if(!gateOnly)hedge(7*s,z+3.56,6.31,2.07)
   }
  }
  for(const s of pm){
   if(z===15){
    for(const [mid,len] of [[3.33,2.02],[8.45,3.1]]){
     slab(s*mid,z,len,1.16,0,h,C.white)
     box(s*mid,.38,z,len,.76,1.28,brick)
    }
    box(s*5.62,h-.68,z,2.58,1.36,1.16,C.white)
    block(s*5.62,z,2.58,1.16,h,h-1.36,false)
    for(const q of pm)beam(s*5.62+q*1.22,1.73,z+.56,.16,3.46,.16)
    beam(s*5.62,3.45,z+.62,2.64,.17,.18)
   }else{
    slab(s*(w/4+1.16),z,w/2-2.32,1.16,0,h,C.white)
    box(s*(w/4+1.16),.52,z,w/2-2.32,1.32,1.04,brick)
   }
   for(const t of [.32,.48])pier(s*w*t,0,f,h,.214,C.wood)
   beam(s*2.38,2.44,z+.63,.34,4.88,.49,C.red)
   if(verse)sign(s*2.58,base+1.93,z+1.83,.91,3.35,verse[s===1?0:1],'#ede6cf',ink)
   if(verse){
    const a=s*w*.297
    beam(a,h-.71,f+.48,.08,1,.08)
    box(a,h-1.27,f+.48,.39,.55,.39,C.cream)
    for(const b of pm){
     box(a,h-1.27+b*.31,f+.48,.51,.09,.51,C.wood)
     beam(a+b*.18,h-1.27,f+.69,.049,.57,.05)
    }
   }else lantern(s*w*.297,h-1.06,f+.48)
   for(let k=0;k<4;k++)beam(s*(2.74+k*.25),h-.46+k*.14,f,.32,.27,1.46,C.red)
  }
  if(gateOnly)shut(0,z,2.32,base,h-1.2,0x583122)
  box(0,h-.61,z,4.74,1.22,1.15,C.white)
  beam(0,h-.57,z+.72,5.01,1.54,1.27,C.red)
  for(let k=-7;k<=7;k++)beam(k*.345,h-1.24,z+.63,.081,.15,1.46)
  beam(0,h-.23,f,w,.44,.31,C.red)
  sign(0,h-.93,f+.22,4.42,1.36,name,'#101c30')
  roof(0,h+.11,z,w+2.97,5.54,2.36)
  block(0,z,w+2.9,5.55,h+3,h-1.52,false)
 }
 function mainGate(){academyGate(31,24,'岳麓書院',['惟楚有材','於斯為盛'],6.94)}
 function academyYard(){
  pond(0,-34,21,12);bridge(0,-34,4.71,12)
  pond(-41,-42,26,28);bridge(-41,-32.6,3.37,9.33)
  pavilion(-41,-41,8.24,4.18,0)
  sign(-41,3.37,-37.23,3.11,.96,'吹香亭')
  for(let j=0;j<44;j++){
   const x=-41+(rnd()-.5)*21,z=-43+(rnd()-.5)*22
   if(Math.abs(x+41)>6)put('leaf',x,-.36,z,.54+rnd()*1.27,1.41*rnd(),1.08,basalt,.48,rnd(),.2)
  }
  pond(-35,53,20,13)
  paving(-78,83,0)
  academyGate(64,20,'千年學府')
  mainGate()
  academyGate(15,20,'名山壇席',null,4.84)
  for(const s of pm)surround(s*(10+half)/2,64,half-10,.5,0,2.87)
  // Open theatre with the stage raised between two narrow staircases.
  box(0,.64,48,12.7,1.28,8.5,stone);deck(0,48,12.7,8.5,1.31)
  for(const s of pm){
   steps(s*5.1,52.25,2.44,2.89,1.25,0,8)
   for(const t of pm)pier(s*4.28,1.28,48+t*3.24,4.11,.26,stone)
   for(const k of pm)beam(s*4.32,5.08,48+k*3.38,2.25,.44,.42)
  }
  block(0,52.34,7.32,.26,1.32)
  beam(0,5.12,51.31,10.3,.56,.49,C.red)
  roof(0,5.53,48,13.38,10.4,3.42)
  sign(0,4.9,51.62,3.11,1,'赫曦臺')
  block(0,48,13.34,10.4,9.1,4.51,false)
  for(const s of pm){
   corridor(s*12.9,-16,30)
   corridor(s*12.9,-63,-29)
   hedge(s*6.44,23,7.34,8.24)
   hedge(s*7.87,7.5,4.94,7)
   hedge(s*6.74,-21.47,6,8)
   tree(s*8,7,12,s===1?'ginkgo':'green')
   tree(s*6.73,-22,10.3)
   tree(s*8,-41,9.61)
   tree(s*9.5,43,10,'ginkgo')
   for(const z of [20,25,36,55])tree(s*16,z,7.8+rnd()*3,z===25?'maple':'green')
  }
  hall('讲堂',0,-8.5,21.3,14,5.36,'lecture',.68)
  hall('御書樓',0,-54,20,15,5.6,'library',1.26)
  hall('教學齋',-22,8,12,13,4)
  hall('半學齋',22,8,12,13,4)
  hall('湘水校經堂',22,-12,12.2,13,4.36)
  hall('百泉軒',-24,-17,14,11,4.28,'tea')
  hall('濂溪祠',23,-34.5,12,11,4,'shrine')
  hall('六君子堂',23,-51,12,9,4.22,'shrine')
  hall('船山祠',23,-65,12,9,4,'shrine')
  // The Confucian temple has its own parallel entrance and forecourt.
  surround(32,0,.64,39,0,3.37)
  for(const t of [0,1]){
   const z=t?7:25
   for(const s of pm)for(const r of [2.34,6.57]){
    const u=s*r+45
    pier(u,0,z,5.58,r===2.34?.27:.204,t?C.red:stone)
    post(u,5.96,z,.29,1.35,stone,'cup')
   }
   for(const j of [-1,0,1]){
    const u=45+j*4.47,H=j?4.31:5.42
    beam(u,H-.53,z,4.62,1.2,.41,t?C.red:stone)
    if(!j)sign(u,H-.62,z+.22,3.44,.93,t?'大成門':'櫺星門')
    if(t)roof(u,H+.45,z,5.41,4.13,1.48)
   }
   block(45,z,15,3.97,8,3.14,false)
  }
  hall('大成殿',45,-18,18,12,5.48,'confucius',1)
  pond(45,17,14,7);bridge(45,17,3.48,7)
  for(const s of pm)for(const z of [-6,1,12,22,32])tree(45+s*9,z,9,z===1?'ginkgo':'green')
  for(const s of pm)for(let j=0;j<10;j++)tree(-23+s*(3+rnd()*1.51),-69+j*3.96,8+rnd()*2,j%3?'green':'maple')
  for(const s of pm){
   hedge(s*16.3,73.46,18.46,6.54)
   for(const x of [10.2,16.34,22.27,29.17,36.63,43.62])tree(x*s,74,11+rnd()*3,x===10.2?'ginkgo':'green')
   for(const x of [10,17,24])tree(x*s,61,9+rnd()*2)
   for(const x of [29,52])hedge(s*x,43,5.3,19)
  }
  for(let j=0;j<80;j++){
   const x=-53+rnd()*17,z=-22+rnd()*54,h=5+rnd()*4
   line([x,0,z],[x+.4,h,z],.065,0x607134)
   for(let k=0;k<6;k++)put('leaf',x+rnd(),h-rnd()*2,z+.72*sin(k),.86,.23,.27,0x577732,-.34,k,.31)
  }
  for(const s of pm)surround(s*half,2,.52,160,0,3)
  surround(-41,-77.5,34,.59,0,3.2);surround(19,-77.5,78,.59,0,3.2)
  roof(-22,4.1,-77,7,4,1.8);sign(-22,3.42,-76.71,2.7,.94,'西門')
  for(const s of pm)pier(-22+s*2,0,-77,4,.19)
  block(-22,-77,7,4,6.4,3.03,false)
  for(const [x,z] of [[-45,9],[-43,-10],[-37,34],[33,41],[39,49],[46,39],[42,59],[46,-49],[38,-62]]){
   tree(x,z,12,'ginkgo');hedge(x,z,6.45,5.7)
  }
 }
 function elephant(x,z,s){
  const c=0x938a75
  slab(x,z,2.02,3,0,.5,basalt)
  block(x,z,2,3.76,2.98)
  ball(x,1.84,z,.86,1,1.34,c)
  for(const a of pm){
   for(const b of pm)post(x+a*.51,1.04,z+b*.75,.245,1.17,c)
   ball(x+a*.57,2.1,z+.89,.34,.56,.25,0x827b67)
   ball(x+a*.33,2.23,z+1.42,.06,.055,.068,C.black)
   line([x+a*.31,1.85,z+1.48],[x+a*.48,1.55,z+1.92],.059,C.cream)
  }
  ball(x,2.17,z+1,.63,.68,.63,c)
  const trunk=[[0,2.15,1.51],[0,1.78,1.64],[0,1.25,1.68],[-s*.08,.93,1.83],[-s*.26,1.06,1.92]]
  path(trunk.map(([u,y,v])=>[x+u,y,z+v]),.142,c)
  for(const [u,y,v] of trunk)ball(x+u,y,z+v,.152,.16,.152,c)
  box(x,2.72,z,1.23,.24,1.37,basalt)
  post(x,3.01,z,.53,.46,stone,'cup')
 }
 function monasteryGate(){
  const z=64,blue=0x78838b
  for(const s of pm){
   if(!gateOnly){
    surround(s*24.5,z,29,.57,0,3.83)
    tree(s*14.22,69,14.8,s===1?'ginkgo':'green')
    tree(s*16.2,59,14.6)
   }
   elephant(s*10.52,66.74,s)
   for(const k of [3.02,8.7]){
    slab(k*s,z,k>5?2.71:2.05,1.48,0,k>5?7.41:9.28,blue)
    for(const y of [.32,4.94,5.28,7.1])box(k*s,y,z,2.15,.18,1.65,basalt)
   }
   sign(3.02*s,2.66,z+.84,.86,3.92,s===1?'漢魏最初名勝':'湖湘第一道場','#b4ad93','#214937')
  }
  for(const j of [-1,0,1]){
   const x=j*5.71,H=j?7.42:10.34,W=j?5.82:8.13,r=j?1.65:2
   arch(x,0,z,r,2.55,H,blue)
   if(gateOnly)shut(x,z,r,0,2.55+r,0x782d22)
   for(const s of pm)box(x+s*(W/4+r/2),H*.5,z,W/2-r,H,1.02,blue)
   for(const y of [H-.28,H-2.36,H-2.1])beam(x,y,z+.57,W,.145,.38,0x564835)
   box(x,H-1.24,z+.55,W-.37,1.6,.19,0xe0d2ae)
   if(!j){
    sign(0,6.82,z+.84,6.28,1.79,'古麓山寺','#645238','#edda9f')
    box(0,5.4,z+.72,7.84,.25,.28,C.gold)
   }
   for(let k=-5;k<=5;k++){
    const u=x+k*W*.078
    put('ball',u,H-1.21,z+.68,.132,.42,.105,[0x675a40,C.teal,0x8b4932][(k+6)%3],0,0,k*.27)
    ball(u,H-.86,z+.7,.14,.15,.134,0x98835c)
   }
   for(const s of pm)for(let k=0;k<25;k++){
    const a=(k-12)*.112
    ball(x+s*(W*.21+a*.94),H-1.94+.14*sin(a*5),z+.726,.1,.087,.085,C.gold)
   }
   roof(x,H,z,W+.18,2.08,.81,0x504f42,false,false)
   if(!j)for(let i=0;i<5;i++)post(0,H+.99+i*.35,z,.37-.05*i,.38,0xa58646,'cup')
  }
 }
 function monasteryYard(){
  pond(0,51,20,10);bridge(0,51,4.33,10)
  let front=83,y=0
  function terrace(back){
   paving(back,front,y)
   for(const s of pm)surround(s*half,(front+back)/2,.47,front-back,y,3.4)
  }
  for(const [edge,run,rise,gaps] of flights){
   terrace(edge)
   let left=-half
   function retain(a,b){
    const x=(a+b)/2,w=b-a,z=edge-run/2
    slab(x,z,w,run,y-.38,rise+.38,brick)
    box(x,y+rise,z,w,.2,run+.06,stone)
    for(let i=0;i<rise/.46;i++)box(x,y+.16+i*.46,edge,w,.034,.05,basalt)
    for(let i=1;i<w-1;i+=2.6){
     const u=a+i
     put('leaf',u,y+rise+.36,z,1.19,.94,1.26,tint(0x586f39,.76+rnd()*.52),.08,i,.12)
    }
   }
   for(const [u,r] of [...gaps].sort((a,b)=>a[0]-b[0])){
    retain(left,u-r);steps(u,edge-run,r*2,run,rise,y,Math.ceil(rise/.174));left=u+r
   }
   retain(left,half);front=edge-run;y+=rise
  }
  terrace(-78);surround(0,-77.5,half*2,.44,y,3.27)
  monasteryGate()
  for(const s of pm){
   hedge(s*18.52,76,21.54,6.4)
   for(const x of [10,18,22,28,33])tree(s*x,77,12+rnd()*5,x===18?'ginkgo':'green')
  }
  hall('彌勒殿',0,28,17,10,5.21,'maitreya',.49)
  hall('鐘樓',18,28,9.3,9.3,5.24,'bell')
  hall('鼓樓',-18,28,9.3,9.3,5.24,'drum')
  for(const s of pm){
   box(s*18,9.05,28,6.61,2.4,6.61,C.red)
   for(let k=-2;k<=2;k++)lattice(s*18+k*1.22,8.98,31.37,1.14,1.2)
   roof(s*18,10.21,28,8.8,8.8,3.68,C.tile,true)
  }
  hall('大雄寶殿',0,-14,25.5,19.4,7.12,'buddha',.85)
  hall('五觀堂',-27,-5,15,10,4.8,'dining')
  hall('客堂',-27,-22,14,11,4.27,'tea')
  hall('講經堂',27,-12,15,17,5.3)
  hall('觀音閣',0,-50,21,16,5.9,'guanyin',1.21)
  for(const s of pm){
   // The old podocarps each stand in a raised bed with braces.
   const x=s*7.45,z=-39.24,h=ground(z)
   box(x,h+.46,z,4.5,.93,3.98,brick);block(x,z,4.5,4,h+1.71,h)
   box(x,h+.93,z,4.59,.18,4.09,stone);box(x,h+1.02,z,4.13,.1,3.81,0x698141)
   tree(x,z,s>0?11.7:14.19,'pine',false,h+1)
   for(const t of pm){
    line([x+t*1.62,h+1,z+.99],[x,h+4.89,z],.083,0x614934)
    rail(x,h+.99,z+t*1.89,4.15,false,basalt)
   }
   for(const a of [14,25,32]){
    tree(a*s,49,11.41,s<0?'ginkgo':'green')
    tree(a*s,55,12.72,a>15?'green':'maple')
    tree(a*s,17.41,11.21,s>0?'ginkgo':'green')
   }
   for(const a of [-56,-45,-25,-16,-6,3,21,33,49,60])tree(s*36.68,a,9+rnd()*6,a===33?'maple':'green')
   tree(s*24,-45,12,'maple')
   for(const a of [-23,-15,-5])tree(16.54*s,a,11)
  }
  const Y=ground(-50)
  pavilion(-18,-50,6.4,4.68)
  slab(-18,-50,2.35,.82,Y+.25,3.37,0x535554)
  sign(-18,Y+2.08,-49.54,1.17,2.69,'麓山寺碑','#444a4b','#cdcbb3')
  pavilion(15,-71,7.15,4.65)
  slab(15,-72,5.7,.62,y+.26,3.53,basalt)
  sign(15,y+3,-71.58,3.47,1.03,'白鶴泉','#787875','#5d2618')
  for(const s of pm)ball(15+s*1.36,y+1.69,-71.27,.95,.89,.84,0x696b5c)
  box(15,y+.65,-70.95,3.37,.72,1.43,0x598682)
  block(15,-70.95,3.37,1.43,y+1.08,y)
  const a=ground(1)
  post(0,a+.38,1,1.28,.72,stone)
  for(const s of pm)post(s*.76,a+1.1,1,.14,1.1,0x494737)
  ball(0,a+1.54,1,1.38,.61,1.35,0x475146)
  for(const h of [1.69,2.06])post(0,a+h,1,1.34,.098,0xa38a59)
  for(let k=0;k<43;k++)post(rnd()-.5,a+2.54,1+rnd()-.5,.019,1.06+rnd()*.41,0xb04f2c)
  block(0,1,2.81,2.81,a+3.2,a)
 }
 if(gateOnly)return school?mainGate():monasteryGate()
 if(school)academyYard();else monasteryYard()
 // Frame the gate with a paved approach, backed by low woodland.
 box(0,-.49,90,half*2,1,14,stone)
 for(const s of pm)for(let k=0;k<15;k++)tree(s*(12+4*k),90+rnd()*8,12,'green',true,0)
 // Forested ridges behind the precinct; slope runs away from the entrance.
 box(0,-3,0,1300,3,1300,0x415a39)
 for(const s of pm)for(let j=0;j<30;j++){
  const z=-79+j*5.45,x=(half+5+rnd()*3)*s,h=ground(z)
  box(x,h/2-1,z,15,h+2,6,0x41613e)
  tree(x,z,11+rnd()*10,j%9===1?'ginkgo':'green',true,h)
 }
 for(let i=0;i<560;i++){
  const x=(rnd()-.5)*338,z=77-rnd()*278
  if(Math.abs(x)<half+23&&z> -96)continue
  const h=ground(z)+Math.max(0,-z-83)*.32+Math.max(0,Math.abs(x)-half)*.062
  const t=i%7===0?0x8d7326:0x435c32
  put('leaf',x,h-12,z,14,18+rnd()*5,14,tint(t,.74+rnd()*.74),.2,i,.21)
  for(let j=0;j<4;j++)put('leaf',x+cos(j*2)*7,h+6+rnd()*4,z+sin(j*2)*7,6,6.1,6,tint(t,.82+rnd()*.97),.21,j,.34)
 }
 for(let j=0;j<26;j++)tree(-half+2*half*j/25,-82,11+rnd()*8,j%7?'green':'maple',true,ground(-82))
}
