import {north,links} from "./links.js"
import {shipments} from './county.js'
import {roads} from './county.js'
// The survey grid is shared with the walk mesh. A locality describes a vicinity,
// never a polygonal claim to historical jurisdiction. Keep the ordering stable.
export const villages=[
 {name:'东屯渡',x:806,z:555,w:9,h:6,county:'长沙县 · 明道都',kind:'浏阳河畔',arrival:[.1,2.4],view:[-.27,.43,.58],sign:[1.28,-.96],
  note:'县志记有明道都一甲屯田。沿田埂向东，到河边看渡埠。',lane:[[-11,.54],[-5,0],[0,0],[6,.32],[10,.14],[14,.12]],
  spur:[[0,-.8],[0,2.7],[-.44,6]],homes:[[-6,-2.36,39,.06],[-2.45,-2.91,38,-.13],[2.5,-2.86,39,-.08],[6,-2.23,38,.22]],
  work:[['稻农','巡看稻穗',-4.77,.91,'稻穗压弯了腰，收割前还得疏一遍沟。'],['晒谷人','翻晒谷粒',-1.6,-1.02,'天晴要多翻两回，谷子晒透才好入仓。'],['水车匠','查看水车',3.24,1.22,'顺水沟往下走，便是浏阳河。'],['理网人','整理渔网',11.07,.15,'沿河埠走到船头，渡船往返两岸。']]},
 {name:'鸭子铺',x:742,z:454,w:9,h:6,county:'长沙县 · 城东北',kind:'驿路菜圃',arrival:[0,2],view:[.46,.36,.53],sign:[-1.74,-.86],
  note:'古驿路上的铺递。歇脚处旁是菜圃，旧时这一带以萝卜闻名。',lane:[[-10,1.4],[-6,.38],[0,0],[4,-.14],[10,-.61]],
  spur:[[0,0],[.37,3.55],[1.68,6.7]],homes:[[-6.3,-1.98,38,.2],[-3.13,-2.66,39,.08],[1.7,-3.04,39,-.04],[5.87,-2.76,38,-.2]],
  work:[['铺卒','照看驿路',-7.5,.87,'沿路到棚下歇一歇，往北还有好长一段路。'],['萝卜农','查看菜畦',-3.29,1.3,'萝卜洗净捆好，酱园的人要来收。'],['茶摊主','温茶候客',2.45,-.75,'赶路人先喝碗热茶。'],['挑菜人','扎捆备菜',5.04,.91,'菜捆松了，一上肩就散，我得重扎一遍。']]},
 {name:'柏树下',x:479,z:604,w:6.4,h:5,county:'善化县 · 七都',kind:'岳麓山脚',arrival:[.2,2.59],view:[-.31,.31,.52],sign:[1.22,-.91],
  note:'县志记有岳麓山柏树下的屯田。往南沿土路走，可到书院古道。',lane:[[-7,-.26],[-3,-.08],[.1,0],[5.9,.8]],
  spur:[[0,0],[.25,4.2],[1.81,9.5],[.4,15.2],[-1.42,19.5],[0,23.05]],homes:[[-4.32,-2.59,38,.07],[-1.08,-2.35,39,-.01],[2.78,-2.69,38,-.26],[5.27,-1.72,38,-.25]],
  work:[['采药人','拣选药草',-5.62,-.06,'山脚雾重，等露水散了再收药草。'],['瓜农','照料瓜藤',-2.85,1.1,'顺着土路往南，到了岔口向西走便是书院。'],['樵户','捆扎柴薪',2.55,1.12,'枯枝先晾一晾，回家做饭才好生火。'],['山居农人','整理篱笆',4.68,.64,'柏树荫里凉快，坐一会儿再赶路。']]}
]
// Approximate localities in the compressed game world. No county boundary
// is inferred from coordinates. Each row has an occupation and a local product.
const additions=[
 ['陈家渡',843,538,'浏阳河东岸','酱园','酱工','翻晒酱缸','晒过的萝卜拌盐入缸，过河就能送到集上。',76,97,30],
 ['高桥',734,624,'东南驿路','换马棚','马夫','拴马添草','驿路向北通往东郊集，带足草料再上路。',74,105,28],
 ['新桥',860,569,'浏阳河东岸','转运棚','脚夫','打包装车','过河的货先收到棚下，逢雨就不怕了。',80,109,30],
 ['广济桥',619,618,'城南近郊','桥头茶亭','茶博士','筛茶候客','来碗粗茶，顺着南路还能到侯家塘。',77,101,30],
 ['侯家塘',608,665,'南郊塘畔','莲蓬与瓜棚','采莲人','分拣莲蓬','莲子留一篮，余下的挑到集上。',79,99,31],
 ['圭塘',775,662,'东南田垄','堆谷场','谷农','收拢谷堆','田里刚收的谷要先晾干。',81,95,28],
 ['咸嘉湖',458,519,'河西湖畔','鱼市','渔户','晾晒鲜鱼','湖里起的鱼，留几尾晒干了带给远客。',78,102,29],
 ['渔湾渡',491,678,'湘江西岸','渔埠','网匠','修补渔网','网眼要细看，小口子也会漏鱼。',82,94,29]
]
for(const [i,[name,x,z,county,kind,job,act,note,shed,produce,plot]] of additions.entries()){
 const flip=i%2?1:-1
 villages.push({name,x,z,w:9,h:6,county,kind,note,shed,produce,plot,flip,arrival:[0,2.4],view:[-.31*flip,.4,.55],sign:[1.18,-.86],
  lane:[[-10,0],[-5,.14*flip],[0,0],[6,-.12*flip],[10,0]],spur:[[0,-.8],[0,2.7],[0,6]],
  homes:[[-6.3,-2.61,i%2?38:39,.09],[-2.35,-3.02,39,-.07],[2.48,-2.66,38,.07],[6.36,-2.42,i%2?39:38,-.16]],
  work:[[job,act,4.7*flip,1.14,note],['菜农','整理菜畦',-4.1*flip,1.19,'在田边帮忙收成，可带到东郊集出售。'],['货郎','清点货担',2.4*flip,.74,'一早出门，趁午饭前把货点清。'],['农户','收拾农具',-1.82*flip,-.82,'日落前收好农具，明日再来。']]})
}
export const goose={name:'黎圫水乡',x:919,z:696,w:13,h:9,county:'善化县 · 一都',kind:'鹅湖',note:'旧时黎氏沿水而居，蓄水灌田、兼养鱼苗。向东南走，水塘边可以看鹅。',sign:[1.83,-3.45]}
export const named=[...villages,goose,...north]
export const absolute=(v,[x,z])=>[v.x+x,v.z+z]
export const hamletSites=villages.map(v=>[v.name,absolute(v,v.arrival)])
export const lanes=villages.flatMap(v=>[v.lane,v.spur].map(ps=>ps.map(p=>absolute(v,p)))).concat(roads,links,[[[675,571.65],[683,572],[691,571.84]],...[677,683,689].map(x=>[[x,570.29],[x,572.11]])])
export function vicinity([x,z]){
 return named.find(v=>Math.abs(x-v.x)<v.w+2&&Math.abs(z-v.z)<v.h+1.5)
}
export function localPeople(geo,add,trip){
 for(const v of villages)for(const [i,[job,activity,x,z,quote]] of v.work.entries()){
  const [u,w]=absolute(v,v.homes[i])
  const home=geo.houses.find(h=>Math.hypot(h.x-u,h.z-w)<.02)
  if(!home)throw Error('找不到住处 '+v.name+i)
  const dest=absolute(v,[x,z]),o=add(job,dest,'乡野',home)
  Object.assign(o,{village:v.name,quote})
  const start=[home.door[0],v.z+.1],turn=[dest[0],v.z+.1]
  const ps=[o.home,start,turn,dest].map(p=>[p[0],p[1],geo.base(...p)+.0023])
  trip(o,354+i*19,680+i*8,ps,activity,12+i*2,'出门','回家用饭')
  const load=i===2&&shipments.find(a=>a.name===v.name)
  if(load){
   o.load=load
   const route=[o.home,start,...load.route].map(p=>[p[0],p[1],geo.base(...p)+.0023])
   trip(o,load.begin,load.end+31,route,'卸货 · '+load.cargo,load.end-load.begin,'送货 · '+load.cargo,'空车返村')
  }else trip(o,769+i*12,1025+i*14,ps,activity,13+i*2,'午后出工','收工回家')
 }
}
