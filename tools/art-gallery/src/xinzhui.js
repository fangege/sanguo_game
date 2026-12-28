import * as T from 'three'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
import {deck} from './mawangdui-path.js'

// Original fictional elder. Portrait is painted in local facial coordinates.
function portrait(){
 const c=document.createElement('canvas');c.width=512;c.height=640
 const g=c.getContext('2d')
 g.fillStyle='#c5e7df';g.fillRect(0,0,512,640)
 function wash(x,y,w,h,color){
  g.save();g.translate(x,y);g.scale(w,h)
  const r=g.createRadialGradient(0,0,0,0,0,1)
  r.addColorStop(0,color);r.addColorStop(1,color.slice(0,7)+'00');g.fillStyle=r
  g.fillRect(-1,-1,2,2);g.restore()
 }
 function stroke(d,color,w=0){
  const p=new Path2D(d)
  if(w){g.lineWidth=w;g.strokeStyle=color;g.lineCap='round';g.stroke(p)}
  else{g.fillStyle=color;g.fill(p)}
 }
 wash(256,298,213,294,'#fff1dfdb')
 for(let i=0;i<3;i++)stroke('M180 '+(194+i*15)+' q68 14 151 -1','#836a6966',1.45)
 for(const s of [-1,1]){
  g.save();g.translate(256,0);g.scale(s,1)
  wash(110,402,81,65,'#cf8b8d89')
  wash(86,314,75,51,'#68596690')
  stroke('M27 284 Q52 246 97 260 Q125 265 157 281 Q112 271 81 276 Q57 280 27 284','#54616a')
  stroke('M33 275 Q65 252 122 271','#faf2ec9e',4)
  stroke('M36 329 Q72 301 136 325 Q94 349 36 329','#f6fcf4')
  stroke('M33 321 Q85 280 139 318','#865e679e',3)
  stroke('M61 317 Q56 345 84 341 Q101 338 99 314 Z','#163139')
  stroke('M34 330 Q74 294 148 325 L129 330 Q79 310 34 330','#332b3c')
  wash(74,322,6,6,'#ffffff')
  stroke('M45 340 Q86 364 131 332 M66 357 Q100 364 121 350 M136 322 l25 -5 M136 329 l20 6','#7662699e',2.4)
  stroke('M20 350 Q13 381 34 406 M37 420 Q70 442 74 486 M80 490 Q96 520 86 543','#92756e9e',2.4)
  stroke('M4 417 q10 -12 23 -6 q-6 7 -23 6','#73575a')
  g.restore()
 }
 stroke('M196 477 Q231 464 243 466 L256 470 L267 466 Q290 465 316 477 Q258 516 196 477','#a65866')
 stroke('M195 477 Q239 471 256 478 Q285 472 317 477','#573744',3)
 stroke('M232 487 Q253 494 278 487','#ffd3c9aa',3)
 stroke('M222 504 Q258 515 286 504','#69515d77',3)
 const map=new T.CanvasTexture(c);map.colorSpace=T.SRGBColorSpace;map.anisotropy=4
 return map
}
const pi=Math.PI
export function apparition(){
 const root=new T.Group(),parts=[],opacity={value:0},map=portrait()
 root.name='辛追 · 灯下幽魂'
 root.position.set(1.34,deck+.08,-3.88)
 root.rotation.y=Math.atan2(-1.18,-.73)
 const silk=0x438984,deep=0x234457,pearl=0xe3fff0,gold=0xffdb8f,plum=0x884359,hair=0xb8dadc
 function add(g,color){
  const b=g.index?g.toNonIndexed():g
  const a=b.attributes.position,colors=new Float32Array(a.count*3),c=new T.Color(color)
  for(let j=0;j<a.count;j++)c.toArray(colors,j*3)
  b.setAttribute('color',new T.BufferAttribute(colors,3))
  if(b!==g)g.dispose()
  parts.push(b)
 }
 function oval(x,y,z,w,h,d,c,a=0){
  add(new T.SphereGeometry(1,20,14).scale(w,h,d).rotateZ(a).translate(x,y,z),c)
 }
 function cord(points,r,c){
  add(new T.TubeGeometry(new T.CatmullRomCurve3(points.map(a=>new T.Vector3(...a))),Math.max(10,4*points.length),r,6),c)
 }
 // Profiles run hem to collar. A small alternating ripple follows the folds.
 function robe(rows,c,fold=.013){
  const g=new T.BufferGeometry(),p=[],ix=[],uv=[]
  rows.forEach(([y,w,d,x=0,z=0],i)=>{
   for(let j=0;j<48;j++){
    const a=j*pi/24,r=1+fold*(Math.sin(9*a+y)+.47*Math.cos(15*a-2*y))
    p.push(x+w*Math.sin(a)*r,y,z+d*Math.cos(a)*r)
    uv.push(j/48,i/rows.length)
    const k=i*48+j,l=i*48+(j+1)%48
    if(i)ix.push(k-48,l-48,l,k-48,l,k)
   }
  })
  g.setAttribute('position',new T.Float32BufferAttribute(p,3))
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2))
  g.setIndex(ix);g.computeVertexNormals();add(g,c)
 }
 robe([[0,.37,.32],[.21,.32,.27],[.74,.203,.183],[.97,.176,.126]],silk,.065)
 robe([[.14,.348,.303],[.196,.33,.29]],plum,.065)
 robe([[.2,.331,.286],[.22,.326,.281]],gold,.065)
 robe([[.9,.185,.14],[1.03,.2,.147],[1.22,.227,.154],[1.31,.206,.137],[1.35,.08,.1]],deep)
 oval(0,1.36,0,.086,.139,.082,0xc6e8da)
 for(const s of [-1,1]){
  // Full sleeves falling from folded forearms.
  robe([[.65,.074,.102,.275*s,.149],[.71,.135,.166,.281*s,.129],[.9,.149,.183,.284*s,.087],[1.05,.132,.16,.262*s,.046],[1.24,.105,.111,.214*s,0],[1.3,.069,.077,.183*s,0],[1.312,.02,.032,.158*s,0]],silk,.042)
  oval(.196*s,1.025,.18,.177,.107,.106,deep,.32*s)
  oval(.109*s,1,.226,.064,.117,.103,plum,.25*s)
  oval(.088*s,1,.229,.05,.12,.105,gold,.25*s)
  oval(.055*s,1,.247,.074,.069,.079,pearl,.19*s)
  for(const [r,c,y] of [[.026,pearl,.023],[.032,plum,-.013],[.006,gold,-.039]]){
   cord([[.106*s,1.346+y,.023],[.106*s,1.28+y,.112],[.035*s,1.201+y,.164],[-.139*s,1.017+y,.124]],r,c)
  }
  for(let j=0;j<4;j++){
   const x=.212*s+j*.018*s,y=1.23-.041*j
   cord([[x,y,.122],[x+.017*s,y+.017,.119],[x+.037*s,y+.008,.114],[x+.033*s,y-.01,.118],[x+.023*s,y-.009,.123]],.0035,gold)
  }
  cord([[.128*s,.925,.115],[.157*s,.64,.148],[.209*s,.36,.206],[.251*s,.183,.222]],.011,gold)
  cord([[.132*s,.91,.122],[.163*s,.56,.176],[.248*s,.192,.219]],.023,deep)
  cord([[.147*s,.916,.119],[.196*s,.639,.157],[.18*s,.41,.226]],.006,pearl)
  for(let j=0;j<3;j++){
   const y=.305+j*.145,x=(.199-j*.022)*s
   cord([[x,y,.225-j*.024],[x-.087*s,y+.011,.252-j*.027],[x-.072*s,y+.061,.253-j*.027],[x-.048*s,y+.038,.251-j*.027]],.005,gold)
  }
 }
 robe([[.884,.194,.146],[.997,.19,.15]],plum)
 robe([[.883,.196,.148],[.904,.196,.148]],gold)
 cord([[0,.945,.167],[0,.813,.198],[0,.758,.202]],.008,gold)
 add(new T.TorusGeometry(.052,.014,9,32).translate(0,.707,.205),pearl)
 for(let j=-3;j<=3;j++)cord([[0,.647,.212],[j*.004,.564,.228],[j*.009,.463,.251]],.0045,plum)

 // Silver chignon, comb, double jade drops and swept temple locks.
 oval(0,1.608,-.035,.161,.184,.157,hair)
 oval(0,1.785,-.09,.113,.084,.11,0x92b7c9)
 oval(0,1.802,-.097,.091,.079,.113,pearl)
 cord([[-.22,1.747,-.063],[0,1.762,-.057],[.208,1.781,-.078]],.009,gold)
 for(const s of [-1,1]){
  oval(.143*s,1.523,.002,.026,.049,.021,0xd6e9db)
  oval(.146*s,1.478,.021,.013,.013,.014,gold)
  cord([[.146*s,1.478,.021],[.151*s,1.424,.036]],.0035,gold)
  oval(.151*s,1.418,.036,.014,.029,.013,0x81e7ca)
  oval(.079*s,1.707,.066,.094,.057,.087,hair,-s*.38)
  for(let j=0;j<7;j++){
   const k=j*.007
   cord([[s*.004,1.702+k,.152-k*.55],[s*.073,1.684+k,.156-k*.49],[s*(.126+k*.4),1.654+k,.091-k],[s*(.139+k*.26),1.562+k,.046-k],[s*.159,1.521+k,-.031-k]],.006,j%2?pearl:0x7297a9)
  }
  cord([[.126*s,1.644,.099],[.147*s,1.601,.073],[.138*s,1.565,.08],[.151*s,1.514,.058]],.0035,pearl)
  oval(.203*s,1.765+s*.016,-.071,.017,.018,.022,gold)
 }
 oval(0,1.708,.158,.012,.038,.009,gold)
 oval(0,1.696,.167,.012,.019,.006,0x3f9f8b)
 for(let i=0;i<6;i++){
  const a=pi*i/3
  oval(.176+.029*Math.sin(a),1.778+.029*Math.cos(a),-.034,.014,.024,.012,pearl,-a)
 }
 oval(.176,1.778,-.019,.014,.014,.012,gold)
 for(let j=0;j<3;j++){
  const x=.192+j*.014
  cord([[x,1.765,-.036],[x+.007,1.684-j*.022,-.024]],.0025,gold)
  oval(x+.007,1.68-j*.022,-.024,.006,.011,.006,0x80ecdf)
 }
 const skin=new T.SphereGeometry(1,72,60),p=skin.attributes.position
 for(let j=0;j<p.count;j++){
  const b=p.getY(j),x=p.getX(j)*.145*(1+.127*b),y=1.557+.177*b
  let z=p.getZ(j)*.146+.016
  const bump=(u,v,w,h)=>Math.exp(-(((Math.abs(x)-u)/w)**2+((y-v)/h)**2))
  if(z>.036)z+=.031*bump(0,1.518,.019,.049)+.015*bump(.015,1.506,.016,.014)-.013*bump(.053,1.559,.036,.021)+.012*bump(.076,1.52,.045,.031)+.015*bump(0,1.461,.04,.04)
  p.setXYZ(j,x,y,z);skin.attributes.uv.setXY(j,.5+x/.3,(y-1.375)/.365)
 }
 skin.computeVertexNormals()
 const cloth=mergeGeometries(parts)
 parts.forEach(g=>g.dispose())
 // Surface depth keeps eyes and garment embroidery crisp through the spectral tint.
 const depth=new T.MeshBasicMaterial({colorWrite:false,transparent:true,depthWrite:true,side:T.DoubleSide,forceSinglePass:true})
 for(const g of [cloth,skin]){
  const mat=new T.ShaderMaterial({
   vertexColors:g===cloth,uniforms:{opacity,face:{value:map}},transparent:true,depthWrite:false,side:T.DoubleSide,forceSinglePass:true,
   vertexShader:`
    varying vec3 tint,n,look;varying vec2 st;varying float h;
    void main(){
     #ifdef USE_COLOR
      tint=color;
     #else
      tint=vec3(1.);
     #endif
     st=uv;h=position.y;n=normalMatrix*normal;
     vec4 v=modelViewMatrix*vec4(position,1.);
     look=-v.xyz;gl_Position=projectionMatrix*v;
    }`,
   fragmentShader:`
    varying vec3 tint,n,look;varying vec2 st;varying float h;
    uniform sampler2D face;uniform float opacity;
    void main(){
     vec3 base=tint;
     #ifndef USE_COLOR
      base=texture2D(face,st).rgb;
     #endif
     vec3 N=normalize(n);
     float rim=pow(1.-abs(dot(N,normalize(look))),2.7);
     vec3 light=base*(.52+.56*dot(N,normalize(vec3(-.52,.64,.55))))+vec3(.022,.054,.084);
     light+=rim*vec3(.16,.71,.69);
     gl_FragColor=vec4(light,opacity*smoothstep(.025,.57,h)*(.8+.18*rim+.13*smoothstep(1.3,1.5,h)));
     #include <colorspace_fragment>
    }`
  })
  const shell=new T.Mesh(g,depth),m=new T.Mesh(g,mat)
  shell.renderOrder=2;m.renderOrder=3;root.add(shell,m)
 }
 // A soft blue-green halo against the amber lamps.
 const veil=document.createElement('canvas');veil.width=veil.height=128
 const ctx=veil.getContext('2d'),grad=ctx.createRadialGradient(64,64,0,64,64,64)
 grad.addColorStop(0,'#58f7da85');grad.addColorStop(.45,'#4dded648');grad.addColorStop(1,'#4dded600')
 ctx.fillStyle=grad;ctx.fillRect(0,0,128,128)
 const haloMap=new T.CanvasTexture(veil)
 const halo=new T.Sprite(new T.SpriteMaterial({map:haloMap,transparent:true,depthWrite:false,blending:T.AdditiveBlending}))
 halo.scale.set(1.57,2.59,1);halo.position.set(0,1.05,-.22);root.add(halo)
 const light=new T.PointLight(0x64f6eb,1.12,2.45)
 light.position.set(0,.86,.24);root.add(light)
 return {root,show(alpha){
  root.visible=alpha>.005;halo.material.opacity=alpha;opacity.value=alpha;light.intensity=1.12*alpha
 },dispose(){depth.dispose();cloth.dispose();skin.dispose();map.dispose();haloMap.dispose()
  for(const m of root.children)if(m.material&&m.material!==depth)m.material.dispose()}}
}
