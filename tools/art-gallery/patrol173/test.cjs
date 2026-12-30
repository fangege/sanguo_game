// node test.cjs <private single-file game>
const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const W=new Function(code.slice(code.indexOf('const hamlet167='),code.indexOf('function makeYard(T,z,W)'))+';return Winter()')()
const act=(s,...a)=>W.act(s,...a)[0],eq=assert.equal
const at=(k,t=1440,extra={})=>Object.assign(W.fresh(),{met:true,pos:W.xy(k),t},extra)
for(const k of ['wood','rock','log','wild','fruit','fish']){
 eq(W.night(at(k,1439)),'')
 eq(act(at(k,1430),'wait',null,60).t,1440)
 eq(W.night(at(k)),'bandit')
 eq(W.night(at(k,1560)),'bandit')
 eq(W.night(act(at(k,1439),'wait',null,1)),'bandit')
 const allnight=act(at(k,1300),'sleep','none')
 eq(allnight.day,1);eq(allnight.t,1440);eq(W.night(allnight),'bandit')
}
for(const k of Object.keys(W.spots)){
 if(!W.nodes[k]&&k!=='tomb')eq(W.night(at(k)),'',k)
}
for(const p of [[923,585],[928,587],[923,592],[919,589],[837,558]])eq(W.night(at('home',1450,{pos:p})),'')
for(const p of [[447,624],[895,579],[752,508]])eq(W.night(at('home',1450,{pos:p})),'bandit')
eq(W.night(at('wood',1441,{embark:{ride:{land:1455}}})),'')
eq(act(at('home',1439),'sleep').day,2)
eq(act(at('inn',1441),'sleep').cash,18)
let walk=at('home',1435)
walk.visits.wood=true
eq(W.night(act(walk,'go','wood')),'bandit')
let cut=at('wood',1438,{pos:W.point('wood',0)})
eq(W.night(act(cut,'strike',0)),'bandit')
console.log('PASS 23:59, midnight, 02:00, refuges, forest work, travel, all-night skip')
const positions=['wood','log','fruit','rock','fish','wild','tomb'].map(k=>W.xy(k)).concat([[447,624],[463,630],[880,572]])
assert.deepEqual(new Set(positions.map(W.wildPlace)),new Set(W.patrolNames))
eq(W.patrolNames.length,10)
for(const hard of [true,false])for(const cash of [0,1,99,100,101,1045]){
 let s=at('wood',1451,{cash,hard,hand:'axe',bag:[{k:'log',n:2,exp:0}],power:26})
 for(const op of ['go','sleep','wait','strike'])assert.throws(()=>act(s,op,'none'),/遭遇/)
 const fight=act(s,'fight'),paid=act(s,'pay')
 eq(W.mustFight(s,'pay'),cash<100)
 if(cash<100){
  eq(paid.rescue.lost,cash);eq(paid.cash,0);eq(paid.day,2);eq(paid.t,360)
  assert.deepEqual(paid.pos,W.xy('home'));assert(!paid.patrols)
  assert.match(paid.log[0],/钱不够/)
 }else{
  eq(paid.cash,0);eq(paid.t,s.t);eq(paid.day,s.day);eq(paid.power,s.power)
  for(const k of ['pos','bag','store','belt','hand'])assert.deepEqual(paid[k],s[k])
  assert.throws(()=>act(paid,'fight'))
  const copy=W.restore(JSON.parse(JSON.stringify(paid)))
  eq(W.night(copy),'')
  copy.pos=W.xy('log');eq(W.night(copy),'bandit')
  copy.pos=W.xy('wood');eq(W.night(copy),'')
  const dawn=act(copy,'sleep','none')
  dawn.t=1440;eq(W.night(dawn),'bandit')
 }
 eq(fight.cash,0);eq(fight.day,2);eq(fight.t,360);eq(fight.power,W.recover(s,349))
 eq(fight.days.length,1);eq(fight.days[0].cash,0)
 eq(fight.rescue.lost,cash);eq(W.night(fight),'rescue')
 assert.deepEqual(fight.pos,W.xy('home'));assert(fight.me);eq(fight.pot,1)
 for(const k of ['bag','belt','hand'])assert.deepEqual(fight[k],s[k])
 assert.throws(()=>act(fight,'fight'));eq(s.cash,cash)
}
console.log('PASS 0/1/99/100/101/1045, hard and normal, direct duel, rescue, return, dawn')
for(const pos of positions){
 const paid=act(at('wood',1440,{pos,cash:111}),'pay')
 for(const p of positions)eq(W.night({...paid,pos:p}),pos===p?'':'bandit')
}
const old=W.restore(at('wood',1440,{passedNight:1}))
eq(W.night(old),'');assert(!old.passedNight)
old.pos=W.xy('rock');eq(W.night(old),'bandit')
const oldSafe=W.restore(at('home',1440,{passedNight:1}))
oldSafe.pos=W.xy('rock');eq(W.night(oldSafe),'bandit')
// Simulate future victory only inside this test. The released game still lacks training.
const win=new Function(code.slice(code.indexOf('const hamlet167='),code.indexOf('function makeYard(T,z,W)')).replace('function winsDuel(s){return false}','function winsDuel(s){return true}')+';return Winter()')()
let hero=win.act(at('wood'),'fight')[0]
eq(hero.cash,30);eq(win.night(hero),'')
hero.pos=W.xy('log');eq(win.night(hero),'bandit')
hero=win.act(hero,'pay')[0]
eq(hero.cash,30);eq(win.night(hero),'')
hero.pos=W.xy('wood');eq(win.night(hero),'')
hero.pos=W.xy('fruit');eq(win.night(hero),'bandit')
console.log('PASS 10 x 10 zones, old saves, simulated victory and multiple passes')
const winter=act(at('wood',1560,{day:14}),'fight')
eq(winter.day,15);assert(winter.end);eq(W.night(winter),'rescue')
delete winter.rescue;eq(W.night(winter),'')
assert.throws(()=>act(at('wood',1439),'pay'))
