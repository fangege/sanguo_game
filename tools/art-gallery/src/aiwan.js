import * as T from 'three'
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js'
import {aiwan,creek,rest,water,channel,streamX} from './gorge.js'
import {world} from './changsha.js'
const loc=([x,z,y])=>world([x,z]).setY(y)

// The pavilion is beside the route, open on all sides. Its raised flags,
// vermilion columns, brackets and tiled roofs form one static draw call.
export function garden(district){
 const parts=[],root=new T.Group()
 root.name='清风峡 · 爱晚亭'
 const ox=aiwan[0],oz=616.93
 root.position.copy(loc([ox,oz,.851]))
 function add(geo,col,x,y,z,yaw=0){
  geo.rotateY(yaw);geo.translate(x,y,z)
  const g=geo.index?geo.toNonIndexed():geo
  if(g!==geo)geo.dispose()
  g.deleteAttribute('uv')
  const rgb=[],c=new T.Color(col)
  for(let i=0;i<g.attributes.position.count;i++)rgb.push(c.r,c.g,c.b)
  g.setAttribute('color',new T.Float32BufferAttribute(rgb,3))
  parts.push(g)
 }
 const box=(x,y,z,w,h,d,c,a)=>add(new T.BoxGeometry(w,h,d),c,x,y,z,a)
 const post=(x,y,z,r,h,c,t=r,n=12)=>add(new T.CylinderGeometry(t,r,h,n),c,x,y,z)
 const red=0x9e2719,paint=0xc33c20,ink=0x262e33,teal=0x16665d,gold=0xe6b04c
 box(0,-.013,0,.197,.026,.186,0x645f55)
 for(let i=-2;i<=2;i++)for(let j=-2;j<=2;j++)
  box(i*.039,.0006,j*.037,.0388,.0022,.0367,(i+j)%2?0xa99c7e:0xc2b295)
 for(const x of [-.068,.068])for(const z of [-.068,.068]){
  post(x,.008,z,.012,.013,0x8c8272,.009,8)
  post(x,.069,z,.0079,.116,red,.0067)
  for(const h of [.016,.106,.114])post(x,h,z,.0087,.0024,gold)
  for(const [w,y,c] of [[.022,.119,teal],[.031,.125,paint],[.044,.131,teal]]){
   box(x,y,z,w,.005,.012,c);box(x,y,z,.012,.005,w,c)
  }
  post(x,.159,z,.005,.048,paint)
  const u=x*1.35,v=z*1.35
  post(u,.122,v,.001,.025,ink)
  post(u,.103,v,.007,.018,0xe4491d,.007,8)
  for(const y of [.093,.113])post(u,y,v,.005,.003,gold)
  post(u,.086,v,.0014,.012,paint)
 }
 for(let i=0;i<4;i++){
  const theta=i*Math.PI/2
  const side=(w,y,r,h,d,c,off=0)=>box(Math.sin(theta)*r+Math.cos(theta)*off,y,Math.cos(theta)*r-Math.sin(theta)*off,w,h,d,c,theta)
  for(const s of [-1,1]){
   side(.042,.027,.071,.004,.014,red,.047*s)
   side(.042,.047,.071,.004,.006,paint,.047*s)
   for(let j=0;j<5;j++)side(.003,.026,.071,.042,.003,red,s*(.027+j*.008))
  }
  for(const [h,c] of [[.116,ink],[.12,teal],[.127,red],[.132,gold],[.17,red],[.176,teal],[.18,gold]]){
   side(.161,h,.068,h===.132||h===.18?.002:.006,.009,c)
  }
  for(let j=-5;j<=5;j++)side(.004,.166,.068,.018,.004,red,j*.011)
  side(.077,.109,.074,.026,.004,gold)
 }
 function roof(r,y,rise,upper){
  const pt=(i,t,u,lift=0)=>{
   const a=Math.PI*.5*i,w=r*(1-(upper?.965:.62)*t)
   const z=w*(1+.10*u**4*(1-t))
   const h=y+rise*(.42*t+.58*t*t)+.024*u**4*(1-t)**3+lift
   return new T.Vector3(z*Math.sin(a)+z*u*Math.cos(a),h,z*Math.cos(a)-z*u*Math.sin(a))
  }
  for(let i=0;i<4;i++){
   for(let j=-12;j<12;j++){
    const u=j/12,v=(j+1)/12
    const xyz=[]
    for(let k=0;k<8;k++){
     const a=pt(i,k/8,u),b=pt(i,k/8,v),c=pt(i,(k+1)/8,u),d=pt(i,(k+1)/8,v)
     xyz.push(...a.toArray(),...c.toArray(),...b.toArray(),...b.toArray(),...c.toArray(),...d.toArray())
    }
    const g=new T.BufferGeometry()
    g.setAttribute('position',new T.Float32BufferAttribute(xyz,3));g.computeVertexNormals()
    add(g,j%2?0x255c53:0x266c60,0,0,0)
    const curve=new T.CatmullRomCurve3(Array.from({length:6},(_,k)=>pt(i,k/5,u,.0007)))
    add(new T.TubeGeometry(curve,6,j===-12?.0031:.0011,5),j===-12?0x719480:0x407e69,0,0,0)
   }
   for(const [h,c] of [[-.0045,red],[-.001,ink],[.0011,0x548571]]){
    const curve=new T.CatmullRomCurve3(Array.from({length:15},(_,j)=>pt(i,0,j/7-1,h)))
    add(new T.TubeGeometry(curve,18,.0022,6),c,0,0,0)
   }
   const edge=pt(i,0,-1),hook=edge.clone().multiplyScalar(1.09)
   hook.y=edge.y+.016
   add(new T.TubeGeometry(new T.CatmullRomCurve3([pt(i,.25,-1,.003),edge,hook]),8,.0032,6),0x466758,0,0,0)
   post(edge.x,edge.y+.005,edge.z,.003,.007,gold)
  }
 }
 roof(.119,.135,.043,false);roof(.098,.184,.073,true)
 post(0,.255,0,.012,.014,ink,.006)
 post(0,.27,0,.007,.023,gold,.0008)
 add(new T.SphereGeometry(.006,10,6),gold,0,.266,0)
 const body=new T.Mesh(mergeGeometries(parts),new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide}))
 parts.forEach(g=>g.dispose());body.castShadow=body.receiveShadow=true
 root.add(body)
 const label=document.createElement('canvas');label.width=512;label.height=164
 const ctx=label.getContext('2d')
 ctx.fillStyle='#192e2a';ctx.fillRect(0,0,512,164)
 ctx.strokeStyle='#c89c46';ctx.lineWidth=7;ctx.strokeRect(8,8,496,148)
 ctx.font='bold 131px "Noto Serif CJK SC",serif';ctx.fillStyle='#ffe69e'
 ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText('爱晚亭',256,81)
 const map=new T.CanvasTexture(label);map.colorSpace=T.SRGBColorSpace
 const board=new T.PlaneGeometry(.074,.0235),mat=new T.MeshBasicMaterial({map})
 for(let i=0;i<4;i++){
  const m=new T.Mesh(board,mat);m.rotation.y=i*Math.PI/2
  m.position.set(.0762*Math.sin(m.rotation.y),.109,.0762*Math.cos(m.rotation.y));root.add(m)
 }
 district.group.add(root)
 return ()=>{root.removeFromParent();map.dispose();mat.dispose();board.dispose();body.material.dispose();body.geometry.dispose()}
}

