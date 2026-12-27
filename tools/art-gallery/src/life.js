import {scenic} from './byways.js'
import {outings} from './gorge.js'
import {peaks} from './ridgeways.js'
import {north} from "./links.js"
import {entrances} from './lodgings.js'
import {gateShop} from './fair.js'
import {beds} from './harvest.js'
import {banks,market} from './county.js'
import {hamletSites,localPeople} from './villages.js'
import {dist,blend,limit,line,gates,inDoor} from './walk.js'
import {legs,ferryX,berths} from './ferry.js'
export const bell=t=>[Math.floor(t/60)%24,Math.floor(t%60)].map(n=>String(n).padStart(2,'0')).join(':')
const office=[582,540.5],street=[565.46,580.5],inn=[564.86,586.34],stall=[565.09,583.95],dock=[553.9,570.4]
export const east=legs[1].at(-1),west=legs[2][0],academy=legs[2].at(-1)
const back=a=>a.slice().reverse()
export const sites=[
 ['太平街',street],['临街饭庄',inn],['巡抚署',office],['天心阁',[601,610]],['开福寺',[586,456.6]],['湘江货栈',dock],['文津渡',east],['道岸渡',west],['书院岔口',[461,625.31]],['岳麓书院',academy],['麓山寺',[438.45,623]],['城东菜园',[636,580.6]],['黎圫水乡',[919,694]],['溁湾市',[503.44,537.3]],['马王堆',[752,505.7]],['新河泊湾',[585,416]],
 ...gates.map(g=>[g.name,g.offset(2.1)]),...hamletSites,['东屯渡西埠',banks[0]],['浏阳河东埠',banks[1]],['东屯渡试田',beds[0].p],['东郊集',market],['浏阳门外收货行',gateShop],...entrances,...north.map(v=>[v.name,[v.x,v.z]]),...peaks,...outings,...scenic]
