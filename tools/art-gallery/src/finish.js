import {Texture,SRGBColorSpace,DataTexture,UnsignedByteType,RGBAFormat,RepeatWrapping,LinearMipMapLinearFilter,LinearFilter,Float32BufferAttribute,Color,Vector3} from 'three'
import {grain} from './grain.mjs'
export const types=['保留原材质','织物','皮革','马毛','钢铁','金铜','木材','石材','瓦面','泥土','植被','毛发','皮肤','彩绘','砖墙']
const [original,cloth,leather,coat,steel,gold,wood,stone,tile,soil,leaf,hair,skin,paint,wall]=types.map((_,i)=>i)
function named(name){
 const m=name.toLowerCase().replace(/\.\d+$/,'')
 if(/肤色|唇色|面部/.test(m))return skin
 if(/木柄/.test(m))return wood
 if(/^战马/.test(m))return coat
 if(/鬃|须发|鹤羽|^fur|feather/.test(m))return hair
 if(/蹄角|缰绳|皮带/.test(m))return leather
 if(/虎睛石|羽轴|眼眸|石榴石|^brook|water|foam|window|black|lantern/.test(m))return original
 if(/金|gold|bronze/.test(m))return gold
 if(/蛇矛|乌铁|黑铁|精钢|钢甲|锁甲|^iron/.test(m))return steel
 if(/鞍毯|外袍|里衣|云边|衣带|纶巾|丝线|披风|绒里|盔缨|内衬|cloth|silk|flag|crimson|rope|^red/.test(m))return cloth
 if(/wood|beam|trunk/.test(m))return wood
 if(/stone|^wall/.test(m))return wall
 if(/plaster|base|cap|trim|path/.test(m))return stone
 if(/grass|leaf|grain/.test(m))return leaf
 if(/roof|ridge|blue/.test(m))return tile
 if(/sand|^mud|dirt|earth|ground/.test(m))return soil
 if(/ivory|painted/.test(m))return paint
 return -1
}
// Use the immutable dye keys before applying user swatches. Keep the original
// masked timber PBR on HEX-049 and the existing detail on painted atlases.
function fighter(name,c,num){
 if(name==='Mantle'||/Crimson|Team_Cloth/.test(name))return cloth
 if(/Steel/.test(name)){
  if([0xefbc56,0xe9b35c,0xffdc8b,0xba7446].includes(c))return gold
  return steel
 }
 if(num===47&&c===0xb87a47||num===48&&c===0x63372c||num===37&&c===0x653b2e)return coat
 if([0x211921,0x282127,0x120e14,0x141522].includes(c))return hair
 if(c===0xce8859||c===0x914a37)return cloth
 if([0xd89362,0xe5a46d].includes(c))return skin
 if([0x142c66,0xba061d,0xeb2639].includes(c))return cloth
 if(c===0x6f757f||c===0xb8cbe4)return steel
 if(c===0xbe8650)return num===49?cloth:wood
 return leather
}
function classify(id,name,index,c,namedType,isMetal){
 const num=Number(id.split('-')[1])
 if(id.startsWith('HEX')&&num>=37&&num!==42){
  return fighter(name,c,num)
 }
 if(namedType>=0)return namedType
 const r=c>>16,g=c>>8&255,b=c&255
 if(id.startsWith('HERO')){
  if(isMetal)return c===0xf6e2b7?gold:steel
  if(index<14){
   if(index===1||index===2)return b>r?steel:g>185?gold:cloth
   if(index===13||c===0x686065)return hair
   if(c===0xf6e2b7)return gold
   if(b>r)return steel
   return c===0x8d6d6a?leather:coat
  }
  if(c===0xeecdad)return skin
  if(c===0x686065||c===0x8d6d6a)return hair
  if(c===0xf6e2b7)return gold
  return b>r&&b>=g?steel:cloth
 }
 if(id.startsWith('ENV')){
  if(num>=43)return [0xf4ddab,0xb45432,0x99351c].includes(c)?cloth:c===0xffd589?gold:b>r?steel:wood
  if([7,20,22,23,24,25,28,31].includes(num))return stone
  if(num<=10||num>=14&&num<=30||num>=40)return r>g+22&&g<135?wood:leaf
  if([32,33].includes(num)&&Math.abs(b-r)>55)return cloth
  if([38,39].includes(num))return [0x786965,0x9b7a70,0x916858].includes(c)?wood:coat
 }
 if(id.startsWith('HEX')){
  if(num<=10)return num%5===0?stone:leaf
  if(num===14||num===22||num===23)return Math.abs(b-r)<25?steel:wood
  if(num>=15&&num<=20){
   if(index===4&&num>=19&&r>g+22&&g<170)return coat
   if([0xf0cba8,0xecc7a6,0xdcb494].includes(c))return skin
   if(b>r+58)return cloth
   if(b>r||r>234&&b>210)return steel
   if(c===0xf2dca8)return gold
   return index===1?wood:leather
  }
 }
 if([0x9da1a6,0x999ea3,0xc7c0b2,0x9c9d9f,0x9e9d9b,0xaba39b,0xb4ac9d,0xd8d0c3].includes(c))return wall
 if(g>r+4&&g>b||g>b+31&&r<g+12)return leaf
 if(b>r+5||r>g+60&&r>160||c===0xd5b388||c===0xc9a582)return tile
 if(r>g+18&&g<158&&r>b+29)return wood
 if(Math.max(r,g,b)-Math.min(r,g,b)<48&&r>120)return wall
 return stone
}
let atlas
function texture(){
 if(!atlas){
  atlas=new DataTexture(grain(),256,256,RGBAFormat,UnsignedByteType)
  atlas.wrapS=atlas.wrapT=RepeatWrapping
  atlas.magFilter=LinearFilter;atlas.minFilter=LinearMipMapLinearFilter
  atlas.generateMipmaps=true;atlas.needsUpdate=true
 }
 return atlas
}
// Project from the undeformed mesh. Camera motion, skinning and dyes do not
// move the pattern. Sample before the branches so mip derivatives stay valid.
const vary='varying vec3 finishPos; varying vec3 finishAxis; varying float finishID;\n'
const detail=`
vec3 fp=finishPos, fw=abs(finishAxis);
fw=fw*fw;fw*=fw;fw/=max(.0001,dot(fw,vec3(1.)));
float kind=floor(finishID+.5);
vec4 grainSample=texture2D(surfaceAtlas,fp.zy)*fw.x+texture2D(surfaceAtlas,fp.xz)*fw.y+texture2D(surfaceAtlas,fp.xy)*fw.z-.5;
vec2 plane=vec2(fp.x+fp.z,fp.y);
float lens=length(fwidth(fp));
vec2 nap=vec2(fp.x+fp.z+fp.y*.24,fp.y-.35*fp.z+.23*fp.x);
float tufts=texture2D(surfaceAtlas,nap*vec2(3.1,1.6)).g-.5;
float nearFade=1.-smoothstep(.018,.085,lens);
float weave=grainSample.b, fibre=grainSample.g, grit=grainSample.r, pores=grainSample.a;
float shine=0.,rough=.85,tone=1.,relief=0.;
float rim=pow(clamp(1.-abs(dot(normal,normalize(vViewPosition))),0.,1.),3.);
vec2 unit=plane*vec2(2.15,4.85);
float row=floor(unit.y);
unit.x+=.5*mod(row,2.);
vec2 edge=.5-abs(fract(unit)-.5);
float joint=min(edge.x*2.,edge.y)+grit*.035;
float shadow=1.-smoothstep(.008,.052,joint);
float lip=smoothstep(.022,.058,joint)*(1.-smoothstep(.048,.102,joint));
float split=(fract(sin(dot(floor(unit),vec2(53.7,17.9)))*312.7)-.5);
float seam=(.14*split-.34*shadow+.125*lip)*nearFade*(1.-smoothstep(.52,.83,abs(finishAxis.y)));
if(kind==1.){
 tone=.96+.68*weave+.27*grit+.13*rim;rough=.91-.12*weave;relief=.77*weave;
}else if(kind==2.){
 tone=.93+.47*pores+.23*grit;rough=.72-.34*pores;relief=.69*pores;
}else if(kind==3.||kind==11.){
 tone=.97+.36*tufts+.24*grit+.11*rim;rough=kind==3.?.72:.81;relief=.39*tufts;
}else if(kind==4.||kind==5.){
 float gilt=step(4.5,kind);
 tone=1.04+.24*fibre+.19*grit+.08*rim;
 shine=.47+.11*gilt;rough=.47-.085*gilt-.24*fibre+.15*pores;relief=.31*fibre+.18*pores;
}else if(kind==6.){
 tone=.90+.63*fibre+.21*grit;rough=.89-.18*fibre;relief=.61*fibre;
}else if(kind==7.||kind==14.){
 float blocks=kind==14.?seam:0.;
 tone=.965+.54*grit+.29*pores+blocks;rough=.94-.13*grit;relief=.64*grit+.25*pores+blocks;
}else if(kind==8.){
 tone=.965+.32*grit+.15*fibre;rough=.62-.22*grit;relief=.32*grit;
}else if(kind==9.||kind==10.){
 tone=.98+grit*.46+pores*.2;rough=.94;relief=.42*grit;
}else if(kind==12.||kind==13.){
 tone=.995+grit*(kind==12.?.08:.19);rough=kind==12.?.74:.8;relief=.14*grit;
}
vec2 slope=vec2(dFdx(relief),dFdy(relief))*.29*nearFade;
if(kind>.5){
 diffuseColor.rgb*=max(.48,tone);
 roughnessFactor=clamp(rough,.29,.99);
 metalnessFactor=shine;
 normal=normalize(normal-vec3(slope,0.));
}
`
// These seven source meshes rely on scenery shaders in the game. Keep the
// existing dye keys even where the original RGB stores height, not pigment.
let foliage
export async function scenery(model,id,bounds){
 if(/^ENV-02[67]$/.test(id)){
  if(!foliage){
   const img=new Image()
   img.src=typeof __BOUGHS__==='undefined'?'../gal/art/hero_boughs.webp':__BOUGHS__
   foliage=img.decode().then(()=>img)
  }
  const map=new Texture(await foliage)
  map.flipY=false;map.colorSpace=SRGBColorSpace;map.needsUpdate=true
  model.traverse(o=>{if(o.isMesh){
   const m=o.material
   m.map=map;m.userData.vertexDyeDetail=true;m.alphaTest=.39;m.needsUpdate=true
  }})
 }
 if(id==='HEX-010'||/^ENV-02[2-5]$/.test(id)){
  const height=Math.max(bounds.max.y-bounds.min.y,.01)
  model.traverse(o=>{
   if(!o.isMesh)return
   const g=o.geometry,a=g.attributes.color,pos=g.attributes.position
   const colors=new Float32Array(pos.count*3),p=new Vector3(),color=new Color()
   const foot=new Color(0xb89b69),jade=new Color(0x458879),peak=new Color(0x2a5572)
   if(a)g.setAttribute('_dye',a.clone())
   for(let i=0;i<pos.count;i++){
    p.fromBufferAttribute(pos,i).applyMatrix4(o.matrixWorld)
    const h=a?a.getX(i):(p.y-bounds.min.y)/height
    const k=h+(a?.getY(i)||0)*.08
    color.copy(foot).lerp(jade,Math.min(1,k*2)).lerp(peak,Math.max(0,Math.min(1,2*k-1)))
    color.multiplyScalar(.92+.085*Math.cos((p.x+.61*p.z)*32/height+k*5))
    color.toArray(colors,3*i)
   }
   if(a)g.setAttribute('color',new Float32BufferAttribute(colors,3))
   else {
    // Keep the original single white material channel on the four peaks.
    g.setAttribute('mineral',new Float32BufferAttribute(colors,3))
    o.material.onBeforeCompile=shader=>{
     shader.vertexShader='attribute vec3 mineral; varying vec3 tintRock;\n'+shader.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\ntintRock=mineral;')
     shader.fragmentShader='varying vec3 tintRock;\n'+shader.fragmentShader.replace('#include <color_fragment>','#include <color_fragment>\ndiffuseColor.rgb*=tintRock;')
    }
    o.material.customProgramCacheKey=()=>'mineral'
   }
  })
 }
}
export function finish(model,id,bounds){
 const stats=new Map(),seen=new Set(),seenMaterials=new Set()
 const size=bounds.getSize(new Vector3()),extent=Math.max(size.x,size.y,size.z,.01)
 const unit=/^HEX-0(1[5-9]|20|3[7-9]|4[0-9])$|^HERO/.test(id)
 const scale=(unit?3.9:9.6)/extent
 let index=-1
 model.traverse(o=>{
  if(!o.isMesh)return
  index++
  const geo=o.geometry,m=o.material
  // These karst meshes use neutral albedo detail with four vertex-dye channels.
  // Avoid a second material swatch for the shared alpha/limestone atlas.
  if(/^ENV-0(?:49|5[0-4])$/.test(id)&&geo.attributes._dye&&m.map)m.userData.vertexDyeDetail=true
  if(!m.isMeshStandardMaterial)throw Error(id+' incompatible material '+m.type)
  if(!seen.has(geo)){
   const part=/^Part(\d+)$/.exec(o.name)
   const section=part?Number(part[1])-1:index
   const a=geo.attributes._dye||geo.attributes.color,uv=geo.attributes.uv
   const tag=named(m.name),v=new Color(),constant=m.color.getHex()
   const ids=new Float32Array(geo.attributes.position.count)
   const memo=new Map()
   for(let i=0;i<ids.length;i++){
    const c=a?v.fromBufferAttribute(a,i).getHex():constant
    const mask=id==='HEX-049'&&uv&&uv.getY(i)>.05
    if(!memo.has(c))memo.set(c,classify(id,m.name,section,c,tag,m.metalness>.35))
    let k=mask?original:memo.get(c)
    if(c===0xce8859&&(id==='HEX-043'||id==='HEX-049')&&geo.attributes.position.getY(i)<1.29)k=skin
    if(c===0x88412b&&id==='HEX-048'&&geo.attributes.position.getX(i)<-.34)k=wood
    ids[i]=k
    stats.set(types[k],(stats.get(types[k])||0)+1)
   }
   geo.setAttribute('surfaceKind',new Float32BufferAttribute(ids,1))
   seen.add(geo)
  }
  if(seenMaterials.has(m))return
  seenMaterials.add(m)
  const before=m.onBeforeCompile
  const key=m.customProgramCacheKey()
  m.onBeforeCompile=function(shader,renderer){
   before.call(this,shader,renderer)
   shader.uniforms.surfaceAtlas={value:texture()}
   shader.uniforms.surfaceScale={value:scale}
   shader.vertexShader=vary+'attribute float surfaceKind; uniform float surfaceScale;\n'+shader.vertexShader.replace('#include <begin_vertex>',`
    #include <begin_vertex>
    finishPos=position*surfaceScale;
    finishAxis=normal;
    finishID=surfaceKind;
   `)
   shader.fragmentShader=vary+'uniform sampler2D surfaceAtlas;\n'+shader.fragmentShader.replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\n'+detail)
  }
  m.customProgramCacheKey=()=>key+'|gallery-materials-2'
  m.needsUpdate=true
 })
 return Object.fromEntries(stats)
}
