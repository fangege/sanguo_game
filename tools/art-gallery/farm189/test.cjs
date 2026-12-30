const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const [W,models]=new Function(code.slice(code.indexOf('const hamlet167='),code.indexOf('function makeYard(T,z,W)'))+';return [Winter(),goods184]')()
const act=(s,...args)=>W.act(s,...args)[0],eq=assert.equal
const item=(k,n,exp=0)=>({k,n,exp}),base=(day=1)=>({...W.fresh(),seed174:184,day})
const shapes=new Set()
eq(W.cropList.length,20)
eq(Object.keys(W.items).length,122)
for(const k of [...Object.keys(W.items),...W.cropList.flatMap(c=>Array.from({length:6},(_,i)=>'plot_'+c.k+'_'+i))]){
 const m=models.model(k)
 assert(m.length&&m.flat(2).every(Number.isFinite),k)
 const shape=JSON.stringify(m.map(o=>o.slice(0,3)))
 assert(!shapes.has(shape),k)
 shapes.add(shape)
}
eq(shapes.size,242)
const town=s=>({...s,t:610,pos:W.xy('town')}),night=s=>act({...s,pos:W.xy('home')},'sleep')
function aim(s,j,h){
 const [x,z]=W.place189(j)
 s.pos=[x,z-.47]
 if(h&&W.hands[h]){delete s.palm;s.hand=h}
 else if(h)s.palm=h
 return s
}
function tend(s,j,h){
 const state=aim(s,j,h)
 eq(W.targets(state,0)?.j,j)
 const result=act(state,'strike',0)
 eq(state.t,result.t);assert(W.valid189(result))
 return result
}
for(const c of W.cropList){
 let s=town(base([15,43,71,1][c.month]))
 s.cash=100;s=act(s,'buy',c.seed)
 eq(s.cash,100-c.cost)
 s.farm[0].soil=true
 s=tend(s,0,c.seed)
 eq(s.farm[0].crop,c.k);eq(W.count(s.bag,c.seed),0)
 const seen=new Set([W.stage189(s.farm[0])])
 for(let i=0;i<c.days;i++){
  s.farm[0].wet=s.day
  s=night(s)
  eq(s.farm[0].age,i+1)
  seen.add(W.stage189(s.farm[0]))
 }
 eq(seen.size,5)
 assert(W.ready189(s.farm[0]))
 const full={...structuredClone(s),bag:[item('wood',100)]}
 assert.throws(()=>tend(full,0,'knife'),/装不下/)
 assert(W.ready189(full.farm[0]))
 s=tend(s,0,'knife');eq(W.count(s.bag,c.k),c.qty)
 eq(s.bag[0].exp,s.day+c.life-1)
 const before=s.cash
 s=act(town(s),'bulk')
 eq(s.cash-before,c.value*c.qty)
 if(c.again){
  assert(!W.ready189(s.farm[0]))
  for(let i=0;i<c.again;i++){s.farm[0].wet=s.day;s=night(s)}
  assert(W.ready189(s.farm[0]))
 }else assert(!s.farm[0].crop)
}
console.log('PASS 242 distinct meshes, 20 complete crop cycles, 5 phases, regrowth, sales, expiry, inventory rollback')
const met=()=>act(base(1),'meet'),clone=s=>W.restore(JSON.parse(JSON.stringify(s)))
let s=met()
eq(W.count(s.bag,'sow15'),6)
for(const [j,h,cost] of [[1,'knife',2],[13,'pick',7],[30,'axe',6],[0,'hoe',2]]){
 const energy=s.power
 s=tend(s,j,h);eq(energy-s.power,cost);eq(s.farm[j].wild,'')
}
assert(s.farm.slice(0,4).every(b=>b.soil))
function well(s){
 s.pos=[921.7,587.67];s.hand='pail'
 return act(s,'strike',0)
}
s=tend(s,0,'sow15')
assert.throws(()=>tend(s,0,'pail'),/水桶空/)
s=well(s);eq(s.water189,3)
s=tend(s,0,'pail');eq(s.water189,2)
assert(s.farm.slice(0,4).every(b=>b.wet===1))
s.tool={hoe:true,pail:true};s=well(s);eq(s.water189,6)
const energy=s.power
s=tend(s,4,'hoe');eq(energy-s.power,1)
s=night(s);eq(s.farm[0].age,1)
s=act(s,'wait',null,21);eq(s.help189.length,1)
s=night(met());s.t=360;eq(s.day,2)
const plant=(i=0,k='crop15')=>({soil:true,wild:'',crop:k,age:i,days:7,wet:0})
for(let i=0;i<6;i++)s.farm[i]=plant(i)
s.farm[6]=plant(7);s.farm[7]=plant(6);s.farm[7].wet=s.day
s=act(s,'wait',null,21);assert.deepEqual(s.help189,[5])
s.farm[4].wet=2
s=act(clone(s),'wait',null,20);assert.deepEqual(s.help189,[5,3,2])
assert(!W.valid189({...s,route189:'bad'}))
s=act(clone(s),'wait',null,350);eq(s.help189.length,3)
s=night(s);eq(s.farm[0].age,0);eq(s.farm[5].age,6)
s.day=4;s=act(s,'wait',null,60);eq(s.help189.length,0)
s=night(s);eq(s.farm[0].age,1)
s=base(14);s.farm[0]=plant();s.farm[1]=plant(1,'crop18')
s=night(s);eq(s.day,15);assert(s.farm[0].dead&&!s.farm[1].dead)
s=tend(s,0,'knife');assert(!s.farm[0].crop)
s=met();s.day=10;s.farm[0].soil=true
assert.throws(()=>tend(s,0,'sow15'),/来不及/)
s.day=15;assert.throws(()=>tend(s,0,'sow15'),/不当季/)
eq(W.count(s.bag,'sow15'),6)
s=base(7);s.met=true;delete s.farm;s.plants=[0,4,4];s.cash=199;s.savings=325
assert(W.valid189(s))
s=clone(clone(s));eq(s.farm.length,36);eq(s.savings,325);eq(s.cash,199);eq(W.count(s.bag,'sow15'),6)
s=base(1);s.met=true;s.bag=[item('wood',100)];s.store=[item('rock',120)]
s=clone(s);eq(s.parcel189,'sow15');s.bag=[]
s=act(s,'parcel189');eq(W.count(s.bag,'sow15'),6)
console.log('PASS direct tools, no time debit, upgrades, dawn, helper, rain, seasons, malformed & legacy saves')
for(const [k,o] of Object.entries(W.crafts).slice(18)){
 s=base(2);s.ash189=1
 s.store=Object.entries(o.parts).filter(([x])=>x!=='strawAsh').map(([x,n])=>item(({grains189:'crop5',veg189:'crop15'})[x]||x,n))
 s=act(s,'craft184',k)
 if(o.delay){s.day+=o.delay;s=act(s,'collect184','0')}
 eq(W.count(s.bag,k),o.qty,k)
}
for(const k of ['humus','ash','manure']){
 s=met();s.bag.push(item(k,2))
 for(let j of [2,3]){
  s.farm[j].soil=true
  s=tend(s,j,k);s=tend(s,j,'sow15')
  eq(s.farm[j].days,k==='ash'?6:7)
  s.farm[j].age=s.farm[j].days;s=tend(s,j,'knife')
 }
 eq(W.count(s.bag,'crop15'),k==='manure'?5:4)
}
console.log('PASS all 13 new processing recipes and 3 fertilizers')
