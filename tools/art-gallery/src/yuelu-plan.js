import {navigation} from './kaifu-plan.js'

// Both ensembles face east. Local +Z points downhill (east), +X north.
// Dimensions are walkable approximations, not surveyed coordinates.
const academy=[
 ['头门',0,78,'从东侧入院。循中轴向西，依次经过赫曦台、大门、二门和讲堂。'],
 ['赫曦台',0,57,'循台侧石阶登台。穿过台下庭院，可见悬有宋真宗题额的大门。'],
 ['大门',0,40,'门联「惟楚有材，于斯为盛」。穿过门洞，沿庭院中间的石道到二门。'],
 ['二门',0,23,'东西两道门框出讲堂，两侧回廊通往斋舍。'],
 ['讲堂',0,5,'堂中设两席讲坛，匾额「学达性天」「道南正脉」。从两旁绕过讲坛可至后院。'],
 ['教学斋',-22,18,'南侧斋舍，陈设书案、坐凳和线装书。'],
 ['半学斋',22,18,'北侧斋舍，与教学斋隔庭相望。'],
 ['湘水校经堂',22,-1,'从讲堂北侧经石径入内。'],
 ['御书楼',0,-34,'过石桥登阶。藏书楼自成院落，二层为外观展示。'],
 ['百泉轩',-24,-6,'沿南侧小径转向池畔，可见园林与山石。'],
 ['园林',-36,-26,'池中置石，水边植竹。沿石桥前往池心小亭。',.31,.12],
 ['吹香亭',-41,-38,'沿桥回到东岸，可循南径返回讲堂。',Math.PI],
 ['文庙棂星门',45,32,'文庙另设一轴，自棂星门向西到大成门、大成殿。'],
 ['大成门',45,14,'由此入祭孔庭院。'],
 ['大成殿',45,-6,'正中设先师神位，左右列祭器。'],
 ['濂溪祠',23,-25,'纪念周敦颐的专祠，此处位置为示意。'],
 ['六君子堂',23,-43,'纪念历代有功于书院的六位先贤。'],
 ['船山祠',23,-57,'纪念王夫之。循西侧小径可回到御书楼。'],
 ['西门',-23,-65,'后山方向通往清风峡。返回长沙府后可继续走山路。',Math.PI]
]
const monastery=[
 ['古麓山寺',0,78,'山门两侧为石象。门联「汉魏最初名胜，湖湘第一道场」。'],
 ['放生池',0,56,'过桥登石阶，至弥勒殿。'],
 ['弥勒殿',0,38,'前殿居中，两侧为钟鼓楼。可从像旁绕到后院。'],
 ['钟楼',18,38,'楼内悬钟。由廊下可望山门。'],
 ['鼓楼',-18,38,'与钟楼隔庭相对。'],
 ['大雄宝殿',4,5,'跨过石阶，沿回廊入殿。正殿设三尊金身像，两侧佛龛作简化展示。',.32],
 ['五观堂',-27,3,'寺内斋堂。沿南廊北转可回正殿。'],
 ['客堂',-27,-12,'接待来客之处，窗下设置茶席。'],
 ['讲经堂',27,1,'北侧配院。由正殿前庭往北走可到。'],
 ['六朝松',-2,-35,'观音阁前的罗汉松，苍干斜伸，树下设石坛与支架。',.69,-.16],
 ['观音阁',0,-37,'亦称藏经阁。红墙上有拱门和圆窗，前坪两侧为罗汉松。'],
 ['白鹤泉',15,-66,'寺后山泉。泉池、石壁和亭子按游览尺度布置。'],
 ['寺碑',-18,-41,'以碑亭示意麓山寺碑，铭文未逐字摹刻。']
]
export const guides={8:academy,9:monastery}
// East edge of a flight, run, rise, clear widths (centre, half-width).
export const flights=[[43,4,1.6,[[0,5.4],[-21,3.4],[21,3.4]]],
 [12,6,3,[[0,6.8],[-26,3.1],[26,3.1]]],
 [-31,5,2.4,[[0,4.2],[-21,3.4],[21,3.4]]],
 [-61,4,1.8,[[0,3.5],[-21,3],[21,3]]]]
export function campusPlan(school){
 const blocks=[],decks=[],ponds=[],rooms=[],half=school?58:39
 const box=(x,z,w,d,h,y=0,solid=true)=>blocks.push({x,z,a:w/2,b:d/2,h,y,solid})
 const deck=(x,z,w,d,y)=>decks.push({x,z,a:w/2,b:d/2,y})
 function ground(z){
  let y=0
  if(!school)for(const [edge,run,rise] of flights)y+=rise*Math.max(0,Math.min(1,(edge-z)/run))
  return y
 }
 const hit=(x,z,o,pad=0)=>Math.abs(x-o.x)<o.a+pad&&Math.abs(z-o.z)<o.b+pad
 function floor(x,z){
  for(const o of decks)if(hit(x,z,o))return o.y
  return ground(z)+.046
 }
 function water(x,z){
  return ponds.some(([a,y,b,w,d])=>Math.abs(x-a)<w/2&&Math.abs(z-b)<d/2)&&!decks.some(o=>hit(x,z,o))
 }
 function clear(x,z,r=.32){
  if(Math.abs(x)>half-r-.35||z>82-r||z< -77+r)return false
  for(const dx of [-r,r])for(const dz of [-r,r])if(water(x+dx,z+dz))return false
  for(const o of blocks)if(o.solid&&hit(x,z,o,r))return false
  return true
 }
 return {box,blocks,deck,ponds,rooms,half,ground,floor,water,clear,...navigation(blocks,clear)}
}
