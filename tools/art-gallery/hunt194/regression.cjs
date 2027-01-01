const fs=require('node:fs'),assert=require('node:assert/strict')
function load(f){
 const t=fs.readFileSync(f,'utf8')
 return Function(t.slice(t.indexOf('const wheels167='),t.indexOf('const meshCache192='))+';return Winter()')()
}
const prev=load(process.argv[2]),W=load(process.argv[3])
let s=prev.fresh()
Object.assign(s,{seed174:2751,t:522,met:true,day:1,gift189:true,cash:148})
s.used.wood0=3
s.farm[0]={wild:'',soil:true,wet:1,crop:'crop0',age:1,days:4}
let before=structuredClone(s)
s=W.restore(JSON.parse(JSON.stringify(s)))
for(const k of ['farm','used','bag','store','seed174','cash','power','day','t'])assert.deepEqual(s[k],before[k],k)
assert.equal(W.count194(s),0)
assert.deepEqual(prev.scatter(before).all,W.scatter(s).all)
W.bindGround({floor:()=>.65,base:(x,y)=>x<500?.8:.1,afloat:(x,y)=>x>=602&&x<605,track:()=>null})
const scan=W.scatter(s),all=scan.window194([576,540],810)
assert.equal(new Set(all.filter(r=>r.k!=='cache194').map(r=>r.j)).size,all.length-24)
for(const k of W.rare194){
 const r=all.find(r=>r.k===k)
 assert(r,k)
 let src={...s,pos:r.p}
 assert.equal(W.targets(src).id,k)
 if(k==='crystal194'){
  assert.throws(()=>W.act(src,'strike',0),/选对工具/)
  src.hand='pick'
 }
 assert.deepEqual(W.nearby(src,k)[0],r.p)
 let full={...src,bag:[{k:'rock',n:50}]}
 assert.throws(()=>W.act(full,'strike',0),/布包装不下/)
 assert(!W.spent(full,k,r.j))
 let [a]=W.act(src,'strike',0)
 assert.equal(W.count(a.bag,k),1)
 assert.equal(W.targets(a)?.id,undefined)
 let until=a.used['wild@'+r.j]
 assert(until>=6&&until<=8)
 assert(W.spent({...a,day:until-1},k,r.j))
 assert.equal(W.targets({...a,day:until}).id,k)
 let town={...a,pos:W.market192[0].stop}
 const [sold]=W.act(town,'bid192',k,1,false,W.market192[0].i)
 assert(sold.cash>a.cash)
}
for(const [i,p] of scan.sites.entries()){
 s.pos=p
 assert.equal(W.targets(s).id,'cache194')
 const [opened]=W.act(s,'strike',0)
 assert(opened.cash>s.cash)
 s=W.restore(JSON.parse(JSON.stringify(opened)))
 assert.equal(W.count194(s),i+1)
 assert.notEqual(W.targets({...s,day:113})?.id,'cache194')
 assert.equal(W.minutes194(s,'zhi194'),i>=2?7:8)
 assert.equal(W.minutes194(s,'crystal194'),10)
}
const oldHome=prev.fresh()
Object.assign(oldHome,{met:true,t:360,day:15,gift189:true})
oldHome.farm=Array.from({length:36},()=>({wild:'',soil:true,wet:0,crop:'crop0',age:0,days:4}))
let h=W.restore(oldHome)
for(const [t,n] of [[381,12],[386,24],[391,36]]){
 ;[h]=W.act(h,'wait',null,t-h.t);assert.equal(h.farm.filter(x=>x.wet===h.day).length,n)
}
console.log('PASS migration, original patches, inventory, mining, sale, cooldown, 24 relics, tools and watering')
