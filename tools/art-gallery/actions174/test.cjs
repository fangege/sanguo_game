// node test.cjs <private HTML>
const fs=require('node:fs'),assert=require('node:assert/strict')
const src=fs.readFileSync(process.argv[2],'utf8')
const W=new Function(src.slice(src.indexOf('const hamlet167='),src.indexOf('function makeYard(T,z,W)'))+';return Winter()')()
const act=(s,...a)=>W.act(s,...a)[0]
const fresh=x=>Object.assign(W.fresh(),{seed174:174,met:true,tool:{hoe:true,pail:true}},x)
let s=fresh({hand:'hoe',pos:W.point('field',0)})
const furrows=new Set()
for(let i=0;i<4;i++){
 const a=W.targets(s)
 assert.equal(a.id,'field')
 furrows.add(a.p[0])
 const t=act(s,'strike',0)
 assert.equal(t.t-s.t,15)
 assert.equal(t.plants[0],3-i)
 s=t
}
assert.equal(furrows.size,4)
s.hand='pail'
let n=act(s,'strike',0)
assert.equal(n.watered[0],s.day)
assert.equal(n.t-s.t,5)
assert.notEqual(W.targets(n)?.j,0)
for(const [k,hand,cost] of [['wood','axe',15],['wood','knife',25],['rock','pick',20],['brush','knife',5]]){
 const s=fresh({hand,pos:W.point(k,0)}),t=act(s,'strike',0)
 assert.equal(t.t-s.t,cost);assert.equal(t.hand,hand);assert(W.spent(t,k,0))
}
let old=fresh();delete old.seed174;W.restore(old);assert(Number.isInteger(old.seed174))
for(const k of ['wild','fruit']){
 let s=fresh({hand:'axe'})
 for(let i=0;i<28;i++){
  const a=fresh({seed174:i}),b=W.restore(JSON.parse(JSON.stringify(a)))
  for(let j=0;j<W.nodes[k][0];j++){
   const p=W.point(k,j,a)
   assert.deepEqual(p,W.point(k,j,b))
   assert.notDeepEqual(p,W.point(k,j,{...b,day:2}))
   assert.notDeepEqual(p,W.point(k,j,{...a,seed174:i+1}))
   assert(W.dist(p,W.plots[k][j])>.01)
  }
 }
 s.pos=W.point(k,2,s)
 let t=act(s,'strike',0)
 assert.equal(t.hand,'axe');assert.equal(W.count(t.bag,k),k==='fruit'?3:2)
 t.pos=W.xy('home')
 for(let i=0;i<(k==='fruit'?2:1);i++){
  assert(W.spent(t,k,2));t=act(t,'sleep')
 }
 assert(!W.spent(t,k,2));assert.notDeepEqual(s.pos,W.point(k,2,t))
}
console.log('PASS four distinct furrows, watering, tool costs, 784 save/day/seed checks, cooldowns')
