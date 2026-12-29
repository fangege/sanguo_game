// Run against the built standalone or the uncompressed JS entry.
const fs=require('node:fs'),assert=require('node:assert/strict')
const code=fs.readFileSync(process.argv[2],'utf8')
const W=new Function('room167','trade167','hamlet167',code.slice(code.indexOf('function Winter(){'),code.indexOf('function makeYard(T,z,W)'))+';return Winter()')(()=>null,[],{})
const act=(s,...a)=>W.act(s,...a)[0],seed=(x={})=>Object.assign(W.fresh(),x),eq=assert.equal
function row(k,n){return {k,n,exp:0}}
for(const [id,hand,res,n] of [['wood','axe','wood',1],['wood','knife','wood',1],['rock','pick','rock',1],['fish','rod','fish',1],['log','saw','log',2],['wild','palm','wild',2],['fruit','palm','fruit',3],['field','hoe'],['home','pail']]){
 let s=seed({pos:id==='home'?[921,587.67]:W.xy(id),hand,tool:{hoe:true,pail:true,saw:true}})
 let a=act(s,'strike',0)
 if(res)eq(W.count(a.bag,res),n)
 else if(hand==='hoe')eq(a.plants.reduce((a,b)=>a+b),11)
 else eq(a.story.water,1)
 if(hand==='axe'){
  a.hand='saw';a=act(a,'strike',0);eq(W.count(a.bag,'log'),1)
  assert.throws(()=>act(a,'strike',0))
 }
}
let s=seed({hand:'pick',pos:W.xy('wood')})
assert.throws(()=>act(s,'strike',1));eq(s.power,100)
s.hand='axe';s.cap=0;assert.throws(()=>act(s,'strike',1),/布包/);eq(s.t,780)
s.cap=10;s.power=1;assert.throws(()=>act(s,'strike',0),/精力/)
s=act(s,'strike',0,1,true);eq(s.over,true);eq(s.power,0);assert.throws(()=>act(s,'strike',0,1,true))
let old=seed({me:{place:'饭盒',dish:'鸡蛋饭',at:780},took:{rock:[3]}})
for(let k of ['lunch','used','hand','belt','meals','made','lastMeal'])delete old[k]
old=W.restore(old);eq(old.lunch.length,1);eq(old.me,null);eq(W.spent(old,'rock',3),true)
eq(act(old,'eat','0').power,120)
console.log('PASS 8 slots, 9 targets, saw, wrong tools, capacity, overdraft, old box & nodes')
s=act(W.fresh(),'meet');eq(s.me.dish,'白米饭');eq(W.rice(s),2)
s=act(s,'box');eq(s.lunch.length,1);eq(s.t,810)
s=act(s,'cook');eq(W.rice(s),1);eq(s.pot,2)
assert.throws(()=>act(s,'box'),/已满/)
s=act(s,'eat');eq(s.power,120);eq(s.both,true);eq(s.t,840)
s.pos=W.xy('rock');s.hand='pick';s=act(s,'strike',0);eq(s.power,113)
s=act(s,'wait',null,219);assert.throws(()=>act(s,'eat','0'),/下一餐/)
s=act(s,'wait');s=act(s,'eat','0');eq(s.power,120);eq(s.meals,2)
s.pos=W.xy('inn');assert.throws(()=>act(s,'meal'),/两顿/)
for(const [k,v] of [['rice',20],['veg',26],['egg',32],['fish',28]]){
 let a=seed({power:40,recipe:k})
 a.store.push(row('egg',2),row('fish',1))
 a=act(act(a,'meet'),'eat');eq(a.power,40+v)
 if(k==='fish'){eq(W.cost(a,7,'rock'),6);eq(W.cost(a,7,'clear'),7)}
 if(k==='veg'||k==='fish'){eq(W.buff(a),k);eq(W.buff(act(a,'wait',null,240)),'')}
}
s=seed({power:55,bag:[row('fruit',6)],t:840});eq(W.cost(s,10),12)
s.t=1200;eq(W.cost(s,10),15)
for(let i=0;i<4;i++)s=act(s,'snack')
eq(s.power,75);eq(W.cost(s,10),15);assert.throws(()=>act(s,'snack'))
s.pos=W.xy('town');s=act(s,'meal');eq(W.cost(s,10),10);eq(s.power,95);eq(s.cash,18)
console.log('PASS meals, interval boundaries, recipe gains, timed buffs, hunger and snacks')
s=seed({store:[row('rice',1),row('wood',1)],met:true})
eq(W.lone(s),true);eq(act(s,'cook','me').mom,undefined);eq(act(s,'cook','mom').me,undefined)
s.store.push(row('wild',2));s=act(act(s,'meet'),'eat');eq(s.power,112);eq(act(s,'sleep').power,90)
for(let [n,e] of [[420,100],[419,85],[300,85],[299,65],[180,65],[179,50],[0,40]])eq(W.recover(seed({ate:true}),n),e)
s=seed({met:true,store:[]})
for(let i=1;i<=3;i++){s=act(s,'sleep');eq(s.power,i===1?75:60);eq(s.momMiss,i)}
eq(s.owe,true);eq(s.mom.dish,'邻里饭');s=act(s,'sleep');eq(s.momMiss,0)
s=seed({cash:90});s.store.push(row('log',2))
s=act(s,'upgradeBox');eq(s.boxCap,2);eq(s.cash,30)
s=act(act(act(act(s,'meet'),'box'),'cook'),'box')
eq(s.lunch.length,2);s=act(s,'sleep');eq(s.lunch.length,0);eq(s.power,75)
eq(act(seed({ate:true,over:true,t:1380}),'sleep').power,90)
eq(act(seed({missed:3,over:true}),'sleep','none').power,25)
for(let day=1;day<=14;day++)s=act(seed({day}),'sleep')
eq(s.end,true)
console.log('PASS scarce rice, 2-tier box, expiry, sleep bands, aid and season end')
