const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const W=new Function(code.slice(code.indexOf('const hamlet167='),code.indexOf('function makeYard(T,z,W)'))+';return Winter()')()
const act=(s,...a)=>W.act(s,...a)[0],eq=assert.equal
const at=(pos,t=1456,extra={})=>Object.assign(W.fresh(),{met:true,pos,t,power:0,cash:30,savings:601},extra)
const edge=[1120,845]
let seen=new Map()
for(let x=0;x<=1152;x+=11)for(let y=0;y<=1080;y+=11){
 const pos=[x,y],name=W.wildPlace(pos)
 if(x<200||x>1000||y<180||y>880)assert(name)
 if(name)seen.set(name,pos)
}
for(const k of Object.keys(W.spots)){
 const p=W.xy(k)
 if(W.nodes[k]||k==='tomb'){assert(W.wildPlace(p),k);seen.set(W.wildPlace(p),p)}
 else eq(W.wildPlace(p),'',k)
}
for(let p of [[447,624],[463,630],[880,572]])seen.set(W.wildPlace(p),p)
assert.deepEqual(new Set(seen.keys()),new Set(W.patrolNames))
for(let [name,pos] of seen){
 eq(W.night(at(pos,1439)),'')
 eq(W.night(at(pos,1440)),'bandit')
 const paid=act(at(pos,1456,{cash:100}),'pay')
 eq(paid.cash,0);eq(paid.savings,601)
 const saved=W.restore(JSON.parse(JSON.stringify(paid)))
 for(const [k,p] of seen)eq(W.night({...saved,pos:p}),k===name?'':'bandit')
}
for(const [pos,label] of [[[585,519],'城内'],[[912,697],'鹅湖村内'],[[919,694],'鹅湖'],[[930,590],'家田']])eq(W.night(at(pos)),'',label)
eq(W.wildPlace(edge),'东南荒野')
eq(W.night(at(edge,1456,{embark:{ride:{land:1470}}})),'')
for(let cash of [0,1,30,99,100,101,403]){
 const actual=at(edge,1560,{cash})
 eq(W.night(actual),'bandit')
 assert.throws(()=>act(actual,'daybreak'))
 for(const choice of ['pay','fight']){
  let v=act(actual,choice)
  if(cash<100||choice==='fight'){
   eq(v.rescue.lost,cash);assert.deepEqual(v.pos,W.xy('home'));eq(W.night(v),'rescue')
  }else{
   eq(W.night(v),'');v=act(v,'daybreak')
   assert.deepEqual(v.pos,edge);eq(v.power,0)
  }
  eq(v.savings,601);eq(v.cash,0);eq(v.t,360);eq(v.day,2);eq(v.days.length,1)
 }
}
for(let power of [0,1,28,87,100]){
 for(let k of ['city','inn','field','goose']){
  const v=at(W.xy(k),1559,{power}),a=act(v,'wait',null,15)
  eq(a.t,1560)
  for(let day of [act(a,'daybreak'),act(v,'sleep','none')]){
   eq(day.power,power);assert.deepEqual(day.pos,v.pos);eq(day.cash,30);eq(day.savings,601);eq(day.t,360)
   eq(day.days[0].energy,power);eq(day.day,2);eq(day.days.length,1)
  }
 }
}
let h=act(at(W.xy('home'),1560),'daybreak')
eq(h.t,360);eq(h.day,2);eq(h.power,65);eq(h.rested,true)
assert.throws(()=>act(h,'daybreak'))
eq(act(at(W.xy('home'),1560,{day:14}),'daybreak').end,true)
for(let n of [act(at(edge,1439),'wait',null,60),act(at(edge,1439),'sleep','none')]){
 eq(n.t,1440);eq(W.night(n),'bandit')
}
eq(act(at(W.xy('inn'),1490),'sleep').cash,18)
assert(!code.includes('就近借宿')&&!code.includes('丑时已至')&&!code.includes("panel('late')"))
console.log('PASS',seen.size,'districts, edges, safety, all pairs, savings, old times, dawn, energy and end')
