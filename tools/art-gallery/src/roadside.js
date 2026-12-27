import {academyRoad} from './bankways.js'
import * as T from 'three'
import {forks,byways} from './byways.js'
import {ridgeways} from './ridgeways.js'
import {lanes} from './villages.js'
import {loc,line,dist} from './walk.js'
import {onTrail} from './paving.js'

// One instanced batch per primitive per stop. All dimensions below use
// survey cells. The local +Z axis points across the trail towards the stop.
export function roadside(root,geo){
 let seed=86613
 const random=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
 const shapes=[new T.BoxGeometry(),new T.DodecahedronGeometry(.5),new T.CylinderGeometry(.44,.5,1,9),new T.ConeGeometry(.5,1,8)]
 const material=new T.MeshLambertMaterial(),items=[],temp=new T.Object3D()
 const timber=0x663a23,gold=0xd39847,stone=0x938974
 function batch(x,z,y,theta,build,radius){
  const g=new T.Group(),lists=shapes.map(()=>[])
  g.position.copy(loc([x,z,y]));g.rotation.y=theta;g.scale.setScalar(.082)
  function add(i,x,y,z,w,h,d,c,roll=0,tilt=0,yaw=0){
   temp.position.set(x,y,z);temp.rotation.set(tilt,yaw,roll,'YXZ')
   temp.scale.set(w,h,d);temp.updateMatrix()
   lists[i].push([temp.matrix.clone(),new T.Color(c)])
  }
  build(add)
  lists.forEach((list,i)=>{
   if(!list.length)return
   const mesh=new T.InstancedMesh(shapes[i],material,list.length)
   list.forEach(([m,c],j)=>{mesh.setMatrixAt(j,m);mesh.setColorAt(j,c)})
   mesh.receiveShadow=true;mesh.castShadow=i===0||i===2
   g.add(mesh)
  })
  g.visible=false;root.add(g);items.push({g,x,z,radius})
 }
 for(const {p:[x,z],kind,dx,dz,path} of forks){
  const floor=geo.base(x,z),angle=Math.atan2(dx,dz)
  batch(x,z,floor,angle,add=>{
   const box=(...args)=>add(0,...args),post=(...args)=>add(2,...args)
   const tea=kind==='tea',look=kind==='look',rice=kind==='rice',straw=['fish','camp','pasture'].includes(kind)
   const roof=straw?0xb48345:tea?0x385556:0x38414b,beam=look?0x943822:timber
   const camp=kind==='camp',pasture=kind==='pasture',fish=kind==='fish'
   const h=look?1.96:camp?.95:pasture?1.52:fish?1.21:rice?1.91:1.75,mid=2.56,w=pasture?1.71:camp?1.12:fish?1.27:1.53
   // Planked deck, stone footings, eaves, mortises and glazed ridge caps.
   box(0,.026,mid,w*2+.32,.16,2.38,stone)
   for(let j=0;j<13;j++)box(0,.12,mid+(j-6)*.173,w*2+.19,.054,.163,j%2?0xa57447:0x8e613b)
   box(0,.073,1.22,w*1.6,.096,.31,0xb4a995)
   for(const s of [-1,1]){
    for(const t of [-1,1]){
     const u=s*(w-.17),v=mid+t*.89
     post(u,.195,v,.23,.18,.23,stone)
     post(u,h/2+.116,v,.133,h-.12,.133,beam)
     for(const a of [.31,h-.28,h-.16])post(u,a,v,.149,.04,.149,gold)
     box(u,h-.05,v,.21,.115,.5,beam)
    }
    box(s*w,h-.39,mid,.096,.11,1.88,timber)
    box(0,h,mid+s*.94,2*w+.42,.18,.14,beam)
    box(0,h+.062,mid+s*1.02,2*w+.44,.036,.034,gold)
    if(camp){
     // Steep A-frame with exposed rafters and a dark open gable.
     box(.74*s,1.05,mid,.13,2.38,2.51,0x93603a,s*.628)
     for(const z of [1.32,2.45,3.8])box(.74*s,1.05,z,.132,2.59,.138,timber,s*.628)
     for(let j=0;j<14;j++)box(.83*s,1.09,1.34+.182*j,.065,2.39,.103,0xc99254,s*.628)
     continue
    }
    for(let i=-9;i<=9;i++){
     const u=(w+.29)*i/9,lift=(i/9)**4*(straw?.05:.18)
     for(let q=0;q<3;q++){
      const a=(q+.5)/3,d=.51*(1-a)**1.62
      box(u,h+.11+d+lift,mid+s*a*1.45,(w+.29)/8.45,.086,.565,roof,0,s*(.53-.174*q))
      box(u,h+.16+d+lift,mid+s*a*1.45,.048,.048,.57,straw?0xc99c60:0x526265,0,s*(.53-.174*q))
     }
    }
    if(!straw){
     const u=s*(w-.43)
     post(u,h-.25,1.41,.016,.43,.016,timber)
     add(1,u,h-.46,1.41,.32,.412,.32,0xdd4a20)
     for(const t of [-1,1])post(u,h-.46+t*.166,1.41,.197,.056,.197,gold)
     post(u,h-.739,1.41,.027,.161,.027,0xb32d1d)
    }
   }
   if(camp)box(0,2.05,mid,.133,.16,3.16,timber)
   else box(0,h+.66,mid,2*w+.74,.12,.143,straw?timber:0x434d52)
   if(rice){
    // Woven sacks, freight scales and a saffron pennant on a tall mast.
    for(let i=0;i<6;i++)add(1,1.46+i%3*.38,.24+Math.floor(i/3)*.33,1.46,.51,.54,.56,i%2?0xa47647:0xd19c60)
    post(2.12,1.55,1.98,.074,3.1,.074,timber)
    box(2.54,2.61,1.98,.83,.72,.036,0x992d21)
    for(const y of [2.28,2.94])box(2.54,y,1.953,.82,.046,.026,gold)
    box(2.53,2.6,1.946,.32,.32,.04,0xffc246,.78)
   }
   if(fish){
    for(let j=0;j<12;j++){
     const x=-1.52+j*.273
     for(const s of [-1,1])box(x,.92,1.56,.014,.72,.014,0xd3be84,s*.47)
     if(j%2)add(1,x,.71,1.48,.113,.316,.076,0xaab3ae,-.15)
    }
   }
   if(look){
    for(let i=-5;i<=5;i++)post(i*.27,.46,3.43,.067,.64,.067,beam)
    box(0,.8,3.43,2.9,.082,.084,beam)
    for(const s of [-1,1])box(s*1.34,.73,mid,.094,.084,1.93,beam)
   }else if(pasture){
    for(const v of [1.71,3.41]){
     for(let j=-1;j<2;j++)box(j*1.2,.51,v,.105,.84,.105,timber)
     for(const a of [.46,.73])box(0,a,v,3.2,.105,.074,0xb97e42)
    }
    for(let j=-1;j<2;j++)post(.78*j,.49,2.54,.8,.83,.8,j?0xd4a644:0xb88642)
   }else if(camp){
    for(let i=0;i<4;i++)add(1,0,.26+i*.16,3,1.61-i*.15,.36,.91,0x775132)
    for(let j=0;j<3;j++)box(.23+j*.15,.72,1.54,.045,1.6,.048,0xc18a46,-.22-j*.12)
   }else{
    box(0,h*.53,3.38,2*w-.33,h-.22,.13,straw?0x91663c:0xedcd94)
    for(let k=-4;k<=4;k++)box(k*(w-.22)/4,h*.52,3.29,.062,h-.18,.06,timber)
    box(.21,.56,2.14,1.66,.116,.52,0xa66837)
    for(const s of [-1,1])box(.21+.65*s,.34,2.14,.093,.47,.32,timber)
    for(let j=0;j<4;j++)post(j*.3-.25,.69,2.13,.14,.15,.14,tea?0xd4e7ca:0x996641)
   }
   // Regional silhouettes. Flank both approaches, keeping the trail open.
   for(const s of [-1,1]){
    if(tea||rice){
     for(let row=0;row<5;row++)for(let k=0;k<14;k++){
      const u=s*(2.15+.56*k),v=1.52+.75*row+.24*Math.sin(.69*k)
      const y=(geo.base(x+dz*u+dx*v,z-dx*u+dz*v)-floor)/.082
      if(tea){
       const ht=.4+random()*.16
       add(1,u,y+.19,v,.84,ht+.28,.81,[0x3c722e,0x468434,0x418432][row%3])
       for(let j=-1;j<=1;j++)add(1,u+.17*j,y+ht,v-.12+random()*.25,.41,.24,.42,random()<.58?0x77ae42:0x599a31)
      }
      else for(let j=-1;j<=1;j++){
       const a=.43+random()*.2
       add(3,u+j*.17,y+a*.43,v,.115,a,.136,0x9a9638,j*.33)
       add(1,u+j*.24,y+a*.85,v,.095,.24,.105,k%2?0xeabc4b:0xd9a336,j*.51)
      }
     }
    }else if(kind==='camp'){
     for(let k=0;k<6;k++)post(s*(2.16+.201*(k%3)),.19+Math.floor(k/3)*.18,2.3,.21,1.7,.21,0x95623c,0,Math.PI/2)
     for(let k=0;k<4;k++)add(1,s*(2.61+.28*k),.16,1.7+.3*k,.6,.7,.53,0x777060)
    }else if(kind==='fish'){
     for(let j=0;j<3;j++){
      const u=s*(2.05+j*.38)
      post(u,.28,2.33,.36,.56,.36,0xc3894a)
      for(let k=0;k<3;k++)post(u,.09+k*.18,2.33,.37,.036,.37,timber)
     }
     for(let j=0;j<26;j++){
      const u=s*(2+random()*1.9),v=1+random()*.4,a=.45+random()*.61
      post(u,a/2,v,.032,a,.032,0x8e9041)
      add(1,u,a,v,.067,.24,.082,0xeccd8e,.3)
     }
    }else if(kind==='pasture'){
     for(let j=0;j<8;j++){
      const u=s*(1.9+j*.96),y=(geo.base(x+dz*u+dx*2,z-dx*u+dz*2)-floor)/.082
      box(u,y+.28,2,.093,.76,.093,timber)
      for(const h of [.28,.51])box(u,y+h,2,1.02,.067,.046,0xac7745)
     }
     post(2.4,.51,3.05,1,1,1,0xd1a349)
     add(3,2.4,1.23,3.05,1.22,.58,1.22,0xe0b354)
    }else{
     for(let j=0;j<8;j++)add(1,s*(2+random()),.21,1.71+random()*1.3,.92,random()+.5,.9,0x737266,.23*j)
    }
   }
  },54)
  for(const [u,v] of [path[0],path.at(-1)]){
   let a,b
   for(let j=0;j<20;j++){
    const x=u+Math.sin(j*2.4)*1.57,z=v+Math.cos(j*2.4)*1.57
    if(!onTrail(x,z)&&geo.base(x,z)>.01&&Math.abs(geo.base(x,z)-geo.base(u,v))<.055){a=x;b=z;break}
   }
   if(a==null)continue
   batch(a,b,geo.base(a,b),0,add=>{
    for(const [h,w,c] of [[.06,.32,stone],[.56,.105,timber],[1.02,.23,gold],[1.29,.09,timber]])
     add(2,0,h,0,w,h===.56?1:.13,w,c)
    add(0,0,1.164,0,.276,.24,.27,0xd65223)
    add(3,0,1.38,0,.49,.25,.48,0x354849)
   },32)
  }
 }
 // Small stops break up the long stretches between named destinations.
 // Allow only flat, dry shoulders away from the deck or another footpath.
 let index=0
 for(const path of [...ridgeways,...lanes]){
  const road=line(path)
  if(road.length<72)continue
  for(let n=34;n<road.length-15;n+=48){
   for(let j=0;j<20;j++){
    const {p:[a,b],yaw}=road.at((n+Math.floor(j/2))/road.length)
    if(a>546&&a<612&&b>505&&b<629||forks.some(f=>dist([a,b],f.p)<6))continue
    const theta=yaw+(j%2?1:-1)*Math.PI/2,dx=Math.sin(theta),dz=Math.cos(theta)
    const x=a+dx*1.98,z=b+dz*1.98,y=geo.base(x,z)
    if(y<.03||onTrail(x,z)||Math.abs(y-geo.base(a,b))>.032||geo.blocked(x,z))continue
    if([1,-1].some(t=>onTrail(x+dz*t,z-dx*t)||Math.abs(geo.base(x+dz*t,z-dx*t)-y)>.023))continue
    const variant=index++%3
    batch(x,z,y,theta,add=>{
     if(variant===0){
      for(const s of [-1,1])add(0,s*.65,.095,0,.24,.68,.34,stone)
      for(let k=-1;k<=1;k++)add(0,0,.443,k*.162,1.96,.122,.148,0x855437)
      add(0,.8,.82,.22,.07,1.61,.07,timber)
      add(0,.8,1.54,.02,.08,.08,.68,timber)
      add(1,.8,1.25,-.2,.36,.48,.36,0xd64624)
     }else if(variant===1){
      for(let k=0;k<6;k++)add(1,Math.sin(k*2)*.066,.084+k*.169,0,1.09-.13*k,.39,.83-.093*k,k%2?0xa9a292:0x797665,.044*k)
      for(const s of [-1,1])add(1,s*.71,.04,.05,.79,.51,.73,0x788465)
     }else{
      for(let i=0;i<5;i++){
       const t=i*.18
       add(2,0,t,.08,.85-t*.39,.18,.85-t*.39,timber)
       if(i%2===0)add(2,0,t,.08,.89-t*.39,.052,.89-t*.39,0x42413a)
      }
      add(2,.52,.52,.12,.084,1.32,.08,timber)
      add(0,.52,1.2,.12,1.23,.118,.121,timber)
      add(2,.92,.82,.12,.39,.48,.39,0xaa713f)
     }
    },35)
    break
   }
  }
 }
 // Verges are clustered by map tile. Foliage and stones never need one
 // draw call per stalk. Avoid bridge decks, village courtyards and water.
 const bins=new Map()
 for(const path of [...ridgeways.slice(1),...byways,...lanes,academyRoad]){
  const road=line(path)
  if(road.length<30)continue
  for(let i=1.7;i<road.length-1;i+=.25+random()*.77){
   if(Math.cos(.69*i)+Math.sin(.36*i+path[0][0])<-.39)continue
   const {p:[a,b],yaw}=road.at(i/road.length)
   if(a>546&&a<612&&b>505&&b<629)continue
   const side=random()<.5?-1:1,offset=side*(.83+random()*.78)
   const x=a+Math.cos(yaw)*offset,z=b-Math.sin(yaw)*offset,y=geo.base(x,z)
   if(y<.016||geo.blocked(x,z)||Math.abs(y-geo.base(a,b))>.054)continue
   if(forks.some(f=>dist([x,z],f.p)<4.4))continue
   const k=Math.floor(x/24)*128+Math.floor(z/24)
   if(!bins.has(k))bins.set(k,[])
   bins.get(k).push([x,z,y,yaw,random()])
  }
 }
 for(const rows of bins.values()){
  const [u,v,h]=rows[0]
  batch(u,v,h,0,add=>{
   for(const [x,z,y,yaw,r] of rows){
    const a=(x-u)*.08182/.082,b=(z-v)*.08312/.082,c=(y-h)/.082
    if(r<.34){
     const w=.08+.27*random()
     add(1,a,c+w*.073,b,w*1.31,w*.66,w,random()<.5?0x918771:0x807e64,random(),0,yaw)
    }else{
     for(let j=-3;j<=3;j++){
      const t=.082+random()*.185
      add(3,a+j*.053,c+t*.34,b+random()*.21,.054,t,.056,j%2?0x799439:0x597c38,-j*.28)
      if(r>.88&&j%2===0)add(1,a+j*.052,c+t*.75,b+.081,.058,.053,.064,r>.947?0xf9dc74:0xffddda)
     }
    }
   }
  },45)
 }
 return {
  update(p){for(const {x,z,g,radius} of items)g.visible=Math.abs(p[0]-x)<radius&&Math.abs(p[1]-z)<radius},
  dispose(){for(const {g} of items){g.removeFromParent();for(const mesh of g.children)mesh.dispose()}
   for(const shape of shapes)shape.dispose()
   material.dispose()
  }
 }
}
