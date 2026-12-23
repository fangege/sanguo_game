import {readFileSync as read, writeFileSync as write} from 'node:fs'
import {gzipSync} from 'node:zlib'
const families=[
 ['赤阙城','中原','朱瓦重檐、金脊灰砖，城门内沿中轴逐级升高。',['双墩门楼','双塔与二层正殿','四角箭塔与侧楼','重檐高殿与垂旗','六塔拱卫，军旗居中']],
 ['苍牙寨','边塞','蓝色辐条毡顶、木栅和弯角，门前战鼓标出主入口。',['鼓门与环形木栅','石台托起主帐','两翼瞭望台','侧帐、角柱与战幡','双鼓台与大纛']],
 ['碧津埠','江东','青瓦、米色粉墙和橘色遮棚沿码头展开，水轮面向外河。',['渡口水轮与单层市楼','摊铺、帆船与二层市楼','两翼望楼和大水轮','临水商街与三层市楼','双帆商港与四层望江楼']]
]
let cat=JSON.parse(read('catalog.json','utf8')),newRows=[]
for(let k=0;k<3;k++){
 const [family,region,desc,levels]=families[k]
 for(let l=1;l<=5;l++){
  const id='MAP-'+(130+k*5+l),model=read('assets/'+id+'.glb')
  const item={id,name:family+' · '+l+'级 · '+levels[l-1],folder:'地图城市/英雄纪元/'+family,version:1,desc:'英雄纪元 · '+region+'城池设计。'+desc+' 本级特色为'+levels[l-1]+'。待审核，未接入游戏。',check:'请检查远景可读性、升级轮廓和配色。',references:[],themes:['hero'],usage:[{theme:'hero',context:'英雄纪元 · 城池设计样板',source:family+' / '+l+'级',entities:[],level:l}]}
  const old=cat.find(m=>m.id===id);if(old&&old.name!==item.name)throw Error('ID conflict '+id)
  if(!old)cat.push(item);newRows.push(item)
  write('out/'+id+'.glb.gz',gzipSync(model,{level:9}))
 }
}
write('catalog.json',JSON.stringify(cat,null,2))
write('hero-cities.json',JSON.stringify(newRows,null,2))
