const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const [W,models,K,P,D]=new Function(code.slice(code.indexOf('const hamlet167='),code.indexOf('function makeYard(T,z,W)'))+';return [Winter(),goods184,kits192,packs192,bites192]')()
const act=(s,...args)=>W.act(s,...args)[0],eq=assert.equal
const shops=W.market192, goods=new Set(shops.flatMap(m=>m.stock)),shapes=new Set()
const arrive=(m,state=W.fresh())=>({...state,cash:30000,t:600,pos:m.stop.slice()})
const order=(s,k,n=1,m=W.counter192(s))=>act(s,'shop192',k,n,false,m.i)
const get=(k,s)=>order(arrive(shops.find(m=>m.stock.includes(k)),s),k)
eq(new Set(shops.map(m=>m.town)).size,6)
for(const field of ['title','kind','who'])eq(new Set(shops.map(m=>m[field])).size,18)
for(const k of [...Object.keys(W.items),...Object.keys(K),...Object.keys(P)]){
 const m=models.model(k)
 assert(m.length&&m.flat(2).every(Number.isFinite),k)
 const shape=JSON.stringify(m.map(o=>o.slice(0,3)))
 assert(!shapes.has(shape),k);shapes.add(shape)
}
for(const m of shops){
 eq(shops.filter(x=>x.town===m.town).length,3)
 for(const k of m.stock){
  let s=arrive(m)
  if(k==='pack24')s.cap=16
  if(k==='pack32')s.cap=24
  eq(W.counter192(s),m)
  const fee=W.supply192(m,k)
  assert(fee>0&&W.goodsName(k),k)
  assert.throws(()=>order({...s,t:m.close},k,1,m))
  assert.throws(()=>order({...s,cash:fee-1},k))
  assert.throws(()=>order({...s,pos:W.xy('home')},k,1,m))
  assert.throws(()=>order(s,k,1,shops[(m.i+1)%18]))
  let r=order(s,k)
  eq(s.cash-r.cash,fee);eq(s.t,r.t);assert(W.valid192(r))
  if(K[k]){
   eq(W.chosen(r,K[k][2]),k);assert.throws(()=>order(r,k))
   const slot=K[k][2],removed=act(r,'fit192',slot,1,false,'')
   eq(W.chosen(removed,slot),'');eq(W.chosen(act(removed,'fit192',slot,1,false,k),slot),k)
   const target={axe:'wood',pick:'rock',rod:'fish'}[slot]
   if(target){
    const [x,z]=W.point(target,0,r);r.pos=[x,z-.6]
    eq(W.targets(r,0)?.id,target)
    const a=act(r,'strike',0)
    eq(a.t-r.t,K[k][3]);eq(W.energy(r)-W.energy(a),K[k][4])
    if(target==='wood')eq(W.count(a.bag,'log')-W.count(r.bag,'log'),k==='saw192'?2:1)
   }
  }else if(P[k]){
   if(k!=='pack16'){assert.throws(()=>act(r,'claim'));r=act({...r,t:r.t+360},'claim')}
   eq(r.cap,P[k][0])
  }else{
   eq(W.count(r.bag,k),W.count(s.bag,k)+1)
   const stock=W.stock192(s,m,k)
   eq(W.stock192(r,m,k),stock-1);assert.throws(()=>order(r,k,stock))
   eq(W.stock192({...r,day:r.day+1},m,k),stock)
   if(W.tradeGoods.includes(k))for(const shop of shops)assert(fee>W.bids192(s,shop,k),k)
  }
 }
 for(const k of m.want){
  const s={...arrive(m),bag:[{k,n:2,exp:0}],lock:false}
  assert(W.tradeGoods.includes(k),k)
  eq(act(s,'bid192',k,2,false,m.i).cash,s.cash+2*Math.floor(W.price(s,k)*1.2))
 }
}
console.log('PASS',goods.size,'products',shops.reduce((a,m)=>a+m.stock.length,0),'listings',shapes.size,'different meshes')
for(const k of [...Object.keys(K),...Object.keys(D),...Object.keys(P)])assert(goods.has(k))
const old=arrive(shops[0]);delete old.using192;delete old.kits192;old.tool={hoe:true,pail:true}
assert(W.valid192(old));eq(W.chosen(W.restore(old),'hoe'),'hoe1')
assert(!W.valid192({...old,kits192:['ax1','ax1']}));assert(!W.valid192({...old,using192:{axe:'pk2'}}))
assert(!W.valid192({...old,bought192:{'0_wood':-1}}))
let s=arrive(shops[0]);s.store=[];s.bag=[{k:'wood',n:10,exp:0}];s.lock=true
eq(W.count(act(s,'clear192','',1,false,0).bag,'wood'),2)
s.bag=[{k:'wood',n:100,exp:0}]
assert.throws(()=>order(s,'egg'));eq(W.stock192(s,shops[0],'egg'),24)
function run(s,j,h){
 const [x,z]=W.place189(j)
 s.pos=[x,z-.47];delete s.palm
 if(W.hands[h])s.hand=h;else s.palm=h
 eq(W.targets(s,0)?.j,j)
 const a=act(s,'strike',0);eq(s.t,a.t);return a
}
s=get('sc2',get('drill192',get('can2',get('hoe2'))))
s.farm.forEach(b=>b.wild='')
s=run(s,0,'hoe');eq(s.farm.filter(b=>b.soil).length,12)
s.water189=12;assert(W.valid189(s));s=run(s,0,'pail');eq(s.water189,10)
eq(s.farm.filter(b=>b.wet===s.day).length,8)
const c=W.cropList[15]
s.bag=[{k:c.seed,n:10,exp:0}]
for(const j of [0,4,8])s=run(s,j,c.seed)
eq(s.farm.filter(b=>b.crop).length,10)
s.farm.forEach(b=>{if(b.crop)b.age=b.days})
eq(W.count(run(get('sc1',s),0,'knife').bag,c.k),4*c.qty)
eq(W.count(run(s,0,'knife').bag,c.k),10*c.qty)
console.log('PASS full bag, reserve, migration, tool swaps, harvest, sowing, water and tilling')
