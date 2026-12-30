const fs=require('node:fs'),assert=require('node:assert/strict')
const src=fs.readFileSync(process.argv[2],'utf8')
const W=new Function(src.slice(src.indexOf('const hamlet167='),src.indexOf('function makeYard(T,z,W)'))+';return Winter()')()
const act=(s,...a)=>W.act(s,...a)[0],funds=(s,c,d)=>assert.deepEqual([s.cash,s.savings],[c,d])
const old=W.fresh();delete old.savings;funds(W.restore(old),30,0)
const home={...old,cash:2088}
const saved=act(home,'coins','in',2088)
funds(saved,0,2088);funds(home,2088,0)
assert.deepEqual(saved.bag,home.bag);assert.deepEqual(saved.store,home.store)
assert.equal(saved.t,home.t);assert.equal(saved.power,home.power)
funds(W.restore(JSON.parse(JSON.stringify(saved))),0,2088)
for(const n of [-1,0,1.5,Infinity,NaN,Number.MAX_SAFE_INTEGER+1,2089]){
 assert.throws(()=>act(saved,'coins','out',n))
}
assert.throws(()=>act(saved,'coins','in',1))
assert.throws(()=>act(saved,'coins','bogus',3))
assert.throws(()=>act(saved,'wait',null,1000))
const town={...saved,pos:W.xy('town')}
assert.throws(()=>act(town,'coins','out',10),/竹溪老宅/)
assert.throws(()=>act(town,'buy','rice',1),/钱不够/)
funds(act({...town,bag:[{k:'fruit',n:3,exp:2}]},'bulk'),12,2088)
let day=act(saved,'sleep')
funds(day,0,2088);assert.equal(day.days[0].savings,2088)
for(const c of [0,1,99,100,101,2088]){
 let s={...(c?act(saved,'coins','out',c):saved),pos:W.xy('wood'),t:1441}
 assert.throws(()=>act(s,'coins','in',1))
 for(const op of ['pay','fight']){
  const t=act(s,op)
  funds(t,0,2088-c)
  if(op==='pay'&&c>=100){
   assert.equal(t.day,s.day);assert.equal(W.night(t),'')
  }else{
   assert.equal(t.day,s.day+1);assert.equal(t.rescue.lost,c)
   assert.deepEqual(t.pos,W.xy('home'));assert.equal(t.days[0].savings,2088-c)
  }
 }
}
const full={...home,bag:[{k:'wood',n:10,exp:0}],store:[{k:'wood',n:24,exp:0}]}
funds(act(full,'coins','in',1500),588,1500)
console.log('PASS old saves, capacity, 2,088 coins, invalid amounts, trading, sleep, 12 robbery outcomes')
