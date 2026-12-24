import fs from 'node:fs'
const catalog=JSON.parse(fs.readFileSync('catalog.json','utf8'))
const armor={
 '#efbc56':'金边与饰件','#ffe594':'浅金装饰','#a3b6cf':'银色板甲','#4b5871':'深色护甲',
 '#d8e6f4':'钢刃与亮边','#222638':'铠甲内衬','#161622':'暗部与缝隙','#653b2e':'棕色皮革'
}
const slots=[
 {id:'HEX-037',name:'骑士 · 重骑兵',source:'Knight.glb',desc:'披甲战马配金边颈甲，骑士手持长枪与枪旗。游戏中每队 6 骑，冲击时压低枪尖。',colors:{
  '#da162a':'阵营色 · 肩甲与战裙','#870d16':'枪旗暗纹',...armor,'#221c2e':'马尾','#2a262e':'发丝','#472a22':'马身','#d89362':'肤色','#e5a46d':'面部亮色','#512e2a':'马鼻','#35262a':'马腿','#553526':'马面','#f1dfbe':'蹄毛'}},
 {id:'HEX-038',name:'盾兵 · 剑盾步兵',source:'Shield.glb',desc:'覆面盔配长缨，左手持弧面大盾，右手持剑。游戏中每队 16 人，盾击时转肩迎敌。',colors:{
  '#da162a':'阵营色 · 盾面与盔缨','#870d16':'盾沿与盔缨暗纹',...armor}}
]
for(const {id,name,source,desc,colors} of slots){
 const model={id,name,folder:'兵种',version:1,desc:desc+' 英雄纪元六角战场，馆内为静态展示姿势。',check:'检查护甲轮廓、阵营配色和武器朝向。',references:[],themes:['hero'],usage:[{theme:'hero',context:'六角战场 · '+(id==='HEX-037'?'重骑兵':'刀盾兵'),source}],paletteLabels:colors,previewDirection:id==='HEX-037'?[2.1,1.08,1]:[.16,.52,1]}
 const found=catalog.find(m=>m.id===id)
 if(found&&JSON.stringify(found)!==JSON.stringify(model))throw Error('Conflicting ID '+id)
 if(!found)catalog.push(model)
}
fs.writeFileSync('catalog.json',JSON.stringify(catalog,null,2)+'\n')