export const ferryDay={first:360,last:1050,seats:8}
const berth=(boat,n)=>[ferryX(boat,n),630.46]
export function seat(boat,n,i){
 const [x,z]=berth(boat,n)
 return [x+[-.91,-.6,-.3,0,.3,.6,-1.23,1.26][i],z+(i%2?.13:-.13),.0226]
}
const deck=i=>[berths[i]-.859,631.23,.0226]
export function ticket(t,side,stop=false){
 const leave=Math.max(360,Math.ceil((t+4)/30)*30)
 if(stop||leave>1050)return null
 return {side,leave,land:leave+26,slot:leave===390&&!side||leave===990&&side?0:7}
}
export function crossing(geo,t,side,leave,slot){
 const board=side?west:east,shore=side?east:west
 const [a,b,c,d]=side?[3,2,1,0]:[0,1,2,3],f=side?1:0,s=1-f
 const start=p=>[...p,geo.base(...p)+.0023],n=t-leave
 const travel=(points,from,to,activity)=>({...line(points).at((n-from)/(to-from)),activity,walk:true})
 if(n< -4)return {p:board,activity:'候船 · '+bell(leave)}
 if(n<0)return travel([start(board),deck(a),seat(f,leave,slot)],-4,0,'登船')
 if(n<8||n>=15&&n<23){
  const boat=n<8?f:s
  return {p:seat(boat,t,slot),boat,slot,yaw:side?1.57:-1.57,activity:(boat?'西汊':'东汊')+'客渡 · '+(slot+1)+' 座'}
 }
 if(n<15){
  const island=geo.trip.piers[1]
  return travel([seat(f,leave+8,slot),...(side?back(island):island),seat(s,leave+15,slot)],8,15,'橘洲换船')
 }
 return travel([seat(s,leave+23,slot),deck(d),start(shore)],23,26,'下船')
}
export function grain(t){
 const ramp=(a,b)=>limit((t-a)/(b-a),0,1),gone=t<450||t>=770
 const f=ramp(450,510)-ramp(710,770)
 const moved=limit(Math.floor((t-510)/7),0,24),porters=t>=510&&t<678&&((t-510)%7)<4?1:0
 const stored=limit(Math.floor((t-510)/42),0,4)*6
 const bins=Math.min(moved,stored)
 return {p:blend([536,551,0],[549.07,566.41,0],f),gone,boat:24-moved-porters,carry:porters,quay:moved-bins,store:bins}
}
export function goods(t){
 const kitchen=t>=544?4:0,market=t>=477&&t<900?12-kitchen:0
 return {kitchen,market,cart:12-market-kitchen}
}
export function gateState(g,t,player,hold){
 if(t>=360&&t<1140)return '开'
 if(t>=1140&&player&&inDoor(player,g)&&(!hold||hold[gates.indexOf(g)]>0))return '待清道'
 return '闭'
}
export function population(geo){
 const {houses,route,base}=geo,people=[]
 const urban=houses.filter(h=>h.door[0]>559&&h.door[0]<604&&h.door[1]>513&&h.door[1]<620&&geo.floor(...h.door)!=null)
 const surnames='陈刘王易李曾周胡罗贺吴彭黄唐张谢何杨苏陶'
 const given='安宁青河平禾松竹云和林秋春柏石舟衡山泉文竹清溪雨桐'
 const nearest=(p,list)=>list.slice().sort((x,y)=>dist(x.door,p)-dist(y.door,p))[0]
 const bunks=new Map()
 function add(job,near=street,kind='市民',home){
  const i=people.length,origin=home||nearest(near,urban.filter(h=>(bunks.get(h.id)||0)<2))
  const number=(bunks.get(origin.id)||0)+1
  bunks.set(origin.id,number)
  const name=surnames[i%20]+given[Math.floor(i/20)]+given[(i*7+6)%25]
  const person={height:(x,z)=>geo.track(x,z)??base(x,z)+.0023,i,name,id:'CSN-'+String(i+1).padStart(3,'0'),job,kind,home:origin.door,house:origin.id,bed:origin.id+'-'+number,number,events:[]}
  people.push(person)
  return person
 }
 const quarters={id:'巡抚署营房',door:office}
 const to=(who,begin,end,activity,ps,extra={})=>{
  const l=ps.length>1?line(ps.map(p=>p.length>2?p:[...p,who.kind==='漕运'&&p[0]<553?.047:geo.track(...p)??geo.base(...p)+.0023])):null
  who.events.push({begin,end,activity,at:t=>l?{...l.at((t-begin)/(end-begin)),walk:true,...extra}:{p:ps[0],...extra}})
 }
 const stay=(who,a,b,name,p)=>to(who,a,b,name,[p])
 function trip(o,begin,end,ps,act,duration=30,out='出门',ret='归家'){
  to(o,begin,begin+duration,out,ps);stay(o,begin+duration,end,act,ps.at(-1));to(o,end,end+duration,ret,back(ps))
 }
 const city=(h,p)=>[h,...route(h,p),p]
 const mouth=g=>[g.offset(2),g.p,g.offset(-2)]
 const south=legs[1],landing=legs[0][0]
 // Eight commuters, delayed as a complete return booking if an extra player boards.
 for(let i=0;i<8;i++){
  const o=add(i<5?'书院学子':'麓山香客',landing,'行旅')
  o.rider=i
  const road=[...city(o.home,gates[5].offset(2)),...south]
  const dest=i<5?legs[2]:[...geo.west,...geo.hill.slice(1).map(p=>p.slice(0,3))]
  const goal=dest.at(-1),start=360+i*1.35
  to(o,start,384,'前往文津',road)
  stay(o,384,386,'候船',east)
  for(const [side,leave] of [[0,390],[1,990]]){
   o.events.push({begin:leave-4,end:leave+26,at:t=>crossing(geo,t,side,leave,i)})
  }
  stay(o,416,416+i*.8,'整装',west)
  to(o,416+i*.8,i<5?450:523,i<5?'沿古道入学':'拾级上山',dest)
  if(i<5){
   for(const [a,b,act] of [[450,540,'晨读'],[540,690,'听讲'],[690,780,'用斋'],[780,950,'习字']])stay(o,a,b,act,goal)
  }else stay(o,523,876,'礼佛 · 麓山寺',goal)
  to(o,i<5?950:876,982-i*.8,'下山归渡',back(dest))
  stay(o,982-i*.8,986,'候船',west);to(o,1016,1050+i*1.6,'回城归家',back(road))
 }
 const marketJobs=['肉贩','厨子','跑堂','铁匠','药师','茶博士','米商','布商','蒸饼贩','鱼贩','果商','货郎']
 const posts=[stall,inn,[564.68,586.99],[564.54,575],[565.91,586.52],[565.95,579],[565,571],[565.75,573],[565.1,589],[565.4,593.17],[567.45,593],[565.5,581.76]]
 for(const [i,job] of marketJobs.entries()){
  const p=posts[i],o=add(job,[564+(i%3)*5,574+i*1.45],'百业')
  const road=city(o.home,p)
  if(i===0)trip(o,414,900,road,'摆案卖肉',63,'推车运肉','收摊推车')
  else if(i===1){
   to(o,449,488,'开灶',road);stay(o,488,515,'备菜',inn)
   to(o,515,529,'去肉案',[inn,stall]);stay(o,529,534,'称肉',stall)
   to(o,534,544,'提肉回店',[stall,inn]);stay(o,544,1080,'烹饪',inn)
   to(o,1080,1117,'收灶归家',back(road))
  }else trip(o,398+i*10,930+i*11,road,['','','接菜上桌','锻铁','配药','沏茶','称米','量布','蒸饼','卖鱼','卖果','沿街叫卖'][i],37)
 }
 const wharf=[...mouth(gates[6]),dock]
 const crewHome=nearest([559,571],urban)
 for(let i=0;i<6;i++){
  const o=add(['粮船船主','粮船水手','脚夫','脚夫','仓吏','粮车夫'][i],dock,'漕运',i<2?{id:'CS-039-1',door:[588.07,414.48]}:crewHome)
  o.freight=i
  if(i<2)o.events.push({begin:450,end:770,at:t=>({p:grain(t).p.map((v,j)=>v+[0,i?.75:-.75,.034][j]),activity:t<510?'运粮入港':t<710?'靠泊候卸':'空船返航'})})
  else{
   const ps=[...city(o.home,wharf[0]),...wharf.slice(1),[552.08,569,.054],[551.75,567.24,.047]]
   to(o,407+i*8,510,'到埠报到',ps)
   const start=ps.at(-1)
   o.events.push({begin:510,end:678,at:t=>{
    const f=(t-510)%7,turn=Math.floor((t-510)/7)%2
    if(i===4)return {p:start,activity:'验粮入账'}
    if(i===5){
     const u=limit(((t-510)%42-26)/8,0,1)-limit(((t-510)%42-34)/8,0,1)
     return {p:blend(start,[553.7,569.55,.09],u),activity:'粮车短驳',walk:u>0}
    }
    const a=turn===i-2?f:0,b=[549.63,567.24,.043]
    return {...line([b,start]).at(a<4?a/4:1-(a-4)/3),activity:turn===i-2?(f<4?'负粮上岸':'回船接粮'):'等候接班',walk:turn===i-2}
   }})
   to(o,678,728,'卸毕归家',back(ps))
  }
 }
 for(let i=0;i<2;i++){
  const p=i?west:east,h=i?{id:'道岸舟舍',door:[496.83,631.28]}:{id:'文津舟舍',door:[551.28,629.97]}
  const o=add('渡工',p,'行旅',h)
  const road=[h.door,p,deck(i?3:0),[ferryX(i,358)+.95,630.46,.024]]
  to(o,302,358,'开渡准备',road)
  o.events.push({begin:358,end:1074,at:t=>({p:[ferryX(i,t)+.95,630.46,.024],activity:'撑篙',boat:i})})
  to(o,1074,1129,'收船归家',back(road))
 }
 const farmHome=p=>nearest(p,houses.filter(h=>['CS-038','CS-039','CS-040'].includes(h.id.slice(0,6))))
 for(let i=0;i<12;i++){
  const village=i<6,job=['农夫','插秧妇','牧童','渔户','汲水人','樵夫','菜农','菜农','挑菜商','瓜农','佃农','担水人'][i]
  const p=[[921.1,699.3],[920,696.23],[917.05,693.65],[923.2,696.7],[920.4,693.4],[914,694],[637.1,582],[639.5,583],[564.63,587],[634,582],[642,582],[641.2,581]][i]
  const o=add(job,p,'乡野',farmHome(village?[i%2?922:925,691]:[i%2?636:640,579]))
  const via=village?[921.2,694.2]:[638,580.88]
  const ps=i===8?[o.home,via,[629,582],[614,590],...back(mouth(gates[3])),...route(gates[3].offset(2),p),p]:[o.home,via,p]
  trip(o,368+i*6,1010+i*4,ps,['锄草','插秧','放牛','下网','汲水','拾柴','除草','采菜','卖菜','理瓜架','锄草','担水'][i],i===8?75:31)
 }
 for(const [j,g] of gates.entries())for(const k of [-1,1]){
  const o=add('守兵',office,'九门',quarters)
  o.gate=j;o.post=g.name
  const dest=g.offset(j===5?1.82:1.64,k*(j===5?.38:.76)),ps=[office,...back(route(dest,office)),dest]
  to(o,270+j*4,354,'赴'+g.name,ps);stay(o,354,360,'开闩',dest)
  stay(o,360,1135,'值守',dest);stay(o,1135,1140,'清道落闩',dest)
  to(o,1140,1210+j*3,'结伴回署',back(ps))
 }
 const north=[...mouth(gates[0]),[576,500],[581,482],[583,464],[586,456.6]]
 // People living outside the prefectural walls do not need a gate trip.
 for(const [job,building,dest,via,activity] of [
  ['茶肆掌柜','CS-002-23',[501.45,537.26],[501,537.77],'看茶摊'],
  ['酒客','CS-002-23',[505.71,537.38],[502,537.86],'赴溁湾市'],
  ['渔夫','CS-038-1',[580.13,416.1],[584,416.1],'理网'],
  ['埠头货郎','CS-039-1',[583.63,417.06],[586,416.6],'沿港叫卖']
 ]){
  const h=houses.find(h=>h.id===building)
  const o=add(job,dest,'乡野',h)
  trip(o,379+o.i%4*21,979+o.i%4*24,[o.home,via,dest],activity,28)
 }
 for(let i=0;people.length<96;i++){
  const home=[562+(i*11)%40,514+i*31%97],job=i<5?'开福香客':i<10?'居家居民':i%4===0?'街坊长者':i%3===0?'赶集人':'坊间居民'
  const o=add(job,home,'街坊')
  if(i<5)trip(o,363+9*i,626+i*4,[...city(o.home,north[0]),...north.slice(1)],'开福寺上香',78)
  else if(i<10){
   const b=o.home,c=route(b,street)[1]||street
   for(const a of [481,657,913])trip(o,a+i,96+a,[b,blend(b,c,.55)],'门前洒扫',12)
  }else{
   const out=401+i*41%340,ret=out+150+i*13%175
   const dest=[street,inn,[565.04,574],[565.52,590.2],[600,609],[574,570]][i%6]
   const ps=city(o.home,dest)
   to(o,out,out+53,'出门',ps)
   const q=route(dest,street);to(o,out+53,out+110,'逛街',[dest,...q,street])
   stay(o,out+110,ret,'歇脚闲谈',street);to(o,ret,ret+64,'回家',back(city(o.home,street)))
  }
 }
 localPeople(geo,add,trip)
 geo.clear()
 return people
}
export function daily(o,t,day={}){
 const atHome={p:o.home,inside:true,activity:t<320||t>=1220?'就寝':'居家'}
 if((o.rider!=null||o.job==='渡工')&&day.stop)return {...atHome,activity:t>=360&&t<1030?'停航 · 留家':atHome.activity}
 let clock=t
 if(o.rider===7){
  const there=day.book?.includes(390)?30:0,back=day.book?.includes(990)?30:0
  if(t>=384&&t<384+there)return {p:east,activity:'满员 · 等下一班'}
  if(t>=982&&t<982+back)return {p:west,activity:'满员 · 等下一班'}
  if(t>=982)clock-=back
  else if(t>=384&&t<876)clock-=there
 }
 if(o.gate!=null&&t>=1140)clock=Math.max(1139,t-(day.hold?.[o.gate]||0)-(day.hold?.[o.gate] ? .01 : 0))
 const ev=o.events.find(e=>e.begin<=clock&&clock<e.end)
 if(!ev)return atHome
 const pose=ev.at(clock)

 if(pose.walk&&pose.p.length===3&&o.kind!=='漕运'&&o.job!=='渡工'&&!pose.activity)pose.p[2]=o.height(...pose.p)
 return {activity:ev.activity,...pose}
}
