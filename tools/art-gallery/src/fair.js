import {shipments,market} from './county.js'
const dist=([x,z],[a,b])=>Math.hypot(x-a,z-b)
export const gateShop=[609.05,589.81]
export function balance(s){
 const departed=shipments.filter(a=>s.t>=a.begin)
 const received=departed.filter(a=>s.t>=a.end)
 const total=rows=>rows.reduce((n,a)=>n+a.n,0)
 return {stored:total(shipments)-total(departed),moving:total(departed)-total(received),
  fair:total(received.filter(a=>a.name!=='广济桥')),gate:total(received.filter(a=>a.name==='广济桥'))}
}
export function stock(s){
 const f=s.farm,r=f.receipts[s.day]||0
 const arrived=balance(s).fair
 return Math.max(0,3+r+arrived-(f.purchases[s.day]||0))
}
export function inventory(s){
 const {money,basket,goods=0}=s.farm
 return money+' 文　'+(Object.entries(basket).filter(([,n])=>n).map(([k,n])=>k+'×'+n).join(' ')||'空篓')+'　货包 '+goods+'　东郊集余货 '+stock(s)
}
export function tradeAt(s,shop=false){
 const f=s.farm,gate=dist(s.player,gateShop)<1.17
 if(!shop&&!gate&&dist(s.player,market)>.55)return
 const n=Object.values(f.basket).reduce((a,b)=>a+b,0)
 const open=s.t>=360&&s.t<1080
 const label=!open?'休市':gate?'交货':n?'卖出':'进货'
 const hint=!open?'卯时开集，酉时收摊':gate?'每包 5 文 · 持有 '+(f.goods||0)+' · 茶叶到货 '+balance(s).gate:n?'出售 '+n+' 份收成，得 '+2*n+' 文':'每包 3 文 · 余 '+stock(s)+' · 钱 '+f.money
 return {title:gate?'浏阳门外 · 收货行':shop?'杂货铺 · 柜台':'东郊集 · 粮菜行',hint,label,apply(){
  if(!open)return '06:00 至 18:00 营业'
  if(gate){
   if(!f.goods)return '去东郊集进货，再送到浏阳门外'
   const sum=f.goods*5;f.goods=0;f.money+=sum;return '货包售罄，得 '+sum+' 文 · 现有 '+f.money+' 文'
  }
  if(n){
   f.basket={};f.money+=n*2;f.receipts[s.day]=(f.receipts[s.day]||0)+n
   return '交售 '+n+' 份，得 '+n*2+' 文 · 现有 '+f.money+' 文'
  }
  if(!stock(s))return '暂时无货，午后留意货车'
  if(f.money<3)return '钱不够，先去试田收获'
  f.purchases[s.day]=(f.purchases[s.day]||0)+1;f.money-=3;f.goods=(f.goods||0)+1
  return '购得货包，送至浏阳门外 · 余 '+f.money+' 文'
 }}
}
