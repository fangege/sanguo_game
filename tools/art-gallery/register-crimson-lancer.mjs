import fs from 'node:fs'
const path='catalog.json'
const catalog=JSON.parse(fs.readFileSync(path,'utf8'))
const model={
 id:'HEX-042',name:'赤翎重骑 · 造型试作',folder:'兵种',version:1,
 desc:'闭面盔、锻钢胸甲与分片腿甲，配枣骝马和长枪。马匹抬起左前蹄，骑手左手控缰，右手持枪。馆内静态试作，游戏重骑兵仍使用 HEX-037。',
 check:'与 HEX-037 并排，从侧面看马颈、肩胛与腿部线条，从斜前方看骑手坐姿和胸甲弧度。',
 references:[],themes:['hero'],usage:[{theme:'hero',context:'美术馆造型试作 · 尚未用于战场',source:'CrimsonLancer.glb'}],
 paletteLabels:{'#bd1232':'阵营色 · 披风、马衣与枪旗','#eb2639':'盔缨亮色','#485d79':'深蓝钢甲','#b8cbe4':'银钢与枪刃','#e9b35c':'錾金包边','#63372c':'战马毛色'},
 previewDirection:[1.68,.51,1]
}
const found=catalog.find(m=>m.id===model.id)
if(found&&JSON.stringify(found)!==JSON.stringify(model))throw Error('Conflicting ID '+model.id)
if(!found)catalog.push(model)
fs.writeFileSync(path,JSON.stringify(catalog,null,2)+'\n')
