const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const [W,models]=new Function(code.slice(code.indexOf('const hamlet167='),code.indexOf('function makeYard(T,z,W)'))+';return [Winter(),goods184]')()
const act=(s,...args)=>W.act(s,...args)[0],eq=assert.equal
const item=(k,n,exp=0)=>({k,n,exp}),base=(day=1)=>({...W.fresh(),seed174:184,day})
const files=new Set(),shapes=new Set()
for(const k of Object.keys(W.items)){
 const mesh=models.model(k)
 assert(mesh.length&&mesh.flat(2).every(Number.isFinite),k)
 files.add(JSON.stringify(mesh))
 shapes.add(JSON.stringify(mesh.map(f=>f.slice(0,3))))
}
eq(files.size,70);eq(shapes.size,70)
console.log('models',files.size,'different geometries',shapes.size)
for(const [k,n] of Object.entries({rock:5,wood:10,fruit:50,wild:50,chestnut:100})){
 eq(W.slots([item(k,1,2),item(k,n-1,3)]),1)
 eq(W.slots([item(k,n,2),item(k,1,3)]),2)
}
let s=base()
s.bag=[item('wild',31,5),item('wild',20,1)]
assert.deepEqual(W.stacks184(s.bag).map(x=>[x.n,x.exp]),[[50,1],[1,5]])
s=act(s,'put','wild',15);eq(s.store.find(r=>r.k==='wild').exp,1)
s=act(s,'sleep');eq(W.count(s.bag,'wild'),31);eq(W.count(s.bag,'rot'),5);eq(W.count(s.store,'rot'),15)
s=act({...base(),cap:1,bag:[item('wild',2,1),item('wild',3,2)]},'sleep')
eq(s.compost,2);eq(W.count(s.bag,'wild'),3)
s=act({...base(),cap:15,bag:[item('seed',1200)]},'put','seed',1200);eq(W.count(s.store,'seed'),1200)
s=base(15);delete s.rack;delete s.seasons184
s.end=true;s.t=1560;s.savings=119;s.bag=[item('fruit',6,16)];s=W.restore(s)
eq(s.t,360);eq(s.savings,119);eq(s.end,false);eq(W.count(s.bag,'fruit'),6)
for(const [d,name] of [[1,'冬月15日'],[14,'冬月28日'],[15,'春月1日'],[43,'夏月1日'],[71,'秋月1日'],[99,'冬月1日'],[127,'春月1日']])eq(W.date184(d),name)
s=base()
for(let i=0;i<226;i++){
 s=act({...s,t:1560},'daybreak')
 eq(s.day,i+2);assert(!s.end);assert(s.days.length<=112)
}
const found=new Set()
let total=0
for(const day of [1,5,15,43,71,99]){
 const src=base(day),spots=W.scatter(src)
 for(const k of Object.keys(W.flora))eq(!!spots[k].length,W.current(src,k),k)
 for(const {k,j,p} of spots.all){
  const f=W.flora[k],start={...src,pos:p,tool:{hoe:true},hand:f.tool||'pick'}
  eq(W.targets(start).id,k,k)
  if(f.tool)assert.throws(()=>act({...start,hand:'pick'},'strike',0))
  let a=act(start,'strike',0),n=W.amount(start,k,j)
  eq(W.count(a.bag,k),n);eq(a.t,start.t+f.minutes);eq(a.power,100-f.power)
  eq(W.spent(a,k,j),true);eq(W.nearby(a,k,.01).length,0)
  assert(a.used[k+j]>=day+f.lo&&a.used[k+j]<=day+f.hi)
  eq(W.spent({...a,day:a.used[k+j]},k,j),false)
  const price=W.price(a,k)
  eq(W.quote(a),n*price)
  let end=act({...a,pos:W.xy('town')},'bulk')
  eq(end.cash,a.cash+n*price);eq(end.bag.length,0)
  if(f.food)eq(act({...a,power:1},'snack',k).power,1+f.food)
  found.add(k);total++
 }
 W.scatter(base(day+1))
 assert.deepEqual(W.scatter(src).all,spots.all)
}
eq(found.size,37)
assert(W.scatter(base(5)).winterCap.length>W.scatter(base()).winterCap.length)
assert.notDeepEqual(W.scatter(base()).wild,W.scatter(base(2)).wild)
assert.throws(()=>act({...base(),pos:W.scatter(base()).wild[0],cap:1,bag:[item('rock',5)]},'strike',0),/装不下/)
const substitutes={orchard:'fruit',shoots:'winterShoot',greens184:'wild',fungus:'ear'}
for(const [k,o] of Object.entries(W.crafts)){
 let s=base()
 s.store=Object.entries(o.parts).map(([name,n])=>item(substitutes[name]||name,n))
 s=act(s,'craft184',k);eq(s.t,780+o.mins);eq(s.power,100-o.ep);eq(s.store.length,0)
 if(o.delay){
  assert.throws(()=>act(s,'collect184','0'))
  for(let i=0;i<o.delay;i++)s=act(s,'sleep')
  s=act(W.restore(JSON.parse(JSON.stringify(s))),'collect184','0')
  assert.throws(()=>act(s,'collect184','0'))
 }
 eq(W.count(s.bag,k),o.qty)
 if(o.gain)eq(act({...s,power:0},'eat',k).power,o.gain)
 s.pos=W.xy('town');s.t=600;s.lock=false
 eq(act(s,'sell',k,o.qty).cash,30+o.qty*o.value)
}
s=base();s.bag=[item('fruit',4,3)];s.store=[item('grape',16,2)]
for(let i=0;i<3;i++)s=act(s,'craft184','dryFruit')
eq(W.count(s.store,'grape'),1);eq(W.count(s.bag,'fruit'),4)
assert.throws(()=>act(s,'craft184','dryFruit'),/位置已满/)
assert.throws(()=>act({...s,t:1555},'craft184','fruitWine'))
console.log('PASS',total,'harvest and sales,',found.size,'species,',Object.keys(W.crafts).length,'recipes, dates, migration, expiry, storage, regrowth')
