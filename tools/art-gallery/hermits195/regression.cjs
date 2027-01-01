const fs=require('node:fs'),assert=require('node:assert/strict')
function load(f){
 const t=fs.readFileSync(f,'utf8')
 return Function(t.slice(t.indexOf('const wheels167='),t.indexOf('const meshCache192='))+';return Winter()')()
}
const prev=load(process.argv[2]),W=load(process.argv[3])
let s=prev.fresh()
Object.assign(s,{met:true,t:690,day:19,found194:{3:2,13:5},seed174:29134,cash:0})
const old=JSON.parse(JSON.stringify(s))
s=W.restore(old)
assert(W.valid195(s))
assert.deepEqual(s.found194,{3:2,13:5})
assert.equal(W.count194(s),2)
assert(!W.valid195({...s,tales195:{0:{paid:true}}}))
assert(!W.valid195({...s,tales195:{4:{met:true}}}))
for(const [i,q] of W.tales195.entries()){
 const act=k=>W.act(s,'find195',i+'/'+k)[0]
 assert.throws(()=>act('talk'),/走到/)
 s.pos=q.sites[2]
 assert.throws(()=>act('seal/'+q.runes),/暗记/)
 s.pos=q.sites[1];s=act('paper')
 assert.throws(()=>act('paper'),/查看过/)
 s.bag=[{k:'rock',n:50}]
 assert.throws(()=>act('shelf'),/布包装不下/)
 assert.ok(!W.state195(s,i).shelf)
 s.bag=[];s=act('shelf')
 assert.equal(W.count(s.bag,'rice'),2)
 s.pos=q.sites[2]
 assert.throws(()=>act('seal/松松松'),/纹丝不动/)
 s=act('seal/'+q.runes)
 assert.throws(()=>act('seal/'+q.runes),/查看过/)
 s=W.restore(JSON.parse(JSON.stringify(s)))
 assert(W.valid195(s))
 s=act('vein')
 assert.equal(W.count(s.bag,q.loot),1)
 s.pos=q.sites[0]
 s=act('talk');s=act('talk')
 assert.equal(s.cash,(i+1)*60)
 assert(W.done195(s,i))
 assert(W.valid195(s))
}
assert.equal(W.bonus195(s,'winterCap'),1)
assert.equal(W.bonus195(s,'crystal194'),1)
assert.equal(W.bonus195(s,'fruit'),0)
assert.equal(W.recover(s,300),100)
assert.equal(W.recover(s,299),65)
assert.equal(W.recover(prev.fresh(),300),85)
console.log('PASS 1.94.0 migration, journal persistence, reward caps, full bag, wrong lock, early exploration and perks')