// Low stone arch, rippled shallows and bank stones. The bed was carved into
// the terrain before height sampling so that it remains below the bridge.
export function brook(root,geo,stones,beam){
 const xyz=[],uv=[],indices=[],cx=creek[0],cz=creek[1]
 for(let j=0;j<=96;j++){
  const z=613.3+7.86*j/96
  for(let k=-6;k<=6;k++){
   const x=streamX(z)+k*channel(z)*.21
   const v=loc([x,z,water(z)])
   const i=xyz.length/3;xyz.push(...v.toArray());uv.push(k/6,j/12)
   if(j&&k>-6)indices.push(i-14,i-1,i,i-14,i,i-13)
  }
 }
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(xyz,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2))
 g.setIndex(indices);g.computeVertexNormals()
 const m=new T.MeshLambertMaterial({color:0x47bfb6,side:T.DoubleSide}),flow={value:0}
 m.onBeforeCompile=s=>{
  s.uniforms.current=flow
  s.vertexShader='varying vec2 ribbon;\n'+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\n ribbon=uv;')
  s.fragmentShader='varying vec2 ribbon;uniform float current;\n'+s.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
   float x=ribbon.x,v=ribbon.y-current*.48;
   float f=sin(v*37.+sin(x*14.+v)*3.+sin(x*6.-v*4.));
   float spark=smoothstep(.86,.99,f)*smoothstep(.15,.83,cos(x*9.+v*11.));
   diffuseColor.rgb=mix(vec3(.018,.28,.31),diffuseColor.rgb,smoothstep(.12,.77,abs(x)));
   diffuseColor.rgb+=vec3(.39,.46,.39)*(spark+.41*smoothstep(.61,.76,abs(x))); `)
 }
 const river=new T.Mesh(g,m);river.receiveShadow=true;root.add(river)
 const rocks=new T.InstancedMesh(new T.DodecahedronGeometry(1,0),new T.MeshLambertMaterial(),124)
 const tmp=new T.Object3D();rocks.count=0
 for(let j=0;j<110;j++){
  const z=613.95+j*.062,x=streamX(z)+(j%2?1:-1)*channel(z)*(.76+.38*Math.sin(13*j))
  const y=geo.base(x,z),r=.007+.012*(.5+.5*Math.cos(j*2.7))
  tmp.position.copy(loc([x,z,y-.003]));tmp.scale.set(r*1.4,r,r*1.18);tmp.rotation.set(.24*j,j,.34);tmp.updateMatrix()
  rocks.setMatrixAt(rocks.count,tmp.matrix)
  rocks.setColorAt(rocks.count++,new T.Color([0x808071,0x636549,0x566456,0x8d917b,0x6a7042][j%5]))
 }
 rocks.castShadow=rocks.receiveShadow=true;root.add(rocks)
 for(const sign of [-1,1]){
  const z=cz+sign*.49
  for(let j=-10;j<=10;j++){
   const x=cx+j*.133,h=.012+.039*(j/10)**2
   beam(stones,loc([x,z,.807-h/2]),.0115,h,.009,0x7f7a68)
   if(j%5===0){
    beam(stones,loc([x,z,.832]),.009,.047,.009,0x918b73)
    beam(stones,loc([x,z,.858]),.011,.006,.011,0xbfb597)
   }
  }
  for(const h of [.829,.845])beam(stones,loc([cx,z,h]),.223,.004,.006,0xb5af93)
 }
 return {tick(t){flow.value=t},dispose(){river.removeFromParent();rocks.removeFromParent();g.dispose();m.dispose();rocks.geometry.dispose();rocks.material.dispose();rocks.dispose()}}
}
