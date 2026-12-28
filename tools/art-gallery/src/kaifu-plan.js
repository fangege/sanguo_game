// Local reconstruction in approximate metres. South is +Z. The compound is
// deliberately independent of the much smaller city-scale entrance.
export const halls=[
 // name, x, z, width, depth, colonnade, roof style, dedication
 ['三圣殿',0,9,18,11,5.6,1,'弥勒'],
 ['大雄宝殿',0,-25,27,18,8.1,2,'释迦'],
 ['毗卢殿',0,-64,23,15,6.7,1,'毗卢'],
 ['财神宝殿',-32,9,14,10,4.8,1,'财神'],
 ['历史陈列馆',-32,-12,14,11,4.4,0,'陈列'],
 ['念佛堂',-32,-35,15,12,5,1,'弥陀'],
 ['禅堂',-32,-60,14,14,4.5,0,'禅'],
 ['菩提阁',32,9,15,11,5.7,2,'弥陀'],
 ['客堂',32,-13,14,10,4.3,0,'客'],
 ['摩尼所',32,-35,14,11,4.7,0,'经'],
 ['药师殿',32,-57,16,12,5.4,1,'药师'],
 ['大悲殿',65,0,29,21,8.3,2,'观音'],
 ['藏经楼',65,-43,23,16,6.4,2,'经'],
 ['斋堂',-32,-82,15,10,4.4,0,'斋'],
 ['紫微堂',0,-85,19,9,4.2,0,'经']
]
export const destinations=[
 ['山门',0,91,'三座拱门，高低相间。门额从右向左读作「古开福寺」。'],
 ['九龙观音',0,55,'白石观音立在放生池中，两侧分列钟鼓楼。'],
 ['清泰桥',0,34,'由此向北，沿中轴依次参观三圣殿、大雄宝殿、毗卢殿。'],
 ...halls.map(([name,x,z,w,d])=>[name,x+(['大雄宝殿','毗卢殿'].includes(name)?4:0),z+d/2+(name==='大雄宝殿'||name==='大悲殿'?8:5),{
  三圣殿:'前殿又称弥勒殿、天王殿。弥勒居中，两旁分列四大天王。',
  大雄宝殿:'中进正殿。看屋脊宝瓶、法轮和檐角铜铃，入殿可绕到白石主像背后。',
  毗卢殿:'后殿以毗卢遮那佛为中心，周围的罗汉群像在这里作简化展示。',
  大悲殿:'东院大殿，重檐朱柱。殿前向南可望碧浪湖。',
  药师殿:'位于中轴东侧，由摩尼所北行可至。',
  历史陈列馆:'西廊陈列区。开福寺始建于五代，寺院在历代多次修葺。'
 }[name]||'可沿两侧石径返回中轴，或从导览选择另一处。']),
 ['钟楼',18,52,'东侧钟楼，隔池与西侧鼓楼相望。'],
 ['鼓楼',-18,52,'西侧鼓楼，沿中间石道北行可到清泰桥。'],
 ['碧浪湖',44,45,'放生池以东，隔着柳岸与湖中亭榭相望。'],
 ['湖心亭',74,49,'从东岸石桥入亭，向西回望寺内中轴。']
]
export function precinctPlan(){
 const blocks=[],floors=[],pools=[[-41,39,22,70],[48,85,22,70]]
 const box=(x,z,w,d,h=6,y=0)=>blocks.push({x,z,a:w/2,b:d/2,h,y})
 function deck(x,z,w,d,h){floors.push([x,z,w/2,d/2,h])}
 const inRect=(x,z,[a,b,u,v])=>Math.abs(x-a)<=u&&Math.abs(z-b)<=v
 const onDeck=(x,z)=>Math.abs(x)<3.1||Math.abs(x)<24&&Math.abs(z-46)<8||
  Math.abs(x)<6.9&&Math.abs(z-46)<9||Math.abs(x)<18&&Math.abs(z-25)<3||
  Math.abs(x-74)<5&&Math.abs(z-45)<5||x>=74&&Math.abs(z-45)<1.55
 function floor(x,z){
  for(const r of floors)if(inRect(x,z,r))return r[4]
  if(Math.abs(x)<3.1&&z>=22&&z<=38)return .08+.42*Math.sin(Math.PI*(z-22)/16)
  if(Math.abs(x)<3.1&&z>=54&&z<=70)return .08+.22*Math.sin(Math.PI*(z-54)/16)
  return .05
 }
 function water(x,z){return !onDeck(x,z)&&pools.some(([a,b,c,d])=>x>=a&&x<=b&&z>=c&&z<=d)}
 function clear(x,z,r=.32){
  if(x< -44.9||x>88.8||z< -93.8||z>99)return false
  for(const dx of [-r,r])for(const dz of [-r,r])if(water(x+dx,z+dz))return false
  return !blocks.some(o=>o.y<1.9&&Math.abs(x-o.x)<o.a+r&&Math.abs(z-o.z)<o.b+r)
 }
 for(const [name,x,z,w,d,h,t,kind] of halls){
  const y=t===2?.74:.44
  deck(x,z,w+1.8,d+1.8,y)
  for(let i=0;i<4;i++)deck(x,z+d/2+1.15+i*.39,w*.47,.4,y*(4-i)/5)
  for(const s of [-1,1]){
   if(!x&&t){
    box(s*w/2,z+1.4,.32,d-2.8,h+y)
    box(s*w/2,z-d/2+1.4,.32,2.8,h+y,y+3.2)
   }else box(x+s*w/2,z,.32,d,h+y)
   for(const j of [-1,1])box(x+s*w*.319,z+j*d*.222,.46,.46,h+y)
   box(x+s*w*.24,z+d/2+1.65,.33,2,1.45)
   box(x+s*(w/4+1.05),z+d/2-1.58,w/2-2.1,.28,h+y)
   box(x+s*w*.31,z-d/2,w*.38,.27,h+y)
   if(t===0)box(x+s*w*.35,z-1,1.3,d*.54,2.8)
  }
  box(x,z-d/2,w*.32,.27,h+y)
  if(t)box(x,z-d*.13,w*.48,d*.37,4+y)
  else box(x,z-1,w*.36,1.8,1.6)
  const bays=w>=23?5:3
  for(let k=0;k<=bays;k++)box(x+w*(k/bays-.5),z+d/2,.46,.46,h+y)
  box(x,z,w+3.1,d+3.2,h+8,h+y-.68)
 }
 for(const s of [-1,1]){
  box(s*3.4,75,3,1.35,9);box(s*9.1,75,2.2,1.35,8)
  box(s*6.44,75,3.2,1.5,8,2.72)
  box(s*18,46,8.2,8.2,13)
 }
 box(0,75,4.25,1.52,11.8,3.64)
 box(-28.25,75,36.5,.72,4);box(50,75,80,.72,4)
 box(0,46,4.1,4.1,9)
 for(const z of [-9,-47])box(0,z,2.5,2.5,4)
 for(const x of [-8.4,-4.38,4.38,8.4])box(x,76.9,.84,1.18,2.2)
 for(const s of [-1,1])for(const t of [-1,1])box(74+s*3,45+t*3,.4,.4,5)
 box(74,45,9,9,10,4.45)
 return {blocks,clear,floor,water,box,pools,...navigation(blocks,clear)}
}

export function navigation(blocks,clear){
 function move(p,dx,dz){
  const count=Math.max(1,Math.ceil(Math.hypot(dx,dz)/.14))
  for(let i=0;i<count;i++){
   if(clear(p.x+dx/count,p.z))p.x+=dx/count
   if(clear(p.x,p.z+dz/count))p.z+=dz/count
  }
 }
 // Slab intersections include the lintels and the undersides of roofs.
 function camera(p,v,len){
  for(const o of blocks){
   let lo=0,hi=len
   for(const [u,t,a,b] of [[p.x,v.x,o.x-o.a-.18,o.x+o.a+.18],[p.z,v.z,o.z-o.b-.18,o.z+o.b+.18],[p.y,v.y,o.y-.18,o.h+.18]]){
    if(Math.abs(t)<1e-7){if(u<a||u>b){hi=-1;break}continue}
    const m=(a-u)/t,n=(b-u)/t
    lo=Math.max(lo,Math.min(m,n));hi=Math.min(hi,Math.max(m,n))
    if(lo>hi)break
   }
   if(lo<=hi)len=Math.max(.04,lo-.06)
  }
  return len
 }
 return {move,camera}
}
