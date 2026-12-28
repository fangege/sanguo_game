import * as T from 'three'
import {halls,precinctPlan} from './kaifu-plan.js'

const baseColors={tile:0xe78732,tip:0x693829,slate:0x475660,red:0xa12c20,scarlet:0xc34022,wood:0x52281e,gold:0xf7bd55,
 teal:0x21605e,blue:0x26485a,cream:0xffe7b5,white:0xefece1,grey:0xb9b4a4,base:0x736d66,black:0x382423}
const sides=[-1,1],pi=Math.PI,{sin,cos}=Math
export function kaifu(site,gateOnly=false){
 const C=site?{...baseColors,...site.colors}:baseColors
 const plan=site?site.plan():precinctPlan(),root=new T.Group(),batches=new Map(),tmp=new T.Object3D(),white=new T.Color()
 let seed=331
 const rnd=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296)
 const tint=(c,q)=>new T.Color(c).multiplyScalar(q)
 const mat=new T.MeshStandardMaterial({roughness:.83})
 const shape={box:new T.BoxGeometry(),ball:new T.SphereGeometry(1,gateOnly?6:8,gateOnly?4:5),post:new T.CylinderGeometry(1,1,1,12),
  cup:new T.CylinderGeometry(.68,1,1,12),leaf:new T.IcosahedronGeometry(1,0),ring:new T.TorusGeometry(1,.075,5,28),
  line:new T.CylinderGeometry(1,1,1,5,1,true)}
 shape.leaf.computeVertexNormals()
 const palettes=site?.palette||[['roof','琉璃瓦',C.tile],['flag','朱柱',C.red],['paint','彩枋',C.teal],['wall','墙身',0xd76750]]
 function stamp(type,color){
  if(!batches.has(type))batches.set(type,[])
  tmp.updateMatrix()
  batches.get(type).push([tmp.matrix.clone(),new T.Color(color),color])
 }
 function put(type,x,y,z,w,h,d,c,rx=0,ry=0,rz=0){
  tmp.position.set(x,y,z);tmp.scale.set(w,h,d);tmp.rotation.set(rx,ry,rz,'YXZ');stamp(type,c)
 }
 const box=(...a)=>put('box',...a),ball=(...a)=>put('ball',...a)
 const post=(x,y,z,r,h,c,k='post')=>put(k,x,y,z,r,h,r,c)
 const ring=(x,y,z,r,c,flat=false)=>put('ring',x,y,z,r,r,r,c,flat?pi/2:0)
 const up=new T.Vector3(0,1,0),vec=new T.Vector3()
 function line(a,b,r,c){
  vec.set(b[0]-a[0],b[1]-a[1],b[2]-a[2])
  tmp.position.set(a[0]+vec.x/2,a[1]+vec.y/2,a[2]+vec.z/2)
  tmp.scale.set(r,vec.length(),r);tmp.quaternion.setFromUnitVectors(up,vec.normalize());stamp('line',c)
 }
 function path(points,r,c){for(let i=1;i<points.length;i++)line(points[i-1],points[i],r,c)}
 const surfaces=[],shades=[]
 function face(a,b,c,d,color){
  const col=white.set(color)
  for(const p of [a,b,c,a,c,d]){surfaces.push(...p);shades.push(col.r,col.g,col.b)}
 }
 // The closed leaves are recessed behind the arch or timber jambs. The
 // lintel masks their upper corners, including on the smaller side doors.
 function shut(x,z,r,bottom,top,paint){
  const h=top-bottom,mid=bottom+h/2,bronze=0xd2a45b
  box(x,mid,z,2*r+.075,h+.08,.14,0x311916)
  for(const s of sides){
   for(let j=0;j<5;j++){
    const u=x+s*r*(j+.5)/5
    box(u,mid,z+.074,r*.197,h,.048,j%2?paint:tint(paint,.89))
   }
   const u=x+s*r*.5
   for(const y of [.12,.72]){
    box(u,bottom+h*y,z+.117,r*.98,.106,.071,0x53251c)
    for(const k of [-1,0,1])box(u+k*r*.36,bottom+h*y,z+.159,.066,.066,.047,bronze)
   }
   const a=x+s*r*.187,b=bottom+h*.437
   box(a,b,z+.12,.26,.26,.06,0xa77b40,0,0,pi/4)
   box(a,b,z+.18,.1,.1,.13,bronze)
   ring(a,b-.137,z+.23,.143,bronze)
  }
 }
 function plaque(x,y,z,w,h,name,bg='#352520',ink='#ffdb84',vertical=false){
  if(!globalThis.document)return
  const canvas=document.createElement('canvas'),g=canvas.getContext('2d')
  canvas.width=Math.round(200*w/Math.min(w,h));canvas.height=Math.round(200*h/Math.min(w,h))
  const W=canvas.width,H=canvas.height
  g.fillStyle=bg;g.fillRect(0,0,W,H)
  g.strokeStyle=ink;g.lineWidth=5;g.strokeRect(8,8,W-16,H-16);g.lineWidth=1.6;g.strokeRect(16,16,W-32,H-32)
  for(const i of [1,-1])for(const j of [1,-1]){
   const u=i===1?16:W-37,v=j===1?16:H-37
   g.lineWidth=3;g.strokeRect(u,v,21,21)
  }
  const chars=[...name],pitch=((vertical?H:W)-54)/chars.length
  g.font='bold '+Math.min(pitch*.93,(vertical?W:H)*.76)+'px "STKaiti","KaiTi","Noto Serif CJK SC",serif'
  g.textBaseline='middle';g.textAlign='center';g.fillStyle=ink;g.shadowBlur=4;g.shadowOffsetY=3;g.shadowColor='#29180888'
  chars.forEach((s,i)=>g.fillText(s,vertical?W/2:W-27-(i+.5)*pitch,vertical?27+(i+.5)*pitch:H*.515))
  const map=new T.CanvasTexture(canvas);map.colorSpace=T.SRGBColorSpace;map.anisotropy=4
  const panel=new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map}))
  panel.name=name;panel.position.set(x,y,z);root.add(panel)
 }
 // Each hip sweeps outwards at the corners. Narrow, raised seams are
 // generated in the roof surface rather than flat strips across the eaves.
 function roof(x,y,z,w,d,h,c=C.tile,spire=false,detail=true){
  const A=w/2,B=d/2,R=spire?0:A*.64,L=Math.min(h*.33,w*.067)
  const at=(u,v,t)=>[x+u*(A+(R-A)*t),y+h*(.46*t+.54*t*t)+L*Math.pow(Math.abs(u*v),4)*(1-t)**2,z+v*B*(1-t)]
  for(const s of sides){
   for(let k=0;k<2;k++){
    const f=(a,t)=>k?at(s,a,t):at(a,s,t)
    const n=Math.ceil((k?d:w)/(detail?.37:.54))
    for(let j=0;j<n;j++){
     const u=j*2/n-1,v=(j+1)*2/n-1,col=j%3===0?tint(c,.91):c
     for(let q=0;q<6;q++){
      const a=q/6,b=(q+1)/6
      face(f(u,a),f(v,a),f(v,b),f(u,b),col)
      if(detail&&(!k||q<4))line(f(u,a),f(u,b),.042,tint(c,1.16))
     }
     const a=f(u,0),b=f(v,0)
     line(a,b,.121,C.tip);line([a[0],a[1]-.19,a[2]],[b[0],b[1]-.19,b[2]],.094,C.wood)
     if(detail&&!site?.scholar)ball(...a,.09,.09,.09,C.gold)
    }
   }
   for(const k of sides){
    const edge=Array.from({length:11},(_,i)=>at(s,k,i/10))
    const p=edge[0]
    edge.unshift([p[0]+s*.42,p[1]+.72,p[2]+k*.42],[p[0]+s*.24,p[1]+.23,p[2]+k*.24])
    path(edge,.16,C.tip)
    path(edge.map(([u,v,w])=>[u,v+.15,w]),.067,C.gold)
    if(detail&&!site?.scholar){
     for(let i=1;i<4;i++)ball(...edge[i].map((v,j)=>v+(j===1?.28:0)),.115,.19,.12,C.tip)
     post(p[0],p[1]-.46,p[2],.024,.84,C.wood)
     post(p[0],p[1]-.91,p[2],.13,.25,C.gold,'cup')
    }
   }
  }
  if(R>0){
   box(x,y+h,z,R*2+.3,.42,.44,C.tip);box(x,y+h+.21,z,R*2+.5,.1,.37,C.gold)
   for(const s of sides)for(let j=0;j<3;j++)ball(x+s*(R-.38+j*.22),y+h+.24+j*.15,z,.22,.2,.21,C.tip)
  }
  if(!site?.scholar&&(spire||detail)){
   for(let i=0;i<4;i++)post(x,y+h+.22+i*.17,z,.38-i*.07,.22,C.gold,'cup')
   ball(x,y+h+1,z,.16,.27,.16,C.gold)
  }
 }
 function lantern(x,y,z){
  post(x,y+.59,z,.024,.7,C.black)
  ball(x,y,z,.34,.42,.34,0xe53619)
  for(const s of sides)post(x,y+s*.37,z,.19,.10,C.gold)
  post(x,y-.61,z,.06,.42,C.scarlet)
 }
 function col(x,y,z,h,r=.24,c=C.red){
  post(x,y+h*.5,z,r,h,c)
  post(x,y+.23,z,r*1.52,.46,C.grey,'cup')
  for(const q of [.49,h-.59,h-.47])post(x,y+q,z,r*1.06,.066,C.gold)
  for(let k=0;k<3;k++){
   box(x,y+h-.43+k*.17,z,.68+k*.35,.18,.61+k*.34,k===1?C.red:C.teal)
   box(x,y+h-.36+k*.17,z,.74+k*.35,.045,.66+k*.34,C.cream)
  }
 }
 function frieze(x,y,z,w,n){
  box(x,y,z,w,.72,.42,C.teal)
  for(const s of sides)box(x,y+s*.36,z,w+.13,.09,.52,C.gold)
  for(let i=0;i<n;i++){
   const u=x+w*((i+.5)/n-.5)
   box(u,y,z+.23,w/n-.14,.46,.081,C.blue)
   for(const s of sides)box(u+s*w/n*.31,y,z+.29,w/n*.29,.053,.04,C.gold,0,0,s*.18)
   box(u,y,z+.31,.29,.29,.05,C.gold,0,0,pi/4);ball(u,y,z+.36,.09,.09,.04,C.red)
  }
 }
 function gate(){
  if(!gateOnly)for(const [x,w] of [[-28,36],[50,80]]){
   box(x,1.68,75,w,3.36,.66,0xd76750)
   box(x,.32,75,w,.62,.77,C.base)
   for(let i=0;i<w;i++){
    const u=x-w/2+i+.5,v=3.84+.41*cos((u-10)*.49)
    box(u,(v+3)/2,75,1,v-3,.65,0xd76750)
    box(u,v,75,1.12,.32,1.08,C.tile,0,0,-.20*sin((u-10)*.49))
   }
  }
  for(const s of [0,-1,1]){
   const x=s*6.48,r=s?1.38:1.98,h=s?2.00:2.59,w=s?6.52:7.86,top=s?7.14:10.72
   if(gateOnly)shut(x,75,r,0,h+r,0x972f25)
   for(const sign of sides){
    const a=x+sign*(r/2+w/4)
    box(a,top/2,75,w/2-r,top,1.34,C.white)
    box(a,.47,75,w/2-r,.94,1.4,C.red)
    box(x+sign*(w/2-.15),top*.55,75.73,.22,top*.9,.17,C.red)
    box(x+sign*(r+.055),h/2,75.7,.13,h,.15,0xa59379)
    if(gateOnly)continue
    // Open inward, with studs and ring pulls on both red leaves.
    box(x+sign*(r-.08),h*.65,74.55,.14,h*1.28,r,C.red)
    for(let k=0;k<5;k++)for(let t=0;t<3;t++)ball(x+sign*(r-.17),.48+k*.48,74.55+(t-1)*r*.35,.042,.042,.042,C.gold)
   }
   box(x,(top+h+r)/2,75,r*2,top-h-r,1.34,C.white)
   const arc=(a,z)=>[x+r*cos(a),h+r*sin(a),z]
   for(let i=0;i<28;i++){
    const a=i*pi/28,b=(i+1)*pi/28
    for(const z of [75.67,74.33])face(arc(a,z),arc(b,z),[x+r*cos(b),h+r,z],[x+r*cos(a),h+r,z],C.white)
    face(arc(a,75.67),arc(a,74.33),arc(b,74.33),arc(b,75.67),C.grey)
    line(arc(a,75.72),arc(b,75.72),.106,0xac9070)
   }
   const yy=top-(s?1.89:2.81)
   box(x,yy,75.72,w-.52,s?1.56:2.67,.26,C.red)
   plaque(x,yy,75.87,w-.95,s?1.24:2.18,s?(s>0?'回頭':'是岸'):'古開福寺',s?'#a03426':'#90533b','#ffe4a0')
   for(const a of [yy+(s?.85:1.45),top-.22,yy-(s?.85:1.43)]){
    box(x,a,75.77,w-.32,.17,.24,C.red)
    box(x,a+.09,75.78,w-.51,.046,.25,C.gold)
   }
   for(let j=-3;j<=3;j++){
    const u=x+j*(w-1.7)/7
    box(u,top-.66,75.69,.14,.69,.2,C.red)
    box(u,yy-(s?1.16:1.88),75.71,.33,.32,.1,j%2?C.teal:C.gold,0,0,.78)
   }
   // Painted floral bands above and below each inscription.
   for(const sign of sides){
    const cx=x+sign*(s?1.82:2.05),cy=yy-(s?1.19:1.91)
    box(cx,cy,75.81,s?2.2:2.67,.54,.061,C.white)
    for(let j=-2;j<=2;j++){
     const u=cx+j*.39,v=cy+.064*sin(j*2)
     put('ball',u,v,75.86,.29,.079,.031,j%2?C.teal:0x61774d,0,0,j%2?.48:-.41)
     if(!(j%2))for(let k=0;k<5;k++)ball(u+.074*cos(k*1.257),v+.074*sin(k*1.257),75.9,.059,.059,.036,k%2?0xca6755:C.gold)
    }
   }
   for(let j=-7;j<=7;j++){
    const u=x+j*w/16
    post(u,top-.35,75.89,.048,.39,C.tip)
    ball(u,top-.53,75.895,.083,.074,.076,0xcc9963)
   }
   roof(x,top,s?74.58:75,s?w-.09:w+.54,2.1,.65,0xc88c48,false,false)
  }
  for(const s of sides){
   plaque(s*2.91,2.65,75.8,1.12,3.62,s===1?'紫微棲鳳':'碧浪潛龍','#d4b989','#214838',true)
   for(const x of [s*4.38,s*8.4]){
    box(x,.23,76.9,.85,.46,1.17,C.base);ball(x,1,76.9,.4,.68,.46,0xc0b092)
    ball(x,1.66,76.98,.44,.44,.46,0xc9b697);ball(x,1.58,77.33,.27,.22,.16,C.grey)
    for(let j=0;j<9;j++)ball(x+.39*cos(j*.7),1.7+.39*sin(j*.7),76.99,.145,.145,.19,0xa19278)
    for(const q of sides){ball(x+.2*q,.72,77.17,.13,.38,.15,0xb6a58c);ball(x+.17*q,1.79,77.36,.054,.05,.04,C.black)}
    for(const q of sides){
     ball(x+.25*q,1.98,77.19,.132,.13,.11,0xa18e71)
     put('ball',x+.184*q,1.855,77.355,.157,.058,.067,0xb69f7e,0,0,q*.28)
     ball(x+.095*q,1.61,77.456,.136,.085,.077,0xcbb999)
     ball(x+.21*q,.54,77.23,.16,.118,.19,0xb4a489)
     line([x,1.26,77.31],[x+q*.34,1.36,77.11],.056,C.scarlet)
    }
    box(x,1.5,77.46,.31,.065,.052,C.wood)
    ball(x,1.687,77.503,.109,.072,.06,0x6c5542)
    ball(x,1.21,77.32,.165,.151,.157,C.scarlet)
    box(x,.4,76.9,.96,.107,1.25,0xb7a890)
   }
  }
 }
 function lotus(x,y,z,r,c){
  post(x,y,z,r*.8,r*.26,c)
  for(let i=0;i<14;i++){
   const a=2*pi*i/14
   put('ball',x+r*.73*sin(a),y+.1*r,z+r*.73*cos(a),r*.21,r*.31,r*.18,c,.72,a)
  }
 }
 function figure(x,y,z,S,kind,standing=false){
  const jade=kind==='观音'||kind==='释迦',c=jade?0xfdf5dc:0xf7bd53,trim=jade?0xc6c5b8:0xad5c19
  const dot=(a,b,d,w,h,l,col=c,t=0)=>put('ball',x+a*S,y+b*S,z+d*S,w*S,h*S,l*S,col,0,0,t)
  const lift=standing?.59:0
  lotus(x,y+.13*S,z,S*.91,trim)
  if(standing)post(x,y+.85*S,z,S*.54,1.22*S,c,'cup')
  else for(const s of sides)dot(s*.36,.55,.19,.5,.235,.41)
  dot(0,1.05+lift,0,.57,.69,.38)
  for(const s of sides){
   dot(s*.51,1.12+lift,.02,.196,.414,.235,c,s*.32)
   dot(s*.33,.91+lift,.29,.33,.152,.16,trim,s*.3)
   dot(s*.13,1.01+lift,.408,.14,.106,.135)
   dot(s*.28,1.88+lift,0,.059,.15,.07)
  }
  dot(0,1.87+lift,0,.294,.365,.264)
  dot(0,1.86+lift,.25,.044,.078,.042)
  for(const s of sides)dot(s*.105,1.905+lift,.246,.061,.01,.01,0x765237,s*.075)
  dot(0,1.765+lift,.25,.056,.012,.016,0x9d5947)
  dot(0,2.09+lift,-.04,.303,.226,.266,jade?c:C.wood)
  dot(0,2.31+lift,-.04,.142,.14,.135,trim)
  if(kind==='观音'||kind==='毗卢'||kind==='天王')for(let i=-2;i<=2;i++)dot(i*.103,2.25+lift,.14,.08,.25-.04*Math.abs(i),.083,c,-i*.23)
  if(kind==='药师')post(x,y+1.17*S,z+.52*S,.135*S,.2*S,0x26798d)
  if(kind==='财神'){dot(0,1.68,.27,.15,.25,.08,C.black);dot(0,2.16,0,.52,.11,.29,C.black)}
  if(S>.69){
   ring(x,y+(1.92+lift)*S,z-.34*S,.67*S,C.gold)
   ring(x,y+(1.92+lift)*S,z-.35*S,.76*S,trim)
   for(let j=0;j<17;j++)dot(.87*cos(pi*j/16),1.92+lift+.87*sin(pi*j/16),-.36,.047,.10,.05,C.gold,pi*j/16-pi/2)
  }
 }
 function shrine(x,y,z,w,d,h,kind){
  const S=Math.min(w/7.3,h/2.86),a=z-d*.13
  box(x,y+.43,a,w*.47,.86,d*.34,C.wood)
  for(const v of [.17,.75,.91])box(x,y+v,a,w*.48,.085,d*.36,C.gold)
  figure(x,y+.92,a,S,kind)
  if(kind==='药师')ball(x,y+.92+S*.88,a+.52*S,S*.26,S*.16,S*.22,0x305a75)
  if(kind==='财神'){
   post(x,y+.92+S*2.21,a,S*.42,S*.21,C.red)
   box(x,y+.92+S*2.23,a,S*1.53,S*.077,S*.112,C.gold)
  }
  if(kind==='释迦'){
   figure(x,y+1,a-2,1.65,'观音',true)
   for(let k=-6;k<=6;k++)if(k){
    const u=k*.45
    line([x,y+3,a-2.5],[x+u,y+6-Math.abs(u)*.68,a-2.5],.075,C.gold)
   }
  }
  for(const s of sides){
   if(w>17)figure(x+s*w*.18,y+.95,a,S*.59,kind==='弥勒'?'天王':'侍',true)
   const n=kind==='毗卢'?12:kind==='释迦'?8:kind==='弥勒'?2:0
   if(n){
    box(x+s*(w/2-1),y+.46,z+1.26,1.58,.92,d*.62,C.wood)
    plan.box(x+s*(w/2-1),z+1.26,1.6,d*.62,3)
    for(let j=0;j<n;j++)figure(x+s*(w/2-1),y+.95,z+1.26+(j-(n-1)/2)*d*.58/n,kind==='弥勒'?.97:.46+.046*sin(j*3),kind==='弥勒'?'天王':'罗汉')
   }
   for(let j=0;j<4;j++){
    const u=x+s*(1.15+j*.65),b=a+d*.18
    post(u,y+1.33,b,.083,.68,C.scarlet);ball(u,y+1.72,b,.068,.14,.068,0xffea87)
   }
  }
 }
 function hall([name,x,z,w,d,h,t,kind]){
  const y=t===2?.74:.44,f=z+d/2,back=z-d/2,bays=w>=23?5:3,H=y+h
  box(x,y/2,z,w+1.8,y,d+1.8,C.base);box(x,y-.09,z,w+1.94,.18,d+1.96,C.grey)
  for(let j=0;j<4;j++){
   const sh=y*(4-j)/5
   box(x,sh/2,f+1.15+j*.39,w*.47,sh,.423,C.grey)
  }
  for(const s of sides){
   if(!x&&t){
    box(s*w*.5,y+h*.5,z+1.4,.31,h,d-2.8,0xd76750)
    box(s*w*.5,y+h*.5+1.6,back+1.4,.31,h-3.2,2.8,0xd76750)
    box(s*w*.5,y+3.18,back+1.4,.44,.18,3.1,C.red)
   }else box(x+s*w*.5,y+h*.5,z,.31,h,d,t?0xd76750:C.white)
   box(x+s*w*.31,y+h*.5,back,w*.38,h,.26,C.wood)
   box(x+s*(w*.25+1.05),y+h*.5,f-1.58,w*.5-2.1,h,.26,C.wood)
   box(x+s*w*.24,y+.42,f+1.65,.33,.36,2,C.grey,.28)
   for(const sign of sides)post(x+s*w*.24,sign<0?y+.44:.51,f+1.62+sign*.99,.18,.85,C.grey)
   for(let j=0;j<4;j++){
    const a=x+s*(2.12+(w*.5-2.12)*(j+.5)/4),b=(w*.5-2.12)/4
    box(a,y+h*.47,f-1.415,b-.08,h*.87,.104,C.red)
    box(a,y+h*.58,f-1.35,b*.85,h*.48,.04,0x352828)
    for(let k=-2;k<=2;k++)box(a+k*b*.16,y+h*.58,f-1.31,.048,h*.48,.056,0xc95c32)
    for(let k=-2;k<=2;k++)box(a,y+h*(.58+k*.083),f-1.302,b*.85,.039,.046,0xbf6238)
    box(a,y+h*.205,f-1.33,b*.58,h*.148,.042,0x842519)
   }
   if(t===0){
    const a=x+s*w*.35
    box(a,y+1.54,z-1,1.17,3.08,d*.53,C.wood)
    for(let j=0;j<5;j++)box(a,y+.32+j*.56,z-1,1.28,.075,d*.55,C.gold)
    for(let j=0;j<3;j++)for(let i=0;i<8;i++)box(a+(i-3.5)*.121,y+.54+j*.56,z-1+d*.27,.11,.32+.13*rnd(),.18,i%2?C.teal:C.red)
   }
  }
  box(x,y+h*.5,back,w*.32,h,.26,C.wood)
  for(let k=0;k<=bays;k++)col(x+w*(k/bays-.5),y,f,h,.252,t===1&&kind==='弥勒'?C.grey:C.red)
  for(const s of sides)for(const side of sides)col(x+s*w*.319,y,z+side*d*.222,h,.22)
  frieze(x,H-.27,f,w+.68,bays)
  box(x,H+.15,z,w+.7,.42,d+.8,C.wood)
  for(let j=0;j<8;j++)box(x+w*((j+.5)/8-.5),H-.26,z,.16,.46,d-.4,C.red)
  const eave=H+.48
  roof(x,eave,z,w+3.6,d+3.58,t===2?2.48:t?4.9:2.4,t?C.tile:C.slate,false,!!t)
  if(t===2){
   const b=H+2.75
   box(x,b,z,w*.86,3.66,d*.84,C.red)
   frieze(x,b+1.34,z+d*.42,w*.9,9)
   for(let k=-5;k<=5;k++){
    box(x+k*w*.076,b+.18,z+d*.42,w*.067,1.56,.14,C.black)
    box(x+k*w*.076,b+.18,z+d*.42+.1,.11,1.62,.10,C.gold)
   }
   roof(x,b+1.99,z,w+1,d+1.5,5.8)
   if(kind==='释迦'){
    ring(x,b+8.78,z,1.05,C.gold)
    for(let i=0;i<8;i++)line([x,b+8.78,z],[x+cos(i*pi/4),b+8.78+sin(i*pi/4),z],.046,C.gold)
   }
  }
  const pw=Math.min(w*.44,1.18*name.length+1.18)
  box(x,H-.86,f+.48,pw+.24,1.55,.3,C.wood)
  plaque(x,H-.86,f+.64,pw,1.36,name)
  for(const s of sides){
   lantern(x+s*w*.345,H-1.33,f+.68)
   if(kind==='释迦')plaque(x+s*w/(2*bays),y+h*.44,f+.28,.48,Math.min(4.4,h*.65),s===1?'法鐘撞破麓峰雲':'齋魚敲落碧湖月','#631d16','#ffdc8b',true)
  }
  if(t)shrine(x,y,z,w,d,h,kind)
  else{
   box(x,y+.55,z-1,w*.36,1.1,1.69,C.wood)
   for(let j=0;j<6;j++)box(x+cos(j*2)*w*.11,y+1.13+j*.052,z-.83,.77,.06,.52,j%2?C.cream:C.teal)
   plaque(x,y+2.54,back+.145,w*.46,1.68,name,'#55352b')
  }
 }
 function tower(x,z,bell){
  box(x,1.93,z,8,3.93,8,C.grey)
  for(let i=0;i<5;i++)box(x,.33+i*.8,z,8.12,.04,8.12,C.base)
  for(const k of sides)for(const s of sides)col(x+3.24*k,3.92,z+3.24*s,5.76)
  frieze(x,4,z+3.74,8,3)
  roof(x,4.38,z,11,11,2.54,C.tile,true)
  roof(x,9.92,z,9.66,9.66,3.06,C.tile,true)
  if(bell){
   post(x,7.61,z,1.05,2.14,0x524e37,'cup');post(x,6.62,z,1.19,.13,C.gold)
  }else put('post',x,7.72,z,1.12,2.12,1.12,C.scarlet,pi/2)
  plaque(x,8.98,z+3.67,2.7,1.01,bell?'鐘樓':'鼓樓')
 }
 function censer(z){
  post(0,.31,z,1.47,.59,C.grey)
  for(let i=0;i<3;i++)post(.75*cos(i*pi*2/3),1,z+.75*sin(i*pi*2/3),.16,1.2,0x4e4a33)
  ball(0,1.62,z,1.24,.71,1.24,0x455843)
  for(const y of [1.33,1.94,2.26])post(0,y,z,1.25,.096,0x927646)
  for(const s of sides)ring(s*1.22,2.06,z,.36,0x78623e)
  for(let j=0;j<34;j++)post(rnd()-.5,2.59,z+rnd()-.5,.022,.81+rnd()*.36,0xde6d36)
 }
 if(gateOnly&&!site){
  gate()
 }else if(site){
  site.build({gateOnly,shut,plan,C,rnd,tint,put,ball,box,post,ring,line,path,face,plaque,roof,lantern,col,figure,lotus})
 }else{
 gate()
 halls.forEach(hall)
 tower(-18,46,false);tower(18,46,true)
 censer(-9);censer(-47)
 for(const s of sides)for(const k of sides)col(74+s*3,.14,45+k*3,4.62,.19)
 roof(74,4.88,45,9.4,9.4,3.02,C.tile,true)
 post(0,.47,46,2.35,.86,C.grey);post(0,1.13,46,1.89,.72,C.white)
 figure(0,1.57,46,2.05,'观音',true)
 for(let i=0;i<9;i++){
  const a=i*2*pi/9,X=sin(a),Z=cos(a)
  path(Array.from({length:10},(_,k)=>[X*(2.03-.038*k)+Z*.18*sin(k),.5+k*.16,46+Z*(2.03-.038*k)-X*.18*sin(k)]),.14,C.grey)
  ball(X*1.99,1.83,46+Z*1.99,.32,.27,.33,C.white)
  for(const s of sides)line([X*1.98,2,46+Z*1.98],[X*1.79+s*.22*Z,2.28,46+Z*1.79-s*.22*X],.048,C.cream)
 }
 // Carved granite bridge balusters. The deck height is shared with walking.
 for(const start of [22,54])for(let i=0;i<16;i++){
  const z=start+i,a=plan.floor(0,z),b=plan.floor(0,z+1)
  box(0,(a+b)/2-.26,z+.5,6.3,.52,1.01,i%2?0xbab5a7:0xc2bcad,a-b)
  for(const s of sides){
   const x=s*3
   if(!(i%2)){
    post(x,a+.61,z,.17,1.26,C.white)
    ball(x,a+1.29,z,.2,.21,.2,C.white)
    plan.box(x,z,.25,.24,1.7)
   }
   line([x,a+.94,z],[x,b+.94,z+1],.105,C.white)
   box(x,(a+b)/2+.47,z+.5,.18,.73,1.02,C.grey,a-b)
   box(x+s*.1,(a+b)/2+.49,z+.5,.028,.48,.71,C.white,a-b)
  }
 }
 for(const [a,b] of plan.pools){
  const x=(a+b)/2,w=b-a
  for(const u of [a,b])box(u,-.29,46,.45,.81,48,C.grey)
  for(const z of [22,70])box(x,-.29,z,w,.8,.46,C.grey)
  for(let j=0;j<15;j++){
   const u=a+3+rnd()*(w-6),v=25+rnd()*42
   for(let i=0;i<20;i++){
    const X=u+5*rnd()-2.5,Z=v+4*rnd()-2
    if(plan.water(X,Z)){
     post(X,-.446+rnd()*.059,Z,.18+rnd()*.3,.046,i%3?0x659748:0x3b7c48)
     if(i%7===0)lotus(X,-.37,Z,.26,0xe98da4)
    }
   }
  }
 }
 box(0,-.63,46,48,1.34,16,0xbeb4a2)
 box(0,-.65,46,14,1.38,18,C.grey)
 box(0,-.65,25,36,1.38,6,C.grey)
 box(74,-.57,45,10,1.26,10,C.grey);box(82,-.58,45,8,1.26,3.2,C.grey)
 for(const [x,z,w,d] of [[22,-36.5,138,117],[22,85,138,30],[-44,46,6,48],[43.5,46,9,48],[88,46,6,48]]){
  box(x,-.71,z,w,1.49,d,0xb5ad9a)
  for(let i=0;i<Math.floor(d/2);i++)
   box(x,.039,z-d/2+2*i,w,.006,.028,0x898270)
  for(let j=1;j<w/3;j++)box(x-w/2+3*j,.039,z,.032,.006,d,0x898270)
 }
 for(const [x,z,w,d] of [[-46,2,.7,194],[90,2,.7,194],[22,-95,136,.7],[45,-39,.64,86]]){
  const tall=d>w
  for(let i=0;i<(tall?d:w);i+=2){
   const X=tall?x:x-w/2+i+1,Z=tall?z-d/2+i+1:z
   if(z===-39&&[0,-24,-56,-77].some(k=>Math.abs(Z-k)<5))continue
   box(X,1.64,Z,tall?w:2,3.3,tall?2:d,0xc5573d)
   box(X,3.39,Z,tall?1.13:2.02,.34,tall?2.02:1.13,C.slate)
   if(z===-39)plan.box(X,Z,w,2,3.56)
  }
 }
 function tree(x,z,h,willow=false){
  const r=h*.27
  post(x,h*.28,z,h*.039,h*.59,0x60432e,'cup')
  for(let i=0;i<8;i++){
   const a=i*2.4,b=i/8,u=x+cos(a)*r*(1-b),v=z+sin(a)*r*(1-b),y=h*(.58+.39*b)
   if(i<5)line([x,h*.32,z],[u,y,v],h*.018,0x584031)
   const color=willow?0x87a94a:i>5?0x729540:i<3?0x295c42:0x427b43
   for(let j=0;j<6;j++){
    const radius=(j?.45:.76)*r,X=u+(j?rnd()-.5:0)*r,Y=y+(j?rnd()-.5:0)*r,Z=v+(j?rnd()-.5:0)*r
    put('leaf',X,Y,Z,radius,radius*.87,radius,tint(color,.79+rnd()*.41),a,j,.17)
   }
   if(willow)for(let k=0;k<6;k++){
    const s=a+(k-3)*.17,l=h*(.19+rnd()*.22)
    put('leaf',u+cos(s)*r*.55,y-l*.61,v+sin(s)*r*.55,.17,l*.73,.14,tint(color,1+rnd()*.42),.14,s)
   }
  }
  if(z<95&&x>=-45&&x<=89)plan.box(x,z,h*.061,h*.061,h)
 }
 for(const s of sides){
  for(const [x,z] of [[13,26],[17,27],[12,52],[7,72],[12,72]])tree(s*(x+rnd()),z,6+rnd()*3,true)
  for(const z of [-78,-48,-43,-18,-8,0,17]){
   const x=s*(18.6+rnd()*1.45)
   box(x,.16,z,4.4,.26,4.4,C.grey);box(x,.32,z,4.03,.09,4.03,0x658244)
   tree(x,z,7+rnd()*4)
   for(let i=0;i<12;i++)put('leaf',x+rnd()*3-1.5,.57,z+rnd()*3-1.5,.85,.57,.7,i%2?0x478147:0x779049)
  }
  for(const z of [41,50])tree(s*10.4,z,8+rnd()*2)
  for(let j=0;j<19;j++)tree(s*(j%2?41.8:43.5),-85+j*8.7,6+rnd()*5,j>12)
  for(let k=0;k<29;k++)tree(s<0?-52-rnd()*9:95+rnd()*7,-92+k*6.5,10+rnd()*10)
  for(const x of [15,21,30,39])tree(s*x,80+rnd()*3,7+rnd()*4)
 }
 // Clumps along the edge leave clear sightlines through the central doors.
 for(const s of sides){
  for(const z of [40,46,51])tree(s*23,z,8+rnd()*4)
  for(const z of [20,71.5])for(const x of [21,26,30,35,38])tree(s*x,z,8+rnd()*4)
  for(const z of [-76,-50,-41,-11,-4,17])tree(s*(22+rnd()),z,7+rnd()*5)
  for(const z of [-10,-5,-45,-50]){
   const x=s*11
   box(x,.16,z,4,.25,4,C.grey)
   box(x,.29,z,3.75,.14,3.75,0x738449)
   tree(x,z,8+rnd()*3)
   for(let i=0;i<18;i++){
    const a=i*2.4
    put('leaf',x+1.4*cos(a),.52,z+1.4*sin(a),.63,.48,.62,i%2?0x34683a:0x74964c,0,a)
   }
  }
 }
 for(let k=0;k<24;k++)tree(-48+6*k,-101-rnd()*12,10+rnd()*8)
 // Continuous backdrop beyond the enclosure, kept below the ponds.
 box(18,-2,0,1200,2,1200,0x618249)
 for(let i=0;i<740;i++){
  const a=i*2.4,r=1+rnd()*1.3
  put('leaf',20+cos(a)*r*97,1,sin(a)*r*124,5+rnd()*9,3+rnd()*6,9,i%3?0x446f49:0x557f43,0,a)
 }
 for(let j=0;j<30;j++){
  const x=49+rnd()*36,z=-85+rnd()*18
  tree(x,z,5+8*rnd())
 }
 for(let i=0;i<20;i++){
  const x=50+1.77*i
  if(Math.abs(x-65)>5)tree(x,18,5+rnd()*4)
 }
 for(let i=0;i<98;i++){
  const x=rnd()*132-44,z=-92+rnd()*186
  if(!plan.water(x,z)&&Math.abs(x)>12&&z>21&&z<73)
   put('leaf',x,.34,z,.82,.58,.79,i%2?0x447834:0x789545)
 }
 }
 // A shallow jade pool, with broken reflections and bands of light.
 const water=gateOnly?null:new T.ShaderMaterial({uniforms:{time:{value:0}},
 vertexShader:'varying vec3 world;void main(){world=(modelMatrix*vec4(position,1.)).xyz;gl_Position=projectionMatrix*viewMatrix*vec4(world,1.);}',
 fragmentShader:`uniform float time;varying vec3 world;
 void main(){
  vec2 p=world.xz;vec3 v=normalize(cameraPosition-world);
  float wave=sin(8.*p.y+1.4*sin(p.x*1.8+time)+time)*cos(p.x*2.-p.y*9.2-time*.73);
  float edge=smoothstep(0.,4.,min(abs(p.y-22.),abs(p.y-70.)));
  vec3 c=mix(vec3(.085,.26,.195),vec3(.026,.19,.168),edge);
  c=mix(c,vec3(.39,.63,.68),pow(1.-max(v.y,0.),2.));
  c+=.018*wave+.12*smoothstep(.82,.99,wave);
  gl_FragColor=vec4(c,1.);
  #include <colorspace_fragment>
 }`})
 for(const [x,y,z,w,d] of gateOnly?[]:site?plan.ponds:[[22,-.48,46,136,50]]){
  const lake=new T.Mesh(new T.PlaneGeometry(w,d),water)
  lake.rotation.x=-pi/2;lake.position.set(x,y,z);root.add(lake)
 }
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(surfaces,3));g.setAttribute('color',new T.Float32BufferAttribute(shades,3));g.computeVertexNormals()
 const tiles=new T.Mesh(g,new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:.64}))
 root.add(tiles)
 const meshes=[]
 // Cull distant courtyards in walking mode without splitting by material.
 function* chunks(){
  for(const [type,items] of batches){
   if(gateOnly){yield [type,items];continue}
   const cells=new Map()
   for(const item of items){
    const e=item[0].elements,key=Math.floor((e[12]+22)/44)*100+Math.floor((e[14]+8)/44)
    if(!cells.has(key))cells.set(key,[])
    cells.get(key).push(item)
   }
   for(const group of cells.values())yield [type,group]
  }
 }
 for(const [type,list] of chunks()){
  const mesh=new T.InstancedMesh(shape[type],mat,list.length)
  list.forEach(([m,c],j)=>{mesh.setMatrixAt(j,m);mesh.setColorAt(j,c)})
  mesh.name=type;meshes.push([mesh,list]);root.add(mesh)
 }
 root.traverse(o=>{if(o.isMesh&&o.material!==water&&!o.material.map)o.castShadow=o.receiveShadow=true})
 if(gateOnly)return root
 const colors=new Float32Array(g.attributes.color.array)
 function apply(values){
  const changes=new Map(),out={}
  for(const [id,,c] of palettes)if(/^#[\da-f]{6}$/i.test(values[id])){
   changes.set(c,new T.Color(values[id]));out[id]=values[id]
  }
  for(const [mesh,list] of meshes){
   list.forEach(([,orig,key],i)=>mesh.setColorAt(i,changes.get(key)||orig))
   mesh.instanceColor.needsUpdate=true
  }
  const attr=g.attributes.color,roof=changes.get(C.tile)
  attr.array.set(colors)
  if(roof){
   const base=new T.Color(C.tile)
   for(let i=0;i<attr.count;i++){
    white.fromBufferAttribute(attr,i)
    if(Math.abs(white.g/white.r-base.g/base.r)<.001)attr.setXYZ(i,roof.r*white.r/base.r,roof.g*white.r/base.r,roof.b*white.r/base.r)
   }
  }
  attr.needsUpdate=true;return out
 }
 return {root,plan,water,apply,rows:palettes.map(([id,label,c])=>({id,label,original:'#'+c.toString(16).padStart(6,'0')}))}
}
