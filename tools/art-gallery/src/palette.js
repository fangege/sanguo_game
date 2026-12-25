import {Color,Float32BufferAttribute} from 'three'
const valid=v=>typeof v==='string'&&/^#[0-9a-f]{6}$/i.test(v)
const hex=c=>'#'+c.getHexString()
const lum=c=>.2126*c.r+.7152*c.g+.0722*c.b
const rgb=(r,g,b)=>new Color().setRGB(r,g,b)
const baseGroups=[
 [/^blue(?:\d|_|$)|^roof/i,'roof','屋顶 / 瓦面'],[/^flag/i,'flag','旗帜'],
 [/^stone|^mortar|^trim|^base$/i,'stone','石材 / 城墙'],
 [/^wood/i,'wood','木材'],[/^iron|^metal/i,'metal','金属'],[/^gold|^bronze/i,'ornament','金属装饰'],
 [/^grass|^leaf/i,'plants','植被']
]
const names={beam:'梁柱',window:'窗灯',black:'窗洞',plaster:'粉墙',ground:'夯土',earth:'地基',dirt:'道路',rope:'绳索',ivory:'角饰',ivory2:'角饰根部',water:'河水',foam:'水纹',silk:'棚布',cloth:'船帆',lantern:'灯笼',grain:'货物',path:'道路'}
const materialKey=(m,i)=>baseGroups.find(([r])=>r.test(m.name||''))?.slice(1)||['mat-'+i,names[m.name]||m.name||'材质 '+(i+1)]
function textureColor(m){
 const image=m.map?.image
 if(!image)return m.color.clone()
 try{
  const c=document.createElement('canvas');c.width=c.height=16;const ctx=c.getContext('2d',{willReadFrequently:true});ctx.drawImage(image,0,0,16,16)
  const data=ctx.getImageData(0,0,16,16).data;let r=0,g=0,b=0,w=0
  for(let i=0;i<data.length;i+=4){const a=data[i+3]/255;r+=data[i]*a;g+=data[i+1]*a;b+=data[i+2]*a;w+=a}
  if(w)return new Color().setRGB(r/w/255,g/w/255,b/w/255,'srgb').multiply(m.color)
 }catch{}
 return m.color.clone()
}
// Each viewer owns a separately parsed scene. No shared mutable model, material or color attributes.
export function makePalette(model,redraw,labels){
 const portraits=[]
 let skinKey
 const groups=new Map(),vertices=[],materials=[],seenGeometry=new Set(),seenMaterial=new Set(),vertexKeys=new Set()
 model.traverse(o=>{if(!o.isMesh)return;const a=o.geometry.getAttribute('_dye')||o.geometry.getAttribute('color');if(!a||seenGeometry.has(o.geometry))return;seenGeometry.add(o.geometry)
  for(let i=0;i<a.count;i++){vertexKeys.add([a.getX(i),a.getY(i),a.getZ(i)].map(x=>Math.round(x*255)).join(','));if(vertexKeys.size>128)break}
 })
 const step=vertexKeys.size>128?64:1
 const group=(id,label,c)=>{if(!groups.has(id))groups.set(id,{id,label,original:hex(c),base:c.clone(),count:0});return groups.get(id)}
 seenGeometry.clear()
 function key(r,g,b){return [r,g,b].map(x=>Math.round(x*255/step)*step).join(',')}
 model.traverse(o=>{
  if(!o.isMesh)return
  const a=o.geometry.getAttribute('color')
  if(a&&!seenGeometry.has(o.geometry)){
   seenGeometry.add(o.geometry)
   // _DYE holds the stable legacy channel RGB. COLOR_0 still carries the
   // sculpted lighting. Negative keys keep the whites and glints neutral.
   const channel=o.geometry.getAttribute('_dye')
   const values=new Float32Array(a.count*a.itemSize),keys=new Array(a.count)
   for(let i=0;i<a.count;i++){
    const r=a.getX(i),g=a.getY(i),b=a.getZ(i)
    values.set([r,g,b],i*a.itemSize);if(a.itemSize===4)values[i*a.itemSize+3]=a.getW(i)
    const v=channel||a
    if(channel && v.getX(i)<0)continue
    const cr=v.getX(i),cg=v.getY(i),cb=v.getZ(i),k='v:'+key(cr,cg,cb)
    keys[i]=k
    const gr=group(k,'原色块',rgb(cr,cg,cb));gr.count++
   }
   const next=new Float32BufferAttribute(values.slice(),a.itemSize);o.geometry.setAttribute('color',next)
   vertices.push({original:values,attribute:next,keys,shaded:!!channel})
  }
  for(const m of [].concat(o.material||[])){
   if(!m?.color||seenMaterial.has(m))continue;seenMaterial.add(m)
   // Original vertex colors already supply per-color editing. Textured and plain slots get explicit material controls.
   if(a&&(!m.map||m.userData?.vertexDyeDetail)&&m.color.getHex()===0xffffff)continue
   // V3 bakes brows, eyes and lip colour into one UV atlas. Retain the V2
   // skin and lip slots so an existing lipstick preset never dyes the face.
   if(m.name==='肤色')skinKey=materialKey(m,seenMaterial.size-1)[0]
   if(m.map&&m.name.startsWith('面部 · ')){
    const zone={'面部 · 霜锋':'.506,.726','面部 · 张飞':'.500,.691','面部 · 诸葛亮':'.500,.711'}[m.name]||'.500,.721'
    const [id]=materialKey(m,seenMaterial.size-1)
    group(id,'唇色',new Color('#925647')).count++
    const tint={value:new Color(1,1,1)},lips={value:new Color(1,1,1)}
    const before=m.onBeforeCompile,key=m.customProgramCacheKey()
    m.onBeforeCompile=function(shader,renderer){
     before.call(this,shader,renderer)
     shader.uniforms.portraitTint=tint
     shader.uniforms.lipTint=lips
     shader.fragmentShader='uniform vec3 portraitTint; uniform vec3 lipTint;\n'+shader.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
      vec2 lipCoord=(vMapUv-vec2(${zone}))/vec2(.117,.047);
      float lipZone=1.-smoothstep(.50,1.02,length(lipCoord));
      float eyeZone=(1.-smoothstep(.029,.064,abs(vMapUv.y-.382)))*smoothstep(.064,.098,abs(vMapUv.x-.5));
      diffuseColor.rgb*=mix(mix(portraitTint,vec3(1.),eyeZone),lipTint,lipZone);`)
    }
    m.customProgramCacheKey=()=>key+'|portrait|'+zone
    portraits.push({id,tint,lips});m.needsUpdate=true
    continue
   }
   const [id,label]=materialKey(m,seenMaterial.size-1),original=m.color.clone(),sample=textureColor(m),gr=group(id,label,sample);gr.count++
   const entry={m,original,sample,id,uniform:null}
   if(m.map){
    const uniforms={paletteEnabled:{value:0},paletteColor:{value:new Color()},paletteBase:{value:1}}
    const before=m.onBeforeCompile,cache=m.customProgramCacheKey.bind(m)
    m.onBeforeCompile=function(shader,renderer){before.call(this,shader,renderer);Object.assign(shader.uniforms,uniforms);shader.fragmentShader='uniform float paletteEnabled; uniform vec3 paletteColor; uniform float paletteBase;\n'+shader.fragmentShader;shader.fragmentShader=shader.fragmentShader.replace('#include <color_fragment>','#include <color_fragment>\nif(paletteEnabled > 0.5){float detail=dot(diffuseColor.rgb,vec3(0.2126,0.7152,0.0722))/max(paletteBase,0.005); diffuseColor.rgb=clamp(paletteColor*clamp(detail,0.05,4.0),0.0,1.0); }')}
    m.customProgramCacheKey=()=>cache()+'|gallery-palette-v1';m.needsUpdate=true;entry.uniform=uniforms
   }
   materials.push(entry)
  }
 })
 // Fallback for unusual mesh materials: GLTFLoader normally creates a color-bearing material.
 let choices={}
 const rows=[...groups.values()].sort((a,b)=>{const av=a.id.startsWith('v:'),bv=b.id.startsWith('v:');return av!==bv?Number(av)-Number(bv):av?b.count-a.count||a.id.localeCompare(b.id):a.id.localeCompare(b.id)})
 let n=0;rows.forEach(x=>{if(x.id.startsWith('v:'))x.label='原色块 '+String(++n).padStart(2,'0')})
 if(labels){
  const rank=new Map(Object.keys(labels).map((hex,i)=>[hex,i]))
  for(const row of rows)row.label=labels[row.original]||row.label
  rows.sort((a,b)=>(rank.get(a.original)??Infinity)-(rank.get(b.original)??Infinity))
 }
 function apply(next={}){
  choices=Object.fromEntries(Object.entries(next||{}).filter(([k,v])=>groups.has(k)&&valid(v)).map(([k,v])=>[k,v.toLowerCase()]))
  const targets=new Map(Object.entries(choices).map(([k,v])=>[k,new Color(v)]))
  for(const {original,attribute,keys,shaded} of vertices){
   const dst=attribute.array,size=attribute.itemSize;dst.set(original)
   for(let i=0;i<keys.length;i++){const k=keys[i],target=targets.get(k);if(!target)continue
    const a=i*size,source=groups.get(k).base,ratio=step===1&&!shaded?1:Math.max(.05,Math.min(4,(.2126*original[a]+.7152*original[a+1]+.0722*original[a+2])/Math.max(.005,lum(source))))
    dst[a]=Math.min(1,target.r*ratio);dst[a+1]=Math.min(1,target.g*ratio);dst[a+2]=Math.min(1,target.b*ratio)
   }
   attribute.needsUpdate=true
  }
  for(const {id,tint,lips} of portraits){
   const update=(u,key)=>{
    const target=targets.get(key)
    if(target)u.value.setRGB(...target.toArray().map((v,i)=>v/Math.max(groups.get(key).base.toArray()[i],.005)))
    else u.value.setRGB(1,1,1)
   }
   if(skinKey)update(tint,skinKey);update(lips,id)
  }
  for(const {m,original,sample,id,uniform} of materials){const target=targets.get(id),base=groups.get(id).base
   if(uniform){uniform.paletteEnabled.value=target?1:0;if(target){uniform.paletteColor.value.copy(target);uniform.paletteBase.value=Math.max(.005,lum(base))}}
   else if(target)m.color.copy(target).multiplyScalar(Math.max(.05,Math.min(4,lum(sample)/Math.max(.005,lum(base)))));else m.color.copy(original)
  }
  redraw();return {...choices}
 }
 return {rows:rows.map(({id,label,original})=>({id,label,original})),apply,get:()=>({...choices})}
}
