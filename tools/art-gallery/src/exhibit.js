import {scholar} from './scholar.js'
import {clips as scholarClips,sampleScholar} from './scholar-motion.js'
import * as T from 'three'
import {wardrobe,costume} from './cast.js'
import atlas from '../out/cast.json' with {type:'json'}
import indices from '../out/animal-lods.json' with {type:'json'}
const labels={hair:'头发',beard:'胡须',white:'米白',black:'墨黑',jade:'青玉',red:'朱红',coal:'炭灰',iron:'铁器',brass:'黄铜',cloth:'外衣',edge:'滚边',paper:'纸张',belt:'腰带',boot:'靴面',wood:'木料',leather:'皮革',straw:'草编',tea:'茶青',tomato:'朱果',fur:'皮毛',tan:'浅色毛',cream:'腹毛',nose:'鼻头',buff:'牛皮',slate:'灰皮',horn:'牛角',hoof:'蹄',feather:'羽毛',wing:'翼羽',bill:'喙与足',bronze:'铜褐',chestnut:'栗羽',malachite:'翠羽',plume:'尾羽',carmine:'鸡冠'}
const dyes=Object.keys(atlas.colors)
const clip=(name,duration,walk=false,activity='')=>({name,duration,walk,activity})
function actions(o,species){
 if(species)return [clip(({Buffalo:'吃草',Dog:'摇尾',Rooster:'啄食',Duck:'觅食',Goose:'觅食'})[species],6),clip('行走',4*Math.PI/(species==='Dog'?6.26:species==='Buffalo'?2.45:7.08),true),clip('休息',5)]
 const work=o.job==='渡工'?'撑篙':o.work
 const clips=[clip('待机',5),clip('行走',2*Math.PI/4.2,true)]
 if(work)clips.unshift(clip(work,4*Math.PI/3.1,false,work))
 if(o.freight)clips.unshift(clip('负粮上岸',2*Math.PI/4.2,true,'负粮上岸'))
 return clips
}
export function exhibit(cast,lod,member,redraw,stats){
 const {species}=cast,o=cast.members?.[member]
 if(o?.job==='旅人'){
  const hero=scholar(lod)
  stats(hero.mesh.geometry.index.count/3)
  return {scene:hero.root,portraitBone:hero.bones.Head,actionHeight:2.6,animations:scholarClips,sample:(i,f)=>sampleScholar(hero,i,f),
   palette:{rows:hero.rows,apply(input){const colors=hero.apply(input);redraw();return colors}},dispose:hero.dispose}
 }
 const kit=wardrobe(true)
 const actor=species?kit.beast(species):kit.person(o),clips=actions(o,species)
 const root=new T.Group()
 root.add(actor.root||actor.mesh)
 if(species&&lod)actor.mesh.geometry.setIndex(indices[species][lod-1])
 const look=species?null:costume(o,lod)
 const base={...atlas.colors,...look?.colors}
 const available=new Set()
 for(const piece of look?.pieces||[species]){
  const data=atlas.parts[piece][1]
  for(let i=3;i<data.length;i+=7)available.add(data[i])
 }
 const rows=[...available].map(n=>dyes[n]).map(k=>({id:'cast-'+k,label:labels[k]||k,original:'#'+base[k]}))
 let active,colors={}
 function apply(input){
  colors=Object.fromEntries(Object.entries(input).filter(([id,c])=>id.startsWith('cast-')&&Object.hasOwn(base,id.slice(5))&&/^#[a-f0-9]{6}$/i.test(c)))
  const values=dyes.map(k=>new T.Color(colors['cast-'+k]||'#'+base[k]))
  const g=active.geometry,a=g.attributes.color
  g.userData.channels.forEach((v,i)=>values[v].toArray(a.array,i*3))
  a.needsUpdate=true
  redraw()
  return colors
 }
 function sample(i,fraction){
  const c=clips[i],t=c.duration*fraction
  let mesh
  if(species){actor.pose(t,c.walk,i===2);mesh=actor.mesh}
  else mesh=actor.pose(lod,t,fraction*Math.PI*2,c.walk,c.activity).mesh
  if(mesh!==active){
   active=mesh
   active.frustumCulled=false
   apply(colors)
   stats(active.geometry.index.count/3)
  }
 }
 sample(0,0)
 return {scene:root,animations:clips,sample,palette:{rows,apply},dispose:kit.dispose}
}
