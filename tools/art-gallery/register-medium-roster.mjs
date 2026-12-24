import fs from 'node:fs'
import assert from 'node:assert/strict'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import {Box3} from 'three'
import {makePalette} from './src/palette.js'
const catalog=JSON.parse(fs.readFileSync('catalog.json','utf8'))
const labels={
 '#bd1232':'阵营色 · 朱红织物','#245cc1':'阵营色 · 蓝色织物','#eb2639':'盔缨亮色','#680e23':'绒里','#142c66':'衣摆暗边',
 '#485d79':'蓝钢','#b8cbe4':'银钢','#e9b35c':'錾金包边','#63372c':'枣骝马身','#b87a47':'沙色马身','#49231c':'深色皮革',
 '#88412b':'木柄与皮带','#ba7446':'铜饰','#854228':'熟皮','#ce8859':'肤色','#211921':'须发与鬃毛','#242b3d':'锁甲与铁件',
 '#412a29':'毛发亮束','#141522':'内衬与暗部','#914a37':'唇色','#ffdc8b':'浅金浮雕','#e8f1fa':'武器亮边','#ba061d':'石榴石',
 '#e1d5b9':'象牙白织物','#be8650':'浅色木料','#282127':'蹄角','#120e14':'马眼','#6f757f':'石弹'
}
const rows=[
 ['民兵','铜盔、铆钉皮甲与短柄钉锤，保留蓝色短衫与深色须髯。',.36,12,15,18],
 ['盾兵','闭面盔配红缨，左臂举弧面日轮盾，右手执剑。',.38,16,15,20],
 ['长矛兵','宽檐钢盔、缠臂布和白色罩衣。双手斜持长矛，枪缨跟随主色。',.23,16,15,18],
 ['射手','短衣配皮质护肩，双手托弩，背负箭筒。对应弓兵。',.61,14,15,19],
 ['轻骑兵','沙色战马配轻鞍，骑手持弯刀，肩后系短巾。',1.25,6,18,24],
 ['重骑兵','赤翎重骑的中精度版，保留骑枪、胸甲、红披风和马铠。可与 HEX-042 并排查看。',1.56,6,22,28],
 ['投石兵','一个模型包含一台四轮投石机及两名操作手，分别持石弹和长杆。',.76,1,24,30]
]
for(const [k,[role,text,x,n,low,high]] of rows.entries()){
 const id='HEX-0'+(43+k)
 const bytes=fs.readFileSync('assets/'+id+'.glb')
 assert(bytes.length<=1048576)
 const gltf=await new GLTFLoader().parseAsync(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.byteLength),'')
 const scene=gltf.scene,box=new Box3().setFromObject(scene,true)
 assert(Math.abs(box.min.y)<.01 && box.max.y>1.6)
 let tri=0,calls=0
 scene.traverse(o=>{if(o.isMesh){
   tri+=(o.geometry.index?.count||o.geometry.attributes.position.count)/3
   calls++;assert(o.geometry.attributes.color && o.geometry.attributes.normal)
 }})
 assert(tri>=1000*low && tri<=1000*high && n*tri<=320000 && calls<=3 && calls*n<=48)
 const colors=makePalette(scene,()=>{}).rows.map(r=>r.original)
 const paletteLabels=Object.fromEntries(Object.entries(labels).filter(([c])=>colors.includes(c)))
 assert.equal(Object.keys(paletteLabels).length,colors.length)
 assert.match(Object.values(paletteLabels)[0],/^阵营色/)
 const model={id,name:role+' · 中精度',folder:'兵种',version:1,desc:text+' 英雄纪元中精度静态样品，未替换游戏现用模型。',check:'检查近景轮廓、俯视识别度与并排配色。',references:[],themes:['hero'],usage:[{theme:'hero',context:'六角战场 · '+role+' · 中精度试作',source:id+'.glb'}],paletteLabels,previewDirection:[x,k<4?.31:.55,1]}
 const found=catalog.find(m=>m.id===id)
 if(found)assert.deepEqual(found,model)
 else catalog.push(model)
 console.log(id,role,tri,n*tri,calls,n*calls,bytes.length,colors.length)
}
fs.writeFileSync('catalog.json',JSON.stringify(catalog,null,2)+'\n')
