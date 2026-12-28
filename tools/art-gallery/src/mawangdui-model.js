import {deck,landing,top,level,lamps,bend,rings as ledges} from './mawangdui-path.js'
import * as T from 'three'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'

// North = -Z. Metres. The burial pit and the close-up models use separate
// display origins. The first scene removes the south half at the centreline.
export const survey={mouth:[17.8,19.5],depth:16,case:[4.88,2.8,6.73],coal:.45,clay:1.1}
const pi=Math.PI,pm=[-1,1]
export function excavation(){
 let seed=186
 const random=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296)
 const materials=new Map(),textures=[],groups=[]
 function canvas(w,h,paint){
  const c=document.createElement('canvas');c.width=w;c.height=h
  const ctx=c.getContext('2d');paint(ctx,w,h)
  const m=new T.CanvasTexture(c);m.colorSpace=T.SRGBColorSpace;m.anisotropy=4
  textures.push(m);return m
 }
 const grain=(type)=>canvas(512,512,(c,w,h)=>{
  const raw=c.createImageData(w,h)
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const a=y+5*Math.sin(.02*x+.03*y)+1.6*Math.sin(x*.07-y*.02)
   const b=y+2*Math.sin(.029*x+.02*y)
   const v=type==='wood'?213+17*Math.sin(a*1.8)+15*Math.sin(a*.24)+10*Math.cos(a*.095)+random()*21:
    type==='soil'?206+13*Math.sin(b*.08)+8*Math.cos(b*.33)+random()*34:190+random()*62
   const n=(y*w+x)*4
   raw.data.set([v,v,v,255],n)
  }
  c.putImageData(raw,0,0)
  for(let i=0;i<3400;i++){
   c.fillStyle=random()<.55?'#301e1628':'#ffffff36'
   c.fillRect(random()*w,random()*h,random()*(type==='wood'?58:4)+1,random()*2)
  }
 })
 const wood=grain('wood'),soil=grain('soil'),stone=grain('rock')
 const paint=(base,ink,cloth=false)=>canvas(384,896,(c,w,h)=>{
  c.fillStyle=base;c.fillRect(0,0,w,h)
  c.lineWidth=3;c.strokeStyle=ink
  for(const n of [8,20,41])c.strokeRect(n,n,w-2*n,h-2*n)
  for(let j=0;j<2;j++)for(let i=0;i<35;i++){
   c.fillStyle='#edba64';c.fillRect(j?w-35:24,27+i*24,9,9)
  }
  for(let j=0;j<6;j++)for(let i=0;i<2;i++){
   c.save();c.translate(124+i*137,113+134*j);if((i+j)%2)c.rotate(pi)
   c.strokeStyle=ink;c.lineWidth=6;c.beginPath()
   c.moveTo(-49,-54);c.bezierCurveTo(65,-73,76,21,5,30);c.bezierCurveTo(-48,37,-34,-31,6,-15)
   c.bezierCurveTo(25,-6,2,18,-6,5);c.stroke()
   c.strokeStyle='#ddad5c';c.lineWidth=3;c.beginPath();c.moveTo(-59,41);c.quadraticCurveTo(-12,79,56,13);c.stroke()
   c.fillStyle=cloth?'#4d8b84':'#e0b26a';c.rotate(.65);c.fillRect(-49,12,15,15)
   c.restore()
  }
 })
 const designs=[null,paint('#211a1b','#c55630'),paint('#a42f21','#263d36'),paint('#713128','#e1aa59',true)]
 // Original schematic motifs for the three registers of the funerary banner.
 const silk=canvas(440,900,c=>{
  c.fillStyle='#9b482c';c.fillRect(0,0,440,900)
  function disk(x,z,r,color){c.fillStyle=color;c.beginPath();c.arc(x,z,r,0,2*pi);c.fill()}
  const ink='#241d22',gold='#f5c070'
  for(let z=5;z<900;z+=11){c.fillStyle='#3a191326';c.fillRect(0,z,440,3)}
  c.strokeStyle=gold;c.lineWidth=7;c.strokeRect(12,12,416,197);c.strokeRect(112,220,216,664)
  disk(77,78,46,gold);disk(93,62,40,'#9b482c');disk(365,76,47,'#d0351a');disk(365,76,17,ink)
  for(const s of pm){
   c.save();c.translate(220,0);c.scale(s,1)
   for(const [w,color] of [[34,ink],[23,'#588575'],[6,gold]]){
    c.strokeStyle=color;c.lineWidth=w;c.beginPath()
    c.moveTo(146,152);c.bezierCurveTo(0,78,-6,206,69,249);c.bezierCurveTo(182,358,-164,649,72,781);c.stroke()
   }
   for(const y of [486,612,795]){disk(47,y,11,ink);c.fillStyle=gold;c.fillRect(35,y+12,23,34)}
   c.restore()
  }
  disk(220,111,31,ink);disk(220,290,17,ink);c.fillStyle=ink;c.fillRect(197,310,46,80)
  c.fillStyle=gold;c.fillRect(157,396,126,6);c.fillRect(159,690,122,8)
 })
 function mat(color,map){
  const k=color+(map?.uuid||'')
  if(!materials.has(k))materials.set(k,new T.MeshStandardMaterial({color,map:map||null,roughness:map===wood?.77:.9,side:T.DoubleSide}))
  return materials.get(k)
 }
 function group(name){
  const g=new T.Group();g.name=name;groups.push(g);return g
 }
 let current
 function begin(name){current=group(name);return current}
 function mesh(geo,c,x=0,y=0,z=0,w=1,h=1,d=1,t=null,ry=0,rz=0){
  geo.scale(w,h,d);geo.rotateZ(rz);geo.rotateY(ry);geo.translate(x,y,z)
  const m=mat(c,t)
  if(!current.userData.batch)current.userData.batch=new Map()
  const batch=current.userData.batch
  if(!batch.has(m))batch.set(m,[])
  batch.get(m).push(geo.index?geo.toNonIndexed():geo)
  if(geo.index)geo.dispose()
 }
 function finish(){
  for(const [m,gs] of current.userData.batch){
   const geo=mergeGeometries(gs),obj=new T.Mesh(geo,m)
   obj.castShadow=obj.receiveShadow=true;current.add(obj);gs.forEach(g=>g.dispose())
  }
  delete current.userData.batch
 }
 const box=(x,y,z,w,h,d,c,t,r)=>mesh(new T.BoxGeometry(),c,x,y,z,w,h,d,t,r)
 const pot=(x,y,z,top,bottom,h,c,n=18)=>mesh(new T.CylinderGeometry(top,bottom,h,n),c,x,y,z)
 const oval=(x,y,z,w,h,d,c)=>mesh(new T.SphereGeometry(1,12,8),c,x,y,z,w,h,d)
 const panel=(x,y,z,w,d,t)=>mesh(new T.PlaneGeometry(w,d).rotateX(-pi/2),0xffffff,x,y,z,1,1,1,t)
 function quad(a,b,c,d,color,t=soil){
  const g=new T.BufferGeometry()
  g.setAttribute('position',new T.Float32BufferAttribute([...a,...b,...c,...a,...c,...d],3))
  g.setAttribute('uv',new T.Float32BufferAttribute([0,0,1,0,1,1,0,0,1,1,0,1],2));g.computeVertexNormals();mesh(g,color,0,0,0,1,1,1,t)
 }
 const cedar=0xb67a45,end=0x814629,amber=0xe3ac62,black=0x2c2020,red=0xb03623
 const timber=(x,y,z,w,h,d,col=cedar)=>box(x,y,z,w,h,d,col,wood)
 const fill=0x9d6542,ash=0x302e31,marl=0xe2d6b9
 const {coal,clay}=survey
 // The northern approach continues beyond the cropped edge of the specimen.
 const pit=begin('竖穴 · 四级台阶')
 box(0,-.58,-6,23,1.16,12,0x81563d,soil)
 box(0,-1.18,-6,23.1,.075,12.1,0x9b734a)
 box(0,-1.39,-6,23.3,.35,12.3,0x423328,wood)
 const rings=[...ledges,[11.5,12,16]]
 for(let i=1;i<rings.length;i++){
  const [u,v,h]=rings[i-1],[x,z,y]=rings[i],level=h===y,top=i===rings.length-1
  const c=top?0x809052:level?0xcd9964:0xb68054
  for(const sign of pm){
   const a=u*sign,b=x*sign
   quad([a,h,0],[b,y,0],[b,y,-z],[a,h,-v],c)
   quad([a,h,-v],[b,y,-z],[1.55*sign,y,-z],[1.55*sign,h,-v],c)
   if(!level){
    const steps=Math.ceil((y-h)*3)
    for(let j=0;j<steps;j++){
     const t=j/steps,f=(j+1)/steps,k=h+(y-h)*t,l=h+(y-h)*f
     quad([a+(b-a)*t,k,0],[sign*11.5,k,0],[sign*11.5,l,0],[a+(b-a)*f,l,0],[0xc1814b,0xba794a,0xb87743,0xbc7f54,0xa46b44][j%5])
    }
   }
   {
    const slope=q=>(q-5.02)*16/6.98
    quad([1.55*sign,h,-v],[1.55*sign,y,-z],[1.55*sign,slope(z),-z],[1.55*sign,slope(v),-v],0xab744f)
   }
  }
 }
 for(const s of pm){
  for(let j=0;j<16;j++)box(11.5*s,j+.5,-6,.004,1,12,j%3?0xa26c45:0xad774f,soil)
  box(s*6.525,8,-12,9.95,16,.015,fill,soil)
  box(s*10.21,16.045,-6,2.61,.11,12,0x748849,stone)
  box(s*5.22,16.045,-10.87,7.35,.11,2.24,0x81934d,stone)
 }
 quad([-1.55,0,-5.02],[1.55,0,-5.02],[1.55,16,-12],[-1.55,16,-12],0xd9a46d)
 quad([-1.55,0,-12],[1.55,0,-12],[1.55,16,-12],[-1.55,16,-12],fill)
 for(let i=0;i<1700;i++){
  const s=random()>.5?1:-1,rear=random()>.56,x=s*(rear?1.8+random()*7.23:9.01+2.43*random()),z=rear?-9.91-random()*2.02:-random()*11.96
  const r=.05+.19*random()
  mesh(new T.ConeGeometry(.052,r*1.7,4),[0x849d51,0x607e46,0xbeae6b,0x536e3a][i%4],x,16.09+r*.55,z,1,1,1,null,random()*6,random()-.5)
 }
 for(let i=0;i<260;i++){
  const k=2*(i%4)+1,[w,d,h]=rings[k],r=random()*.113+.024,s=random()<.5?1:-1
  mesh(new T.DodecahedronGeometry(1),[0xb77852,0xab774d,0xdeae7a][i%3],s*(w+.12+.37*random()),h,-random()*d,r,r*.54,r*.7,null,random())
 }
 finish()
 // Open-front, half-depth sections of the clay, charcoal and timbers.
 function wrap(name,x,y,d,thick,col,map){
  const g=begin(name)
  for(const s of pm)box(s*(x+thick/2),y/2,-d/2,thick,y,d,col,map)
  box(0,y/2,-d-thick/2,x*2+thick,y,thick,col,map)
  box(0,y+thick/2,-(d+thick)/2,(x+thick)*2,thick,d+thick,col,map)
  finish();return g
 }
 const lime=wrap('白膏泥',2.44+coal,3.1+coal,3.365+coal,clay,marl,stone)
 const carbon=wrap('木炭',2.44,3.1,3.365,coal,ash,stone)
 const cut=begin('井椁纵切')
 for(let i=-1;i<=1;i++)timber(i*1.68,.15,-1.68,.32,.3,3.36,end)
 for(const y of [.39,.57,2.69,2.87,3.03])timber(0,y,-1.68,4.88,.16,3.36,y<1?end:cedar)
 for(const x of [-2.34,-1.08,1.08,2.34]){
  for(let i=0;i<4;i++)timber(x,.91+.49*i,-1.68,.2,.48,3.36,i%2?cedar:0xc3894e)
 }
 timber(0,1.64,-3.26,4.7,1.98,.19,end)
 for(const s of pm){
  for(let j=0;j<2;j++){
   const x=1.7*s,z=-.53-j
   pot(x,1.02,z,.37,.25,.73,0x974522)
   pot(x,1.51,z,.224,.37,.26,0xba6231)
   pot(x,1.7,z,.231,.189,.12,0x5d3621)
  }
 }
 for(let j=0;j<4;j++){
  const x=.97-j*.112,y=.66+j*.102,h=1.81-j*.21
  for(const s of pm)box(s*(x-.054),y+h/2,-.82,.107,h,1.64,[black,0x623426,red,amber][j])
  for(const b of [y+.05,y+h-.05])box(0,b,-.82,x*2,.1,1.64,[black,0x623426,red,amber][j])
 }
 box(0,1.56,-.688,1.1,1.14,1.37,0x502326)
 finish()
 const sealed=begin('夯填与封土')
 box(0,10.37,-8.5,3.11,11.3,6.99,fill,soil)
 for(let i=0;i<29;i++){
  const y=4.65+i*.392
  const pair=rings.findIndex((r,j)=>j>0&&r[2]>y)
  const [w,z,h]=rings[pair-1],[a,b,k]=rings[pair],f=(y-h)/(k-h)
  const d=z+(b-z)*f
  box(0,y+.196,-d/2,2*(w+(a-w)*f),.392,d,[0xc88e58,0xc7945f,0xd2a06c,0xbd854e][i%4],soil)
 }
 for(let j=0;j<13;j++){
  const w=10.6-j*.43
  box(0,16.15+j*.3,-w/2,w*2,.31,w,j===12?0x849250:0xa47443,soil)
 }
 finish()
 const base=begin('杉木井椁')
 for(const z of [-2.58,0,2.58])timber(0,-.15,z,4.93,.29,.32,end)
 for(let i=0;i<14;i++)timber(0,.14,(i-6.5)*.48,4.88,.28,.477,i%2?0xa46a3d:0xbc8147)
 for(const s of pm){
  for(const x of [2.33,1.026]){
   const h=x>2?2.09:1.87
   for(let i=0;i<3;i++)timber(s*x,.28+h/3*(i+.5),0,.21,h/3-.008,6.73,[0xbb804a,0xae6d37,0xd49a5c][i])
  }
  for(const z of [3.26,1.89]){
   for(let j=0;j<3;j++)timber(0,.615+j*.671,z*s,4.884,.66,.21,j===2?0xc28a52:0x986037)
   for(const x of [-2.33,-1.026,1.026,2.33]){
    timber(x,2.362,z*s,.134,.083,.148,end)
    pot(x,2.414,z*s,.021,.021,.021,black,8)
   }
  }
 }
 finish()
 const lid=begin('椁盖')
 for(let j=0;j<2;j++)for(let i=0;i<5;i++)timber(0,2.475+.213*j,1.346*(i-2),4.88,.209,1.339,i%2?cedar:0xc9894c)
 finish()
 const goods=[],trays=[]
 function basket(x,z,y=.28,r=.42,h=.73){
  pot(x,y+h/2,z,r,r*.94,h,0xaa6c34,18)
  for(let j=0;j<10;j++)pot(x,y+h*(j+.5)/10,z,r*(.956+j*.006),r*(.956+j*.006),.031,j%2?amber:0xdd9950,18)
  for(let j=0;j<10;j++){
   const a=j*pi/5
   box(x+r*Math.sin(a),y+h*.54,z+r*Math.cos(a),.042,h,.026,0x80522f,null,a)
  }
  pot(x,y+h+.04,z,r*1.036,r*1.036,.082,0x80522f)
  pot(x,y+h+.09,z,r*.937,r*.937,.029,0xe2ac64)
  for(const s of pm)box(x+s*r*.54,y+h+.112,z,.043,.025,r*1.48,end)
 }
 function jar(x,z,r,h){
  const b=.28
  pot(x,b+h*.25,z,r,r*.56,h*.5,0x574037)
  pot(x,b+h*.66,z,r*.48,r,h*.32,0x6d5444)
  pot(x,b+h*.89,z,r*.46,r*.45,h*.14,0x594230)
  pot(x,b+h*.976,z,r*.6,r*.6,h*.05,0x9f6d42)
  pot(x,b+h*.98,z,r*.428,r*.428,.04,black)
  for(const s of pm)oval(x+s*r*.93,b+h*.59,z,.061,.082,.081,end)
 }
 function cup(x,y,z,r){
  pot(x,y+.042,z,r,r*.63,.084,black)
  pot(x,y+.087,z,r*.86,r*.86,.014,red)
  for(const s of pm)oval(x+s*r,y+.071,z,r*.31,.016,r*.48,amber)
 }
 function figure(x,z,k){
  const c=[0x7c3425,0x353836,0xc18e46,0x903821][k%4]
  pot(x,.663,z,.128,.19,.756,c)
  pot(x,1.156,z,.193,.124,.266,c)
  pot(x,1.051,z,.165,.16,.06,black)
  oval(x,1.44,z,.12,.161,.113,0xcf9058)
  oval(x,1.548,z-.014,.13,.08,.127,black)
  oval(x,1.623,z-.04,.065,.063,.07,black)
  for(const s of pm){
   oval(x+.051*s,1.465,z+.103,.022,.009,.009,black)
   oval(x+.148*s,1.14,z+.045,.079,.147,.123,c)
   oval(x+.091*s,1.16,z+.156,.093,.055,.048,amber)
  }
 }
 // Show the contents of each compartment separately on its own cut floor.
 for(const [i,[x,z,w,d]] of [[0,-2.57,4.45,1.16],[1.68,0,1.1,3.55],[0,2.57,4.45,1.16],[-1.68,0,1.1,3.55]].entries()){
  trays[i]=begin('边箱底板')
  for(let j=0;j<5;j++)timber(x,.14,z+(j-2)*d/5,w,.28,d/5-.006,j%2?cedar:0xcf9057)
  finish()
 }
 goods[3]=begin('西边箱')
 for(let i=0;i<4;i++){
  basket(-1.67,-1.32+i*.88,.28,.414,.67+i%2*.23)
  if(i<2)basket(-1.67,-1.32+i*.88,1.08+i%2*.23,.39,.55)
 }
 // A stringed instrument and two patterned textile rolls.
 timber(-1.261,.45,-.25,.197,.334,1.63,0x664124)
 for(let i=-3;i<=3;i++)box(-1.26+.023*i,.624,-.25,.007,.011,1.575,amber)
 for(const [i,col] of [red,0x486458].entries())mesh(new T.CylinderGeometry(.11,.11,.62,16),col,-1.67,1.406,1.19-i*.24,1,1,1,null,0,pi/2)
 finish()
 goods[1]=begin('东边箱')
 for(let i=0;i<4;i++)for(const x of [1.42,1.92])figure(x,-1.48+i*.58,i+(x<1.6?0:1))
 for(const z of [.84,1.45])basket(1.69,z,.28,.3,.6)
 finish()
 goods[2]=begin('南边箱')
 for(let j=0;j<6;j++){
  const x=-1.82+.716*j
  jar(x,2.326,.29,j%2?.8:1.04)
  if(j%2)basket(x,2.89,.28,.259,.86)
  else jar(x,2.89,.204,.49)
 }
 finish()
 goods[0]=begin('北边箱')
 for(const x of [-1.82,1.82])for(const z of [-2.89,-2.36])figure(x,z,x>0?0:1)
 box(0,.872,-3.025,2.56,1.18,.081,0x6b251b)
 for(let j=-8;j<=8;j++)box(j*.143,.92,-2.977,.037,1.07,.021,j%2?amber:0xb95532)
 for(const x of [-.64,.64]){
  box(x,.58,-2.49,1.07,.117,.7,black)
  box(x,.644,-2.49,1.012,.018,.64,red)
  for(const i of pm)for(const j of pm)box(x+i*.405,.408,-2.49+j*.236,.078,.256,.075,black)
  for(const i of [-1,0,1])for(const j of pm)cup(x+i*.31,.657,-2.49+j*.14,.109)
 }
 finish()
 const coffins=[]
 for(let i=0;i<4;i++){
  const w=1.78-.24*i,d=3.45-.32*i,h=1.74-.24*i,y=.28+.116*i,c=[0x231d1d,0x352321,red,0x76291e][i]
  const body=begin(['黑漆素棺','黑地彩绘棺','朱地彩绘棺','锦饰内棺'][i])
  box(0,y+.056,0,w,.112,d,c)
  for(const s of pm){
   box(s*(w/2-.052),y+h/2,0,.103,h,d,c)
   box(0,y+h/2,s*(d/2-.054),w-.2,h,.107,c)
   if(i>0){
    mesh(new T.PlaneGeometry(w-.08,h-.12),0xffffff,0,y+h/2,s*(d/2+.003),1,1,1,designs[i],s===1?0:pi)
    mesh(new T.PlaneGeometry(d-.03,h-.12),0xffffff,s*(w/2+.003),y+h/2,0,1,1,1,designs[i],pi/2*s)
   }
  }
  finish()
  const cap=begin(body.name+' · 盖')
  box(0,y+h+.053,0,w+.025,.103,d+.025,c)
  if(i)panel(0,y+h+.109,0,w-.048,d-.048,designs[i])
  finish();coffins.push([body,cap])
 }
 const banner=begin('T 形帛画')
 const outline=new T.Shape()
 for(const [i,[x,y]] of [[0,0],[1,0],[1,.24],[.76,.24],[.76,1],[.24,1],[.24,.24],[0,.24]].entries()){
  if(i)outline.lineTo(x,y);else outline.moveTo(x,y)
 }
 outline.closePath()
 const g=new T.ShapeGeometry(outline),uv=g.attributes.uv
 for(let i=0;i<uv.count;i++)uv.setY(i,1-uv.getY(i))
 g.translate(-.5,-.5,0).rotateX(pi/2)
 mesh(g,0xffffff,0,1.764,0,.93,1,2.1,silk)
 finish()
 // The cutaway above remains separate from the fictional underground walk.
 const walk=begin('封土之下 · 盗洞与井椁')
 const dirt=canvas(512,512,(c,w,h)=>{
  const raw=c.createImageData(w,h)
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){
   const a=i*pi/256,b=j*pi/256,t=b+.14*Math.sin(2*a+b)+.057*Math.sin(5*a-2*b)
   const v=173+16*Math.cos(4*t)+7*Math.sin(23*t)+6*Math.sin(38*t+2*a)+13*Math.cos(5*a+4*b)+random()*59
   raw.data.set([v,v,v,255],4*(j*w+i))
  }
  c.putImageData(raw,0,0)
  for(let i=0;i<3700;i++){
   const x=random()*w,y=random()*h,r=.24+random()**4*3
   c.fillStyle=i%2?'#39272352':'#ffdeb23d';c.beginPath()
   c.ellipse(x,y,r*1.5,r*.72,random()*.82-.41,0,pi*2);c.fill()
  }
 })
 dirt.wrapS=dirt.wrapT=T.RepeatWrapping
 const clayWall=0xab7952
 // A continuous rough skin with shared vertices, including the arch.
 function earth(rows,cols,at,color,scaleU,scaleV){
  const verts=[],uv=[],ix=[]
  for(let j=0;j<=rows;j++)for(let i=0;i<=cols;i++){
   const u=i/cols,v=j/rows
   verts.push(...at(u,v,i,j));uv.push(u*scaleU,v*scaleV)
   if(i&&j){const k=j*(cols+1)+i;ix.push(k-cols-2,k-cols-1,k,k-cols-2,k,k-1)}
  }
  const g=new T.BufferGeometry()
  g.setAttribute('position',new T.Float32BufferAttribute(verts,3))
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.setIndex(ix);g.computeVertexNormals()
  mesh(g,color,0,0,0,1,1,1,dirt)
 }
 earth(49,22,(u,v)=>{
  const z=top+v*(landing-top),a=pi*(u-.5),dx=Math.sin(a)
  const r=1.44+.084*Math.cos(z*1.9+a*3)+random()*.122
  return [bend(z)+dx*r,level(z)+(3.56+random()*.18)*Math.cos(a)-.23,z]
 },clayWall,2.4,4.5)
 earth(49,12,(u,v)=>{
  const z=top+v*(landing-top)
  return [bend(z)+3.6*(u-.5),level(z)-random()*.025,z]
 },0x986f4b,1.25,4.5)
 box(0,level(top)+1.47,top-.055,4,4.2,.15,0x624838,dirt)
 // A broken rim at the junction closes the gap between tunnel and chamber.
 const arch=[[-4.6,-.32],[-1.29,-.32],[-1.27,1.63],[-1.1,2.38],[-.74,2.95],[-.3,3.19],[.29,3.23],[.81,2.89],[1.12,2.28],[1.28,1.42],[1.29,-.32],[4.6,-.32]]
 const hole=new T.Shape()
 hole.moveTo(-4.6,4.8);for(const [x,y] of arch)hole.lineTo(x,y)
 hole.lineTo(4.6,4.8);hole.closePath()
 mesh(new T.ExtrudeGeometry(hole,{depth:.18,bevelEnabled:false}),clayWall,0,deck,landing-.17,1,1,1,dirt)
 earth(27,24,(u,v)=>[(u-.5)*9.3,deck+4.26+random()*.27+.08*Math.cos(u*21+v*4),v*10.74-5.4],0x765139,3,3)
 earth(25,22,(u,v)=>[(u-.5)*9.3,deck-random()*.02,v*10.74-5.37],0x836347,3,3)
 for(const s of pm)earth(14,36,(u,v)=>[s*(4.23+.14*random()+.05*Math.sin(u*16+v*3)),deck+v*5.1-.36,u*10.64-5.28],clayWall,3.5,1.5)
 earth(14,31,(u,v)=>[u*9.3-4.65,deck+v*5.1-.36,5.09+.14*random()],clayWall,3,1.5)
 // The excavated earth stops against charcoal and pale clay beside the timbers.
 for(const s of pm){
  box(2.59*s,deck+.075,0,.27,.22,7.01,0x342b26,stone)
  box(0,deck+.075,3.49*s,4.93,.22,.23,0x302b26,stone)
 }
 function rootlet(a,b,r,col){
  const start=new T.Vector3(...a),end=new T.Vector3(...b),v=end.clone().sub(start)
  const g=new T.CylinderGeometry(r*.72,r,v.length(),6)
  g.applyQuaternion(new T.Quaternion().setFromUnitVectors(new T.Vector3(0,1,0),v.normalize()))
  const center=start.lerp(end,.5)
  mesh(g,col,center.x,center.y,center.z)
 }
 for(let j=0;j<45;j++){
  const z=top+.3+random()*13.3,s=j%2?1:-1
  let a=[bend(z)+s*.59,level(z)+3.28,z]
  for(let k=0;k<5;k++){
   const b=[a[0]+s*.125+random()*.14-.06,a[1]-.12-random()*.17,a[2]+random()*.28-.14]
   rootlet(a,b,.036-k*.006,0x58371e);a=b
  }
 }
 for(let j=0;j<780;j++){
  const s=j%2?1:-1,z=j<340?top+random()*14:-4.94+random()*9.91
  const r=.023+random()**3*.123
  let x=z<landing?bend(z)+s*(1.01+random()*.46):s*(3.89+random()*.4)
  if(j>592)x=s*(2.48+random()*.26)
  if(j>592&&Math.abs(z)>3.48)continue
  mesh(new T.DodecahedronGeometry(1),[0x846046,0x44342b,0xc6a577,0x2f2624][j%4],x,level(z),z,r*1.28,r*.74,r,stone,j,.3)
 }
 // Bronze oil lamps, raised wick and a warm flame with a pale core.
 const bronze=0x74502c,patina=0x45523b
 for(const [x,z] of lamps){
  const y=level(z)
  pot(x,y+.071,z,.139,.213,.14,patina)
  pot(x,y+.163,z,.072,.154,.084,bronze)
  pot(x,y+.5,z,.041,.065,.605,patina)
  for(const h of [.25,.31,.68,.75])pot(x,y+h,z,.074,.073,.035,bronze)
  pot(x,y+.846,z,.215,.065,.124,bronze,24)
  pot(x,y+.929,z,.226,.215,.052,patina,24)
  pot(x,y+.961,z,.207,.21,.017,0x321f12,24)
  pot(x,y+.982,z,.019,.021,.047,0x161209)
  for(let j=0;j<10;j++)oval(x+.185*Math.sin(j*pi/5),y+.905,z+.185*Math.cos(j*pi/5),.034,.056,.039,bronze)
 }
 finish()
 return {groups,walk,pit,cut,lime,carbon,sealed,base,lid,goods,trays,coffins,banner,
  dispose(){for(const g of groups)g.traverse(o=>o.geometry?.dispose());for(const m of materials.values())m.dispose();textures.forEach(t=>t.dispose())}}
}
