// Changsha's modular Blender bake is bundled with the authenticated client.
// One vertex-coloured draw per character. No material clones per garment.
import * as T from 'three'
import atlas from '../out/cast.json' with {type:'json'}
const dyes=Object.keys(atlas.colors)
const cloth=['30597b','206762','914233','506c52','95602c','67547a','4c6976','925546']
const tones=['bd7950','cc8b60','da9c6c','bf8053']
const outfits={
 '旅人':['Square','Books','Skirt'],'书院学子':['Square','Books','Skirt'],
 '守兵':['Plumed','Pike','Cuirass'],'铺卒':['Plumed','Sack','Cuirass'],
 '街坊长者':['Bonnet','Fan','Skirt'],'牧童':['Topknot','Reed'],
 '插秧妇':['Pins'],'采莲人':['Pins','Bucket'],'汲水人':['Pins','Bucket'],
 '菜农':['Straw','Pack'],'萝卜农':['Straw','Pack'],'挑菜人':['Scarf','Pack'],'挑菜商':['Bonnet','Pack'],
 '采药人':['Straw','Medic'],'药师':['Bonnet','Medic','Skirt'],'樵夫':['Scarf','Firewood'],'樵户':['Straw','Firewood'],
 '渡工':['Straw','Oar'],'铁匠':['Scarf','Hammer','Apron'],'厨子':['Scarf','Paddle','Apron'],
 '肉贩':['Scarf','Knife','Apron'],'跑堂':['Scarf','Tray','Apron'],'茶博士':['Bonnet','Tray','Skirt'],
 '茶肆掌柜':['Bonnet','Fan','Skirt'],'茶摊主':['Pins','Tray','Apron'],'布商':['Pins','Fan','Skirt'],
 '粮船船主':['Bonnet','Fan'],'粮船水手':['Scarf'],'仓吏':['Square',null,'Skirt'],
 '脚夫':['Scarf','Sack'],'货郎':['Scarf','Medic'],'埠头货郎':['Straw','Medic'],
 '鱼贩':['Scarf','Bucket','Apron'],'果商':['Pins','Pack'],'蒸饼贩':['Scarf','Tray','Apron'],
 '水车匠':['Scarf','Hammer'],'马夫':['Scarf','Bucket'],'酱工':['Scarf','Paddle','Apron'],
 '担水人':['Straw','Bucket'],'理网人':['Straw','Bucket'],'网匠':['Scarf','Bucket'],
 '渔夫':['Straw','Bucket'],'渔户':['Straw','Bucket'],'米商':['Bonnet','Sack'],
 '酒客':['Topknot','Fan','Skirt'],'赶集人':['Scarf','Pack'],'粮车夫':['Scarf'],
 '开福香客':['Pins',null,'Skirt'],'麓山香客':['Topknot',null,'Skirt']
}
const heads={Straw:'Hat',Plumed:'Helm',Pins:'Knot',Topknot:'Knot'}
const body=['Coat','Hem','Collar','Sash','Trousers','Wraps','Shoes','Sleeves','Hands','Face']
const handTools=new Set(['Pike','Hoe','Oar','Hammer','Reed','Knife','Bucket','Fan','Tray','Paddle'])
export function costume({job,i,kind},lod,carrying=true){
 const [hat,equipment,dress]=outfits[job]||(kind==='乡野'?['Straw','Hoe']:[['Bonnet',null,'Skirt'],['Scarf'],['Pins',null,'Skirt'],['Topknot','Fan']][i%4])
 const prop=carrying?equipment:null
 const girl=hat==='Pins',elder=job==='街坊长者',small=job==='牧童',player=job==='旅人'
 const tone=player?'176060':hat==='Plumed'?'893426':job==='书院学子'?['244873','215761'][i%2]:cloth[(i*3+1)%cloth.length]
 const colors={靛青短褂:tone,cloth:tone,肤色:tones[girl?2:i%4],腰封:girl?'c46343':player?'87422f':'703b2b',
  织带:girl?'f3c384':player?'a7d6bf':'94b8a7',麻布裤:i%2?'3b3d4d':'493a37'}
 if(girl)Object.assign(colors,{cloth:['9e4640','426d6d','395079','965058'][i%4],织带:'e0bc75'})
 if(elder)Object.assign(colors,{hair:'c6beb2',beard:'ded3be',发眉:'887c71'})
 const whiskers=elder||(!small&&!girl&&!player&&job!=='书院学子'&&i%3!==0)
 const level=lod===1?'Mid':'Far'
 const pieces=lod?[level,level+(heads[hat]||'Cap')]:[...body,hat]
 if(!lod){
  if(dress==='Apron'||dress==='Skirt')pieces[pieces.indexOf('Trousers')]='UnderRobe'
  if(girl)pieces.push('WrapTop')
  if(dress==='Skirt'||dress==='Cuirass')pieces.push('LongSleeve')
  if(whiskers)pieces.push('Whiskers')
  if(elder)pieces.push('Elder')
  if(dress)pieces.push(dress)
 }else if(dress==='Skirt'&&lod===1)pieces.push('MidRobe')
 if(prop){
  if(!lod||prop==='Pike'||prop==='Oar'||lod===1&&handTools.has(prop))pieces.push(prop)
  else if(!handTools.has(prop))pieces.push(level+'Bag')
 }
 return {pieces,colors,prop,hat,dress,small,girl,elder,player}
}
function geometry(rig,pieces,colors,profile,exhibit){
 const channels=exhibit?[]:null
 const names=Object.keys(atlas.rigs[rig])
 const rgb=dyes.map(k=>new T.Color('#'+(colors[k]||atlas.colors[k])).toArray())
 const pos=[],col=[],joint=[],weight=[],ix=[]
 for(const key of pieces){
  const [bones,data,indices]=atlas.parts[key],start=pos.length/3,remap=bones.map(b=>names.indexOf(b))
  if(remap.includes(-1))throw Error('Missing joint '+key)
  for(let i=0;i<data.length;i+=7){
   let x=data[i]/5000,y=data[i+1]/5000,z=data[i+2]/5000
   if((key==='Face'||key==='Whiskers')&&profile){
    const jaw=T.MathUtils.smoothstep(1.54-y,0,.145)
    x*=1+profile*jaw
    y+=profile*.058*jaw
    if(profile<0&&dyes[data[i+3]]==='发眉'&&y<1.589&&z>.13)y=1.57+(y-1.57)*.74
   }
   pos.push(x,y,z)
   channels?.push(data[i+3])
   col.push(...rgb[data[i+3]])
   joint.push(remap[data[i+4]],remap[data[i+5]],0,0)
   weight.push(data[i+6]/255,1-data[i+6]/255,0,0)
  }
  for(const i of indices)ix.push(start+i)
 }
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(pos,3))
 g.setAttribute('color',new T.Float32BufferAttribute(col,3))
 g.setAttribute('skinIndex',new T.Uint16BufferAttribute(joint,4))
 g.setAttribute('skinWeight',new T.Float32BufferAttribute(weight,4))
 if(channels)g.userData.channels=new Uint8Array(channels)
 g.setIndex(ix);g.computeVertexNormals();g.computeBoundingSphere()
 return g
}
export function wardrobe(exhibit=false){
 const material=new T.MeshLambertMaterial({vertexColors:true})
 const cache=new Map(),skins=new Set()
 function skin(rig,pieces,colors={},profile=0){
  const key=pieces.join('/')+JSON.stringify(colors)+profile
  if(!cache.has(key))cache.set(key,geometry(rig,pieces,colors,profile,exhibit))
  const mesh=new T.SkinnedMesh(cache.get(key),material),bones={}
  for(const [name,[x,y,z,parent]] of Object.entries(atlas.rigs[rig])){
   const b=bones[name]=new T.Bone()
   b.name=name;b.position.set(x,y,z)
   if(parent)b.position.sub(new T.Vector3().fromArray(atlas.rigs[rig][parent]))
   ;(bones[parent]||mesh).add(b)
  }
  mesh.bind(new T.Skeleton(Object.values(bones)))
  mesh.name=rig;mesh.castShadow=mesh.receiveShadow=true
  mesh.boundingSphere=mesh.geometry.boundingSphere.clone()
  mesh.boundingSphere.radius*=1.6
  skins.add(mesh.skeleton)
  return {mesh,bones}
 }
 function person(o){
  const root=new T.Group(),levels=[]
  root.name=o.id||'旅人'
  let active=null
  function pose(lod,time,phase,walk,activity=''){
   // Dock workers return empty-handed. Long poles are only used afloat.
   const carrying=o.job==='脚夫'&&o.freight!=null?activity==='负粮上岸':
    o.job==='渡工'?activity==='撑篙':o.job==='肉贩'?!walk:true
   const slot=lod+(carrying?0:3)
   if(!levels[slot]){
    const look=costume(o,lod,carrying)
    const {mesh,bones}=skin('human',look.pieces,look.colors,lod?0:look.girl?-.175:look.small?.185:look.elder?-.076:((o.i%4)-1)*.067)
    levels[slot]={mesh,bones,look}
    const width=look.small?.97:look.girl?.91:look.dress==='Apron'?1.09:1
    mesh.scale.set(width,look.player?1:.966+(o.i%5)*.014,1)
   }
   if(active!==levels[slot]){
    if(active)active.mesh.removeFromParent()
    active=levels[slot];root.add(active.mesh)
   }
   const {bones:b,look:{prop,small,elder,dress,player}}=active
   const tending=!walk&&/锄草|清点|配药|除草|翻晒|筛茶|插秧|采摘|采菜|整理|收拢|锻铁|烹饪|理网|下网|系缆|汲水|拾柴|撑篙|拴马|打包/.test(activity)
   const sway=Math.sin(time*1.41+o.i),work=tending?.5+.5*Math.sin(time*3.1+o.i):0
   const gait=walk?Math.sin(phase):0,roll=walk?Math.cos(phase):0
   const lean=elder?.13:prop==='Sack'||prop==='Pack'?.115:player?.047:.031
   const reach=tending?(prop==='Hammer'?.13:prop==='Oar'?.16:.33)*work:0
   b.Hip.position.set(.011*roll,.806-.031*gait*gait,0)
   b.Hip.rotation.y=-.062*gait
   b.Chest.rotation.set(lean+.016*sway+reach+.028*Math.abs(roll),.117*gait,0)
   b.Head.rotation.set(-lean-.01*sway-.35*reach,.118*sway-.051*gait,.024*Math.cos(time+o.i))
   if(small)b.Head.scale.setScalar(1.13)
   for(const s of [-1,1]){
    const bend=Math.max(0,s*roll)**2
    b['Thigh'+s].rotation.set(-s*gait*.2967-.2793*bend,s*.033,0)
    b['Calf'+s].rotation.x=.5934*bend
    b['Foot'+s].rotation.set(s*gait*.2967-.2967*bend,s*.07,0)
    const held=s===1&&handTools.has(prop)
    let upper=.255*s*gait-.052,lower=-.106-.036*sway
    if(tending){upper=-.42-.37*work;lower=-.34-.18*work}
    if(held){
     upper=-.185+.035*gait;lower=-.39
     if(prop==='Hammer'||prop==='Paddle'){upper=-.26-.84*work;lower=-.32-.46*work}
     if(prop==='Oar'||prop==='Hoe'){upper=-.28-.46*work;lower=-.33}
     if(prop==='Tray'||prop==='Fan'){upper=-.25;lower=-.99}
     if(prop==='Bucket'){upper=-.07+.085*gait;lower=-.11}
    }
    b['Arm'+s].rotation.set(upper,0,s*(dress==='Cuirass'||held?.138:.065))
    b['Forearm'+s].rotation.x=lower
    const tip=prop==='Oar'?-.28+.53*work:prop==='Hoe'?-.32+.27*work:prop==='Hammer'?-.27-.87*work:0
    b['Palm'+s].rotation.set(held?tip-upper-lower-b.Chest.rotation.x:0,0,held?-.128:0)
   }
   return active
  }
  return {root,pose}
 }
 function beast(kind){
  const {mesh,bones:b}=skin(kind,[kind])
  const dog=kind==='Dog',bull=kind==='Buffalo',bird=!dog&&!bull
  function pose(t,walking,rest=false){
   const f=t*(bull?2.45:dog?6.26:7.08),step=walking?Math.sin(f):0
   const peck=Math.pow(Math.max(0,Math.sin(t*(bird?2.3:1.04))),3)
   const lean=rest?.34:bull&&!walking?.36+.42*peck:bird?.54*peck:dog?.13*peck:0
   b.Head.rotation.set(lean+.035*step,.126*Math.sin(.94*t),dog?.091*Math.sin(1.6*t):0)
   b.Chest.rotation.x=.014*Math.sin(t*2.1)
   b.Tail.rotation.y=Math.sin(t*(dog?6.3:2.1))*(rest?.04:dog?.51:.23)
   for(const s of [-1,1]){
    for(const limb of bird?['F']:['F','B']){
     const key=limb+s,side=limb==='F'?s:-s
     const lift=walking?Math.max(0,side*Math.cos(f))**2:0
     const arc=(bird?.31:bull?.17:.21)*side*step
     const flex=lift*(limb==='B'||bird?-.55:.61)
     b[key].rotation.x=arc-flex*.51
     b['K'+key].rotation.x=flex
     b['Toe'+key].rotation.x=-arc-flex*.49
    }
    if(bird)b['Wing'+s].rotation.z=s*(.038+.153*Math.pow(Math.max(0,Math.sin(2*t)),8))

   }
  }
  return {mesh,pose}
 }
 return {person,beast,dispose(){
  for(const s of skins)s.dispose()
  for(const g of cache.values())g.dispose()
  cache.clear();skins.clear();material.dispose()
 }}
}
export function traveler(){
 const kit=wardrobe(),hero=kit.person({job:'旅人',i:0,id:'长沙旅人'})
 hero.root.scale.setScalar(.03)
 const pose=(phase,walk=!!phase,t=phase)=>hero.pose(0,t,phase,walk)
 pose(0)
 return {root:hero.root,pose,dispose:kit.dispose}
}
