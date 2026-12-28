import * as T from 'three'
import {sideDoor} from './grounds.js'
import {scholar} from './ferry.js'
import {doors,floorPlan} from './thresholds.js'

// Metre-scale interiors share one renderer. Static details are instanced by
// primitive, including each course of tiles and individual wooden lattice bars.
export function precinct(id,embedded){
 const plan=floorPlan(id),temple=id==='temple',office=id==='office',school=id==='school',tomb=plan.tomb
 const title=doors.find(d=>d.id===id),scene=new T.Scene(),hero=scholar()
 const camera=new T.PerspectiveCamera(54,1,.045,100)
 const sky=new T.Color(0xb7dbe0),dark=new T.Color(0x182439)
 scene.background=sky.clone();scene.fog=new T.Fog(0xc3dad4,17,45)
 const sun=new T.DirectionalLight(0xffe6bc,2.4),hemi=new T.HemisphereLight(0xd2eaff,0xd3a780,1.52)
 sun.position.set(-11,21,10);sun.castShadow=true
 Object.assign(sun.shadow.camera,{left:-16,right:16,top:15,bottom:-15,near:1,far:62})
 sun.shadow.camera.updateProjectionMatrix();sun.shadow.mapSize.set(1536,1536);sun.shadow.normalBias=.023;sun.shadow.bias=-.00015
 scene.add(hemi,sun,hero.root)
 hero.root.scale.setScalar(.91)
 hero.root.traverse(o=>{if(o.isMesh){o.castShadow=false;o.receiveShadow=true}})
 let seed=414
 const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
 const sides=[-1,1],pick=a=>a[Math.floor(rand()*a.length)]
 const wood=school?0x713f27:office?0x7d2c20:0x9b3020,ink=0x291e1c,oak=0x503122,red=0xb42619,brass=0xe6b157
 const grey=0x817d73,tile=temple?0x485857:0x38454d,plaster=school?0xf9eed6:office?0xddd0b6:0xbb692e
 const mat=new T.MeshStandardMaterial({roughness:.86,side:T.DoubleSide}),lit=new T.MeshBasicMaterial()
 const batches=new Map(),tmp=new T.Object3D()
 function add(k,geo,c,x,y,z,w,h,d,rx=0,ry=0,rz=0){
  if(!batches.has(k))batches.set(k,{geo:geo(),items:[]})
  tmp.position.set(x,y,z);tmp.scale.set(w,h,d);tmp.rotation.set(rx,ry,rz,'YXZ');tmp.updateMatrix()
  batches.get(k).items.push([tmp.matrix.clone(),new T.Color(c)])
 }
 const cube=()=>new T.BoxGeometry(),ball=()=>new T.SphereGeometry(1,16,10)
 const box=(x,y,z,w,h,d,c,rx,ry,rz)=>add('box',cube,c,x,y,z,w,h,d,rx,ry,rz)
 const oval=(x,y,z,w,h,d,c,glow=false)=>add(glow?'lit':'round',ball,c,x,y,z,w,h,d)
 const post=(x,y,z,r,h,c,f=1,rx=0,rz=0)=>add('column'+f,()=>new T.CylinderGeometry(f,1,1,16),c,x,y,z,r,h,r,rx,0,rz)
 const ring=(x,y,z,r,t,c,rx=0)=>add('torus'+t,()=>new T.TorusGeometry(1,t,6,40),c,x,y,z,r,r,r,rx)
 const gem=(x,y,z,w,h,d,c)=>add('cloud',()=>new T.IcosahedronGeometry(1,0),c,x,y,z,w,h,d,rand(),rand(),rand())
 function glow(x,y,z,power,range=6,color=0xffa34f){
  const light=new T.PointLight(color,power,range,1.65)
  light.position.set(x,y,z);scene.add(light)
 }
 function scroll(x,y,z,w,h,words,base='#1f3031',fg='#ffd985',vertical=false){
  const canvas=document.createElement('canvas'),ct=canvas.getContext('2d')
  canvas.width=vertical?144:768;canvas.height=vertical?640:180
  const W=canvas.width,H=canvas.height
  ct.fillStyle=base;ct.fillRect(0,0,W,H);ct.strokeStyle=fg;ct.lineWidth=4;ct.strokeRect(7,7,W-14,H-14)
  ct.lineWidth=1;ct.strokeRect(14,14,W-28,H-28)
  ct.fillStyle=fg;ct.textAlign='center';ct.textBaseline='middle'
  ct.font='bold '+(vertical?91:123)+'px "Noto Serif CJK SC",serif'
  if(vertical)[...words].forEach((t,i)=>ct.fillText(t,W/2,36+(i+.5)*(H-72)/words.length))
  else ct.fillText([...words].join(' '),W/2,H*.51,W-58)
  const map=new T.CanvasTexture(canvas);map.colorSpace=T.SRGBColorSpace;map.anisotropy=4
  const m=new T.Mesh(new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map}))
  m.position.set(x,y,z+.055);scene.add(m);box(x,y,z,w+.095,h+.09,.1,oak)
 }
 function lantern(x,y,z){
  post(x,y+.51,z,.015,.64,ink)
  oval(x,y,z,.265,.368,.265,0xfe5625,true)
  for(const s of sides)post(x,y+s*.326,z,.152,.092,brass)
  for(let i=-2;i<=2;i++)post(x,y+i*.102,z,.269*Math.sqrt(1-(i*.28)**2),.012,red)
  post(x,y-.51,z,.034,.32,red)
 }
 function roof(x,z,y,w,d,rise,color=tile){
  const F=(u,t)=>y+rise*(1-t)**1.68+.54*(Math.abs(u)**5)*(.53+.47*t)
  for(const s of sides){
   const lines=Math.ceil(w/.225)
   for(let i=0;i<lines;i++){
    const u=(i+.5)/lines*2-1,px=x+u*w*.5
    for(let j=0;j<5;j++){
     const a=j/5,b=(j+1)/5,dy=F(u,b)-F(u,a),len=d*.1,angle=-s*Math.atan2(dy,len)
     const py=(F(u,a)+F(u,b))/2,pz=z+s*(a+b)*d*.25
     box(px,py,pz,w/lines+.014,.119,Math.hypot(len,dy)+.032,color,angle)
     box(px,py+.079,pz,.069,.081,Math.hypot(len,dy)+.05,temple?0x65736a:0x526167,angle)
    }
    const edge=F(u,1)
    box(px,edge-.16,z+s*d*.48,w/lines+.01,.23,.27,wood)
    post(px,edge,z+s*d*.5,.087,.19,color,1,Math.PI/2)
   }
   for(let k=0;k<8;k++)box(x+s*(w/2-.23-k*.31),F(1-(k+.5)*.62/w,0)+.18,z,.35,.32,.34,color)
   oval(x+s*(w/2-.15),F(1,0)+.5,z,.15,.4,.15,temple?brass:tile)
  }
  box(x,y+rise+.12,z,w-4,.26,.27,color)
 }
 function pine(x,z,h,autumn=false){
  const color=()=>pick(autumn?[0xab341b,0xe85220,0xff842c,0xc24417,0xefaf35]:[0x20533d,0x346342,0x3e773e,0x6a913b,0x446834])
  post(x,h*.3,z,h*.058,h*.61,oak,.53,0,.09)
  for(let j=0;j<10;j++){
   const a=j*2.4,t=j/11,r=h*(.34-t*.26),y=h*(.44+t*.52),cx=x+r*Math.sin(a),cz=z+r*Math.cos(a)
   const limb=new T.Vector3(cx-x,h*.25,cz-z)
   const q=new T.Quaternion().setFromUnitVectors(new T.Vector3(0,1,0),limb.clone().normalize()),e=new T.Euler().setFromQuaternion(q,'YXZ')
   add('limb',()=>new T.CylinderGeometry(.036,.105,1,7),oak,(x+cx)/2,y-h*.125,(z+cz)/2,1,limb.length(),1,e.x,e.y,e.z)
   for(let k=0;k<15;k++){
    const dx=(rand()-.5)*.39,dz=(rand()-.5)*.37,R=h*(.07+rand()*.094)
    add('leaves',()=>new T.IcosahedronGeometry(1,0),color(),cx+dx*h,y+h*(.07*rand()-.48*(dx*dx+dz*dz)),cz+dz*h,R,R*(autumn?.86:.5),R,0,rand()*3,.18*rand())
   }
  }
 }
 function paving(x,z,w,d,y,colors){
  const n=Math.ceil(w/1.26),m=Math.ceil(d/.77)
  for(let i=0;i<n;i++)for(let j=0;j<m;j++)box(x+((i+.5)/n-.5)*w,y-.047,z+((j+.5)/m-.5)*d,w/n-.018,.094,d/m-.016,pick(colors))
 }
 function desk(x,z,w,y){
  box(x,y+.78,z,w,.16,1.08,wood);box(x,y+.65,z,w-.19,.18,.9,oak)
  box(x,y+.78,z+.547,w,.024,.016,brass)
  for(const s of sides)for(const t of sides)box(x+s*(w/2-.24),y+.34,z+t*.36,.14,.7,.14,wood)
  for(let i=0;i<4;i++)box(x-.8+i*.031,y+.9+i*.061,z,.67,.053,.51,i===3?0x416174:0xf7dda8,0,.1)
  box(x+.14,y+.87,z,.8,.013,.59,0xffedc7)
  for(let k=0;k<9;k++)box(x-.15+.073*k,y+.88,z,.015,.005,.28+rand()*.18,oak)
  post(x+.98,y+1,z,.118,.3,ink)
  for(let i=-2;i<3;i++)post(x+.98+i*.045,y+1.23,z,.016,.43,brass,1,0,-.11*i)
 }
 function court(){
  const stones=[0xbcae95,0xb6ac98,0xb4aa96,0xc9baa1,0xbcaf9a]
  // Sample the perimeter once on mounting, including all four corners.
  // Keep the walking surface fixed and bury the bottom at least 12 cm.
  function footing(x,top,z,w,depth,d,color){
   if(!embedded){box(x,top-depth/2,z,w,depth,d,color);return}
   let bottom=top-depth
   const sample=(u,v)=>{bottom=Math.min(bottom,embedded.groundAt(x+u,z+v)-.12)}
   const nx=Math.ceil(w*2),nz=Math.ceil(d*2)
   for(const side of sides){
    for(let i=0;i<nx;i++)sample(side*w*(i/nx-.5),side*d/2)
    for(let j=0;j<nz;j++)sample(side*w/2,side*d*(.5-j/nz))
   }
   box(x,(top+bottom)/2,z,w,top-bottom,d,color)
  }
  footing(0,-.01,.81,16.9,1.04,22.72,0x736e5f)
  paving(0,4.68,16,15,0,stones)
  for(const s of sides)box(2.28*s,.005,4.64,.15,.018,14.9,grey)
  for(let i=0;i<5;i++)box(0,.062+i*.124,-1.785-i*.35,13.7,.126,.369,stones[i])
  box(0,.29,-7,14,.58,7.36,grey)
  paving(0,-6.96,13.7,7.27,.62,school?[0x91613b,0xa36e44,0x825335]:stones)
  box(0,3.06,-9.95,14,5.08,.32,plaster)
  box(0,5.72,-6.65,13.45,.34,6.6,oak)
  for(const s of sides){
   box(6.76*s,3.03,-6.69,.32,5,6.6,plaster)
   // The side walls overhang the slab at both the flank and the gate.
   const sharedGate=embedded&&!office,wallZ=sharedGate?.85:1.85,wallD=sharedGate?22:24
   if(embedded)footing(8.7*s,-.01,wallZ,1.8,.22,wallD,0x736e5f)
   box(8.7*s,1.99,wallZ,1.8,4,wallD,plaster)
   box(8.64*s,4.06,wallZ,2.7,.22,wallD,tile)
   for(let i=-2;i<=(sharedGate?2:3);i++){
    const z=i*3.5
    post(7.84*s,1.9,z,.14,3.8,wood)
    box(7.71*s,2.14,z+1.62,.08,1.95,2.22,oak)
    for(let j=-4;j<=4;j++)box(7.63*s,2.14,z+1.62+j*.23,.08,1.95,.067,wood)
    for(let j=-2;j<=2;j++)box(7.62*s,2.14+j*.43,z+1.62,.09,.065,2.2,wood)
   }
   for(const x of [2.28,6.52]){
    post(x*s,3.09,-3.38,.214,5.04,wood)
    post(x*s,.81,-3.38,.326,.39,grey,.79)
    for(let j=0;j<3;j++){
     box(x*s,4.74+j*.23,-3.38,.68+j*.33,.21,.76+j*.36,j===1?0x275851:wood)
     box(x*s,4.81+j*.23,-3.38,.7+j*.33,.028,.78+j*.36,brass)
    }
   }
   for(const z of [-3.38,-9.66]){
    const x=(z===-3.38?4.65:4.85)*s
    box(x,2.83,z,3.8,4.38,.16,wood)
    box(x,3.11,z+.09,3.53,2.52,.08,school?0xf4d9a8:0x342421)
    for(let j=-8;j<=8;j++)box(x+j*.21,3.1,z+.165,.05,2.62,.08,oak)
    for(let j=-4;j<=4;j++)box(x,3.1+j*.31,z+.19,3.63,.045,.062,wood)
    for(let j=-2;j<=2;j++){
     box(x+j*.701,1.226,z+.13,.628,.88,.09,oak)
     box(x+j*.701,1.226,z+.19,.525,.77,.07,wood)
    }
   }
   if(!school)lantern(s*3.52,4.16,-2.14)
   if(!school)lantern(s*6.38,4.44,-2.13)
   box(s*6,.16,4.4,2.94,.34,4.24,grey)
   box(s*6,.35,4.4,2.76,.11,4.05,0x687334)
   if(!office)pine(6*s,4.42,school?6.6:6.25,school)
   if(office)for(let k=-2;k<=2;k++)post(6.6*s,1.72,4.4+k*.74,.47,2.74,0x3f693f,.13)
   if(temple)for(const z of [3.3,5.4]){
    post(s*4.97,1.19,z,.13,1.66,grey)
    for(const y of [.65,1.72,2.32])box(s*4.97,y,z,.68,.12,.68,grey)
    oval(s*4.97,2.02,z,.23,.27,.23,0xffd679,true)
    post(s*4.97,2.55,z,.55,.44,grey,.04)
   }
   for(let j=0;j<48;j++)gem(6*s+rand()*2.2-1.1,.55+rand()*.2,2.7+rand()*3.4,.33,.32,.44,pick([0x456629,0x728a39,0x658032]))
   for(let j=0;j<45;j++)box(s*(2.73+rand()*3),.018,2+rand()*6,.093,.017,.19,school?pick([0xd6752c,0xb63818,0xed9d2d]):0x8e843e,0,rand()*6)
   if(!embedded)for(let j=0;j<4;j++)pine(s*(10+rand()*4),10-j*7,7+rand()*4)
   if(school){
    for(let i=0;i<5;i++){
     box(s*6.91,5.53+i*.31,-6.57,.32,.55,7.67-i*1.12,0xffeed0)
     box(s*6.91,5.81+i*.31,-6.57,.42,.13,7.73-i*1.12,tile)
    }
   }
  }
  if(!embedded)for(let i=0;i<19;i++)gem(-33+rand()*66,0,-21-rand()*12,7,10+rand()*8,8,0x4c7467)
  box(0,5.15,-3.37,14,.66,.72,wood)
  for(let i=-13;i<=13;i++)box(i*.52,5.16,-2.95,.32,.32,.08,brass,0,0,Math.PI*.25)
  box(0,5.48,-3.1,14.8,.14,1.36,0x244444)
  roof(0,-6.58,5.77,school?13.5:15.2,9.64,temple?2.12:1.55)
  if(temple)roof(0,-6.68,7.31,11.86,6.77,1.84)
  scroll(0,4.69,-2.66,3.56,.91,temple?'大雄宝殿':school?(embedded?'講堂':'岳麓书院'):'湖南巡抚署')
  if(!embedded||office){
   for(const s of sides){
    box(s*5.28,1.49,12.05,6.38,3.04,.4,plaster)
    box(s*5.28,3.03,12.05,6.54,.18,.64,tile)
    box(s*5.28,.27,12.05,6.44,.55,.49,grey)
    post(s*2,2.02,12,.2,4.18,wood)
    post(s*2,.24,12,.35,.47,grey,.8)
    lantern(s*2.52,3.13,12.73)
   }
   box(0,3.92,12,5.72,.72,.47,wood)
   roof(0,12,4.36,6.48,2.42,1.1)
   scroll(0,3.82,12.36,2.69,.67,school?'岳麓书院':office?'巡抚署':'开福寺')
  }
  const lift=(embedded?.lift||0)/.032
  for(let j=0;j<7;j++){
   const top=-lift*(j+.5)/7,z=12.01+(j+.5)*3/7
   footing(0,top,z,3.93,.74,.44,grey)
   if(embedded&&temple)for(const s of sides)footing(s*sideDoor,top,z,2.32,.74,.44,grey)
  }
  glow(0,3,-5.7,temple?6:14,8,0xffc276)
 }
 function shrine(){
  // Bronze censer, side handles, incense sticks and two stone votive lamps.
  const metal=0x396056,gold=0xf5b94c
  for(const s of sides){
   for(const t of sides)post(s*.41,.36,2.45+t*.28,.077,.69,metal,1,0,s*.14)
   ring(s*.68,1.1,2.45,.21,.23,metal)
   post(s*3.25,.78,-1,.18,1.32,grey)
   for(const y of [.26,1.22,1.85])box(s*3.25,y,-1,.72,.16,.72,grey)
   oval(s*3.25,1.51,-1,.22,.28,.22,0xffd268,true)
   post(s*3.25,2.04,-1,.55,.44,grey,.05)
   for(const z of [-6.5]){post(s*3.55,1.72,z,.11,2.22,brass);post(s*3.55,2.81,z,.34,.2,brass);oval(s*3.55,3.15,z,.14,.32,.14,0xffd256,true)}
  }
  oval(0,.84,2.45,.7,.52,.62,metal)
  for(const y of [.55,1.15])post(0,y,2.45,.68,.069,brass)
  post(0,1.21,2.45,.61,.094,0xa99d8d)
  for(let i=-3;i<=3;i++)post(i*.09,1.54,2.45,.015,.66,red,1,0,-.045*i)
  box(0,.96,-8.43,4.62,.68,2.18,wood)
  post(0,1.45,-8.36,1.39,.31,gold)
  for(let i=0;i<24;i++)oval(1.09*Math.sin(i*.262),1.69,-8.36+Math.cos(i*.262),.24,.28,.24,i%2?brass:0xd68132)
  for(let i=0;i<4;i++)ring(0,3.53,-9.41,1.3+i*.107,.023,gold)
  for(let i=0;i<32;i++)box(1.82*Math.sin(i*.19635),3.53+1.82*Math.cos(i*.19635),-9.38,.074,.32,.086,brass,0,0,-i*.19635)
  oval(0,2.08,-8.34,1.22,.44,.74,gold);oval(0,2.72,-8.35,.76,1,.59,gold)
  oval(0,3.87,-8.32,.48,.62,.44,gold);oval(0,4.18,-8.39,.51,.42,.49,0x44332a)
  oval(0,4.56,-8.38,.22,.21,.21,ink);oval(0,3.85,-7.88,.071,.11,.08,gold)
  for(const s of sides){
   oval(s*.496,3.81,-8.32,.096,.2,.08,gold)
   oval(s*.681,2.69,-8.39,.33,.655,.38,0xc17a2e)
   oval(s*.37,2.48,-7.86,.46,.165,.22,gold)
   box(s*.191,3.92,-7.91,.176,.022,.034,oak,0,0,s*.09)
  }
  box(0,3.64,-7.938,.18,.018,.02,oak)
  glow(0,3.9,-6.8,1.8,4)
 }
 function lecture(){
  scroll(0,4.1,-9.35,3.62,.92,'学达性天')
  desk(0,-8.1,4.19,.62)
  for(const s of sides){
   scroll(s*2.31,2.93,-3.02,.37,2.84,s<0?'惟楚有材':'于斯为盛','#402620','#f2ca78',true)
   for(const z of [-5.4,-7.35]){
    desk(s*3.6,z,3.45,.62)
    box(s*3.6,1,z+.7,2.7,.16,.3,oak)
    for(const t of sides)box(s*3.6+t, .81,z+.7,.11,.38,.28,oak)
   }
   for(let j=0;j<7;j++)box(s*1.72,1.54+j*.067,-8.21,.46,.061,.55,j%2?0x37536a:0xdfce99)
  }
 }
 function hearing(){
  // Banners stand in the raised beds, clear of the pedestrian lanes.
  for(const s of sides)for(const z of [3.05,5.8]){
   const x=s*4.86
   post(x,2.77,z,.064,5.03,oak)
   post(x,5.42,z,.13,.43,brass,.05)
   box(x+s*.54,4.83,z,1.58,.08,.08,brass)
   box(x+s*.61,3.54,z,1.12,2.49,.07,red)
   box(x+s*.61,3.57,z+.04,.93,2.22,.04,0x263336)
   box(x+s*.61,3.57,z+.08,.62,.62,.04,brass,0,0,.785)
   box(x+s*.61,3.57,z+.11,.47,.47,.04,red,0,0,.785)
   for(let j=0;j<7;j++)box(x+(j*.15+.15)*s,2.19,z,.077,.32,.067,brass)
  }
  desk(0,-8.1,4.37,.62)
  box(0,2.98,-9.53,5.67,4.41,.2,oak);box(0,3.08,-9.4,5.47,4.03,.1,0xffdba0)
  oval(0,3.32,-9.3,.81,.81,.063,red)
  for(let i=0;i<34;i++){
   const x=-2.49+i*.15
   box(x,1.66+.16*Math.cos(i*.56),-9.16,.19,1.05,.08,0x2d686f)
   oval(x,2.14+.16*Math.cos(i*.56),-9.12,.18,.08,.056,0xeacc94)
  }
  scroll(0,4.76,-9.02,3.84,.87,'明镜高悬','#18282d')
  for(const s of sides){
   const x=s*1.76
   post(x,1.83,-4.17,.071,2.45,oak)
   scroll(x,2.44,-4.11,.45,1.69,s<0?'肃静':'回避','#91251c','#ffe29a',true)
   box(x,.73,-4.17,.52,.22,.52,oak)
   for(const t of sides)box(3.42*s+t*.53,.86,1.65,.14,1.72,.24,oak)
   box(3.42*s,.24,1.65,1.44,.14,.74,wood)
   if(s<0){
    post(-3.42,1.27,1.65,.6,.81,red,1,Math.PI/2)
    post(-3.42,1.27,2.07,.59,.041,0xe9c281,1,Math.PI/2)
    for(let i=0;i<28;i++)oval(-3.42+.52*Math.sin(i*.224),1.27+.52*Math.cos(i*.224),2.11,.03,.03,.03,brass)
   }else{
    box(3.42,1.72,1.65,1.33,.16,.2,wood)
    post(3.42,1.07,1.65,.49,.1,brass,1,Math.PI/2)
    post(3.42,1.07,1.71,.19,.09,oak,1,Math.PI/2)
   }
  }
  box(-1.48,1.68,-7.96,.28,.35,.3,red)
 }
 function vault(){
  const beams=[0x754735,0x67432c,0x7d5037,0x633827],lacquer=0x2b1615
  scene.background.setHex(0x1d1415);scene.fog=new T.Fog(0x3c211a,11,24)
  sun.visible=false;hemi.color.setHex(0xffdcad);hemi.groundColor.setHex(0xaa5a44);hemi.intensity=.93
  box(0,-.21,-1.7,13.07,.34,13.5,ink)
  for(let i=-14;i<=14;i++)box(i*.45,-.06,-2.14,.443,.116,14,pick(beams))
  box(0,1.29,8.83,3.93,.22,9.24,oak,-Math.atan(.34))
  for(let i=0;i<25;i++)box(0,Math.min(2.84,.147*i)-.105,4.45+i*.432,3.9,.2,.437,pick(beams))
  if(embedded){
   for(const s of sides){
    for(let i=0;i<6;i++)box(s*(6.85+i*.62),4.4-i*.36,-1.7,.78,4.6-i*.72,13.61-i*.49,i<3?0x887044:0x678034)
   }
   box(0,6.33,-1.7,13.45,.52,13.83,0x6a5a36)
   for(let j=0;j<6;j++)box(0,6.7+j*.41,-1.7,13.72-j*1.82,.48,14-j*1.86,j>2?0x667434:0x7b6743)
   box(0,6.45,8.4,5.05,.51,8.7,0x554539)
   box(0,6.83,8.46,4.1,.29,8.71,0x58683b)
   for(const s of sides){
    box(s*2.26,4.59,12.5,.84,3.78,1.02,grey)
    box(s*2.16,4.66,9,.48,3.53,7.23,0x68513a)
   }
   box(0,6.39,12.62,5.47,.69,1.17,0x6c6453)
   for(const s of sides)lantern(s*1.52,5.21,12.56)
  }
  box(0,6.1,-2,14,.4,14,oak)
  for(let i=0;i<17;i++){
   box(0,i*.374,-8.25,13.3,.366,.49,pick(beams))
   for(const s of sides){
    box(s*6.44,i*.374,-2,.45,.366,13.52,pick(beams))
    box(s*4.18,i*.374,4.78,4.36,.366,.45,pick(beams))
    box(s*1.98,i*.374,8.66,.41,.366,7.93,pick(beams))
   }
  }
  for(const s of sides){
   for(let i=0;i<5;i++){
    box(6.11*s,3,-7.7+i*3,.37,6,.45,oak)
    box(0,5.54,-7.7+i*3,12.41,.55,.41,oak)
   }
   for(const z of [4.87,7.44,10,12.5]){
    const y=plan.height(z)
    box(1.73*s,y+2.25,z,.21,4.52,.25,oak)
    box(0,y+4.46,z,3.7,.26,.26,oak)
   }
   for(const z of [-5.77,2.42,6.53]){
    const x=(z>4?1.52:4.39)*s,y=1.96+plan.height(z)
    post(x,y-.58,z,.063,1.54,brass)
    post(x,y+.13,z,.128,.21,brass,1.82)
    oval(x,y+.38,z,.095,.253,.095,0xffd659,true)
    glow(x,y+.48,z,10.8,6.9)
   }
  }
  glow(0,4.61,.3,25,9,0xffcc88);glow(0,3.9,-5,12,7)
  function chest(x,z,w,d){
   box(x,.29,z,w,.54,d,ink)
   for(const s of sides){
    box(x,.64,z+s*(d/2-.055),w,.47,.12,0x935835)
    box(x+s*(w/2-.055),.64,z,.12,.47,d,0x935835)
   }
   for(let i=0;i<Math.floor(Math.max(w,d)/.74);i++){
    const u=x+(w>d?i*.74-w/2+.5:0),v=z+(w<d?i*.74-d/2+.47:0)
    if(z< -6){
     box(u,.91,v,.63,.74,.72,0xaf7034)
     for(let j=0;j<7;j++)box(u,.63+j*.09,v,.65,.023,.75,0x704428)
    }else{
     const c=x<0?lacquer:0xb66843
     oval(u,.94,v,.316,.428,.32,c);post(u,1.31,v,.156,.23,c)
     for(const a of [.849,1.012,1.4])post(u,a,v,a>1.3?.21:.316,.049,x<0?red:oak)
    }
   }
  }
  chest(0,-6.93,8,1.18)
  for(const s of sides){chest(3*s,3.53,2,1.18);chest(5.25*s,-1.7,1.86,8.35)}
  box(0,.23,-1.7,3.52,.46,5.1,oak)
  for(let i=0;i<4;i++){
   const w=3.27-i*.33,d=4.88-i*.29,y=.56+i*.29
   box(0,y,-1.7,w,.31,d,i%2?0x8c1f17:lacquer)
   box(0,y+.105,-1.7,w+.03,.043,d+.03,brass)
   for(let j=-4;j<=4;j++)box(j*.22,y-.024,-1.692+d/2,.112,.112,.02,i%2?ink:red,0,0,.785)
  }
  for(let i=-6;i<=6;i++)box(i*.169,1.59+.209*Math.cos(i*.242),-1.7,.175,.1,3.99,lacquer,0,0,-i*.056)
  for(let j=-4;j<=4;j++)for(const s of sides)ring(.48*s,1.799,-1.7+j*.394,.173,.11,j%2?brass:red,Math.PI/2)
  for(const s of sides){
   box(s*1.48,2.99,-7.81,.59,4.9,.06,0x832823)
   for(let i=0;i<11;i++)box(s*1.48,1+i*.397,-7.76,.231,.231,.052,brass,0,0,.785)
  }
  ring(0,3.4,-7.92,1.38,.055,brass);ring(0,3.4,-7.85,1.17,.064,red)
  for(let j=0;j<16;j++)box(1.58*Math.sin(j*Math.PI/8),3.4+1.58*Math.cos(j*Math.PI/8),-7.81,.24,.24,.06,red,0,0,.785)
  oval(0,3.4,-7.88,.65,.65,.091,0xd18a33)
 }
 if(tomb)vault()
 else{court();if(temple)shrine();else if(school)lecture();else hearing()}
 for(const [k,{items,geo}] of batches){
  const m=new T.InstancedMesh(geo,k==='lit'?lit:mat,items.length)
  items.forEach(([a,c],i)=>{m.setMatrixAt(i,a);m.setColorAt(i,c)})
  m.castShadow=m.receiveShadow=k!=='lit';scene.add(m)
 }
 batches.clear()
 const shadow=new T.Mesh(new T.CircleGeometry(.37,20),new T.MeshBasicMaterial({color:0x211810,transparent:true,opacity:.38,depthWrite:false}))
 shadow.rotation.x=-Math.PI/2;scene.add(shadow)
 function pose(a,aspect,night){
  const y=plan.height(a.z)
  hero.root.position.set(a.x,y,a.z);hero.root.rotation.y=a.yaw;hero.pose(a.phase,a.moving)
  shadow.position.set(a.x,y+.026,a.z);shadow.rotation.x=-Math.PI/2-(tomb&&a.z>4.45?Math.atan(.34):0)
  if(!tomb){
   hemi.intensity=1.49-night*.93;sun.intensity=2.2-night*1.91
   sun.color.setHex(0xffedcd).lerp(new T.Color(0x85afff),night)
   scene.background.copy(sky).lerp(dark,night);scene.fog.color.copy(scene.background)
  }
  camera.aspect=aspect;camera.fov=aspect<1?68:aspect>1.98?51:56;camera.updateProjectionMatrix()
  const v=new T.Vector3(Math.sin(a.bearing)*Math.cos(a.pitch),Math.sin(a.pitch),Math.cos(a.bearing)*Math.cos(a.pitch))
  const target=new T.Vector3(a.x,y+1.47,a.z)
  let r=.42
  for(;r<a.zoom;r+=.064){
   const x=a.x+r*v.x,z=a.z+r*v.z,h=target.y+r*v.y
   if(tomb?(Math.abs(x)>(z>4.44?1.55:5.82)||z< -7.52||h>plan.height(z)+4.2||z>12.26):
      (Math.abs(x)>(z< -2.94?6.39:7.41)||z< -9.32||z>11.87||z< -1.65&&h>4.97))break
   if(plan.barriers.some(b=>Math.abs(x-b.x)<b.w/2+.12&&Math.abs(z-b.z)<b.d/2+.12&&h<b.h+.22))break
  }
  hero.root.visible=shadow.visible=r>1.22
  camera.position.copy(target).addScaledVector(v,r-.075);camera.lookAt(target)
 }
 function dispose(){
  scene.traverse(o=>{o.geometry?.dispose();o.material?.map?.dispose();o.material?.dispose();if(o.isInstancedMesh)o.dispose()})
  hero.dispose();sun.shadow.dispose()
 }
 return {scene,camera,plan,title,pose,dispose}
}
