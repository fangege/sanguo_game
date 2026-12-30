// Usage: node test.cjs <private-standalone>
const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const W=new Function('room167','trade167','hamlet167',code.slice(code.indexOf('function Winter(){'),code.indexOf('function makeYard(T,z,W)'))+';return Winter()')(()=>null,[],{})
const act=(s,...a)=>W.act(s,...a)[0],eq=assert.equal
function collect(s,k,j){
 s.pos=W.point(k,j)
 const a=W.targets(s,0)
 eq(a.id,k);eq(a.j,j)
 let n=act(s,'strike',0)
 eq(n.hand,s.hand);eq(W.spent(n,k,j),true)
 return n
}
for(const hard of [false,true]){
 for(const k of ['wild','fruit']){
  const value=k==='wild'?(hard?2:3):(hard?3:4)
  eq(W.plots[k].length,k==='wild'?16:12)
  W.plots[k].forEach((_,j)=>{
   let s=W.fresh(hard);s.hand='pick'
   s=collect(s,k,j)
   assert(!W.nearby(s,k,.1).length)
   const qty=k==='wild'?2:3
   eq(W.count(s.bag,k),qty)
   eq(W.quote(s),value*qty)
   if(k==='fruit'){
    const [fed,msg]=W.act(s,'snack')
    eq(fed.power,100);eq(W.count(fed.bag,k),qty-1);assert.match(msg,/野果/)
   }
   assert.throws(()=>act(s,'sell',k,1))
   s.pos=W.xy('town')
   let t=act(s,'sell',k,1)
   eq(t.cash-s.cash,value);eq(W.count(t.bag,k),qty-1)
   t=act(t,'bulk');eq(t.cash,30+value*qty);eq(t.bag.length,0);assert(t.sold)
   assert.throws(()=>act(t,'bulk'))
   t.t=1080;assert.throws(()=>act(t,'sell',k,1),/营业/)
  })
 }
 let s=act(W.fresh(hard),'meet')
 for(let j=2;j<=6;j++){
  s=collect(s,'wild',j)
  if(j<6)s=collect(s,'fruit',j)
 }
 eq(W.count(s.bag,'wild'),10);eq(W.count(s.bag,'fruit'),12);eq(W.slots(s.bag),6)
 eq(s.power,74);assert(s.goals[3])
 s=act(s,'wait',null,107);s.pos=W.xy('town')
 eq(W.time(s.t),'16:37')
 eq(W.quote(s),hard?56:78)
 let t=act(s,'bulk')
 eq(t.cash,hard?86:108);eq(W.slots(t.bag),0)
 console.log(hard?'hard':'normal',W.time(s.t),W.quote(s),t.cash)
 s.pos=W.xy('home')
 s=act(s,'sleep')
 eq(W.spent(s,'fruit',2),true);eq(W.spent(s,'wild',2),false)
 s=act(s,'sleep');eq(W.spent(s,'fruit',2),false)
 s=act(s,'sleep');eq(W.count(s.bag,'rot'),22);eq(W.quote(s),0)
}
let s=W.fresh();s.took={fruit:[3],wild:[3,3]};delete s.used
W.restore(s);eq(W.spent(s,'fruit',1),true);eq(W.spent(s,'wild',0),true);eq(W.spent(s,'wild',2),false)
s.bag=[{k:'wood',n:10,exp:0}];s.pos=W.point('wild',3)
assert.throws(()=>act(s,'strike',0),/布包/);eq(W.spent(s,'wild',3),false);eq(s.power,100)
s.bag=[{k:'wood',n:3,exp:0},{k:'wild',n:2,exp:3},{k:'fruit',n:3,exp:3}]
s.pos=W.xy('town');s.store=[]
eq(W.quote(s),24);s=act(s,'bulk');eq(W.count(s.bag,'wood'),2);eq(W.count(s.bag,'wild'),0);eq(s.cash,54)
console.log('PASS 28 plants, sell one/all, cooldowns, spoilage, migration, full bag, protected firewood')
