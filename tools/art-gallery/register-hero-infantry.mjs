import fs from 'node:fs'
const catalog=JSON.parse(fs.readFileSync('catalog.json','utf8'))
const base={
 '#efbc56':'金边与铆钉','#a3b6cf':'钢甲','#4b5871':'深色钢铁','#d8e6f4':'钢刃与亮边',
 '#653b2e':'皮革','#532e22':'皮革暗部','#c4894f':'铜饰','#2e2222':'须发',
 '#161622':'眼睛与暗部','#d18d5f':'肤色','#8d4f38':'肤色暗部','#dcd2b9':'象牙白'
}
const wood={'#edb278':'指节亮色','#bb7740':'木料','#ecc886':'木纹亮色'}
const hide={'#945635':'棕色皮甲','#774f35':'深棕皮甲'}
const troops=[
 ['HEX-039','长矛兵 · 长枪兵','长枪兵','Spearman.glb','金边宽檐盔、银肩甲与缠臂布。双手斜持长矛，近战时压低矛尖。',[.19,.30,1],
 {'#225acd':'阵营色 · 战袍与矛缨',...base,...wood,'#777d89':'锁甲护颈','#b19b76':'缠臂布'}],
 ['HEX-040','射手 · 弩手','弓兵','Crossbowman.glb','短袖战衣外穿皮甲，背负箭筒，双手托弩。沿用弓兵的射程和远程攻击。',[.76,.44,1],
 {'#225acd':'阵营色 · 袖口与战裙','#163880':'头巾与衣褶',...base,...wood,...hide}],
 ['HEX-041','民兵 · 钉锤手','民兵','Militia.glb','铜盔下留短须，身穿分片铆钉皮甲，单手挥动短柄钉锤。',[.38,.34,1],
 {'#225acd':'阵营色 · 短衣与战裤','#163880':'战衣暗纹',...base,...hide}]
]
for(const [id,name,role,source,desc,previewDirection,paletteLabels] of troops){
 const model={id,name,folder:'兵种',version:1,desc:desc+' 英雄纪元六角战场，馆内为静态展示姿势。',check:'检查武器握姿、护甲层次和阵营配色。',references:[],themes:['hero'],usage:[{theme:'hero',context:'六角战场 · '+role,source}],paletteLabels,previewDirection}
 const found=catalog.find(m=>m.id===id)
 if(found&&JSON.stringify(found)!==JSON.stringify(model))throw Error('Conflicting ID '+id)
 if(!found)catalog.push(model)
}
fs.writeFileSync('catalog.json',JSON.stringify(catalog,null,2)+'\n')
