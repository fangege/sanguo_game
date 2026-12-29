const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const read=file=>fs.readFileSync(path.join(__dirname,'../src/winter',file),'utf8')
const W=Function(read('winter-core.js').replace('export function','function')+';return Winter()')()
const icons=read('inventory.js').split('export function makeChest')[0].replace(/^import .*$/m,'').replace('export function','function')
const {chestKeys,chestStacks}=Function(icons+';return {chestKeys,chestStacks}')()
assert.equal(new Set(chestKeys).size,25)
for(const k of Object.keys(W.items))assert.ok(chestKeys.includes(k),k)
const stacks=(rows,jar=false)=>chestStacks(rows,W.items,jar)
const item=(k,n,exp=0)=>({k,n,exp})
let s=W.fresh()
s.store=[item('veg',6,7),item('veg',10,9),item('rice',6),item('wood',4),item('rot',4)]
s.bag=[item('wild',4,8),item('seed',9)]
assert.deepEqual(stacks(s.store).map(x=>x.n),[6,8,2,6,1,1,1,1,4])
assert.equal(stacks(s.store).length,W.slots(s.store))
assert.equal(stacks(s.bag).length,2)
assert.equal(stacks(s.store,true).length,1)
let [next]=W.act(s,'take','veg',2,false,1)
assert.equal(next.bag[1].exp,9)
assert.equal(next.store[0].n,6)
assert.equal(s.store[1].n,10)
assert.throws(()=>W.act(s,'take','veg',7,false,0),/数量/)
s.bag=[item('rock',10)]
assert.throws(()=>W.act(s,'take','rice'),/布包/)
assert.equal(W.rice(s),6)
s.store=[item('rock',24)]
assert.throws(()=>W.act(s,'put','rock'),/家仓/)
assert.equal(s.bag[0].n,10)
s.bag=[item('rice',4),item('letter',2),item('wood',1)]
s.store=[]
;[s]=W.act(s,'unload','rice')
assert.equal(W.rice(s),6)
assert.equal(W.wood(s),0)
assert.equal(s.bag.length,1)
s.met=true
;[s]=W.act(s,'put','wood')
assert.equal(W.rice(s),4)
assert.equal(s.me.dish,'白米饭')
assert.equal(s.mom.dish,'白米饭')
s.pos=W.xy('city')
assert.throws(()=>W.act(s,'take','rice'),/请先到/)
assert.throws(()=>W.act(s,'jar'),/请先到/)
assert.throws(()=>W.act(s,'unload','rice'),/请先到/)
s.locker=[item('log',24)]
s.bag=[item('egg',1,7)]
assert.throws(()=>W.act(s,'stash','egg'),/寄仓/)
console.log('PASS icons, slots, selected expiry, capacity rollback, jar, cooking, location, locker')
