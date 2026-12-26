import {costume} from '../../src/cast.js'
import {readFileSync,writeFileSync} from 'node:fs'
// Permanent IDs by outfit, never by the order residents happen to spawn.
const labels=[
 '旅人 · 书院学子','麓山香客','肉贩','厨子','跑堂','铁匠','药师','茶博士','米商','布商',
 '鱼贩','果商','货郎','粮船船主','粮船水手','脚夫','仓吏','渡工','农夫','插秧妇',
 '牧童','渔夫','汲水人','樵夫','菜农','挑菜商','守兵','茶肆掌柜','酒客','采药人',
 '开福香客','持扇街坊','长衫街坊','街坊长者','挑菜人','水车匠','铺卒','茶摊主','樵户','马夫'
]
const ids=['Square/Books/Skirt','Topknot/-/Skirt','Scarf/Knife/Apron','Scarf/Paddle/Apron','Scarf/Tray/Apron',
 'Scarf/Hammer/Apron','Bonnet/Medic/Skirt','Bonnet/Tray/Skirt','Bonnet/Sack','Pins/Fan/Skirt',
 'Scarf/Bucket/Apron','Pins/Pack','Scarf/Medic','Bonnet/Fan','Scarf','Scarf/Sack','Square/-/Skirt',
 'Straw/Oar','Straw/Hoe','Pins','Topknot/Reed','Straw/Bucket','Pins/Bucket','Scarf/Firewood','Straw/Pack',
 'Bonnet/Pack','Plumed/Pike/Cuirass','Bonnet/Fan/Skirt','Topknot/Fan/Skirt','Straw/Medic',
 'Pins/-/Skirt','Topknot/Fan','Bonnet/-/Skirt','Bonnet/Fan/Skirt/Elder','Scarf/Pack','Scarf/Hammer',
 'Plumed/Sack/Cuirass','Pins/Tray/Apron','Straw/Firewood','Scarf/Bucket']
const animals=[['Buffalo','水牛','牛角、肩峰和蹄足'],['Dog','黄犬','口鼻、立耳和摆尾'],['Rooster','公鸡','鸡冠、尾羽和步态'],['Duck','鸭','扁喙和蹼足'],['Goose','鹅','长颈和翼羽']]
const hats={Square:'方巾',Straw:'斗笠',Topknot:'束发',Pins:'挽髻',Bonnet:'布帽',Scarf:'包巾',Plumed:'红缨盔'}
const props={Books:'书箱',Pike:'长枪',Sack:'粮袋',Fan:'折扇',Reed:'芦苇',Bucket:'木桶',Pack:'菜篓',Medic:'药篓',Firewood:'柴捆',Oar:'长篙',Hammer:'铁锤',Paddle:'木铲',Knife:'切刀',Tray:'托盘',Hoe:'锄头'}
export function exhibits(people){
 const members=ids.map(()=>[])
 for(const o of [{job:'旅人',i:0,id:'PLAYER',kind:'玩家',name:'玩家',events:[]},...people]){
  const {hat,prop,dress,elder}=costume(o,0)
  const key=[hat,prop||(dress?'-':''),dress,elder?'Elder':''].filter(Boolean).join('/')
  if(!ids.includes(key))throw Error('Unregistered outfit '+key)
  const {i,job,kind,name,id}=o
  const work=o.events.map(e=>e.activity).find(s=>/锄草|清点|配药|除草|翻晒|筛茶|插秧|采摘|采菜|整理|收拢|锻铁|烹饪|理网|下网|系缆|汲水|拾柴|撑篙|拴马|打包/.test(s))
  members[ids.indexOf(key)].push({i,job,kind,name,id,...(o.freight!=null?{freight:true}:{}),...(work?{work}:{})})
 }
 function entry(i,name,cast,desc,entities){
  const type=cast.species?'动物':'人物'
  return {id:'CS-'+(124+i),name,folder:'长沙府/'+type,version:1,desc,
   check:'切换动作和模型精度。展开模型配色可并列比较，修改只在本机生效。',
   themes:['changsha'],usage:[{theme:'changsha',context:'长沙府漫游 · '+type,source:'SCENE-002',entities}],
   references:[],previewDirection:cast.species?[.93,.27,.68]:[.46,.16,1],cast}
 }
 const human=members.map((list,i)=>{
  if(!list.length)throw Error('Empty outfit '+ids[i])
  list.sort((a,b)=>Number(b.job===labels[i])-Number(a.job===labels[i]))
  const {hat,prop,dress}=costume(list[0],0)
  const detail=[hats[hat],({Apron:'围裙',Skirt:'长衫',Cuirass:'护甲'})[dress]||'短褂',props[prop]].filter(Boolean).join('、')
  const jobs=[...new Set(list.map(o=>o.job))]
  return entry(i,labels[i],{members:list},detail+'。'+(jobs.length>1?'共用造型的身份有'+jobs.join('、')+'。':''),
   list.map(o=>({name:o.job+' · '+o.name,source:o.id})))
 })
 return [...human,...animals.map(([species,name,detail],i)=>entry(ids.length+i,name,{species},'长沙乡野 · '+detail+'。',[]))]
}
export function checkExhibits(people){
 const file='catalog.json',catalog=JSON.parse(readFileSync(file))
 const rows=exhibits(people)
 if(process.argv.includes('--register-cast')){
  writeFileSync(file,JSON.stringify([...catalog.filter(m=>!m.cast),...rows],null,2)+'\n')
 }else if(JSON.stringify(rows)!==JSON.stringify(catalog.filter(m=>m.cast)))throw Error('Run day-test.mjs --register-cast and review cast changes')
}
