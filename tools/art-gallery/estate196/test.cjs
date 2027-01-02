const fs=require('node:fs'),assert=require('node:assert/strict')
const t=fs.readFileSync(process.argv[2],'utf8')
const W=Function(t.slice(t.indexOf('const wheels167='),t.indexOf('const meshCache192='))+';return Winter()')()
let s=W.fresh(),calls=0
const at=id=>s.pos=typeof id==='string'?W.xy(id):id.slice()
const act=(op,k,n)=>{let [x,m]=W.act(s,op,k,n);s=W.restore(JSON.parse(JSON.stringify(x)));calls++;assert.ok(W.valid196(s)&&W.valid189(s)&&W.valid192(s),op+' '+k);return m}
const step=i=>assert.equal(W.step196(s),i)
const main=k=>act('estate196',k)
const fail=k=>{let old=JSON.stringify(s);assert.throws(()=>main(k));assert.equal(JSON.stringify(s),old)}
const night=()=>{at('home');act('sleep','long')}
console.log(W.mill196.title,W.fodder196,W.west196)
step(0);act('meet');step(1);act('chest');fail('thin');fail('mould');main('full');step(3)
at('manor');act('deed');main('book');at('road');main('stub');step(6)
fail('double');at(W.mill196.stop);s.t=1080;fail('double');s.t=600;fail('three');fail('single')
s.size=W.slots(s.store);fail('double');s.size=24;main('double');fail('double')
at('home');s.store.push({k:'log',n:10,exp:0},{k:'rock',n:2,exp:0});act('repair');step(8)
let before=structuredClone(s)
for(let k of ['rice','seed','half']){
 s=structuredClone(before);main(k);assert.equal(W.count(s.store,'grain'),k==='rice'?0:k==='seed'?6:3);fail(k)
}
step(9);s.cash=300;act('coins','in',60);act('coins','out',60);step(10);main('sign');at('manor');main('ask');step(12)
function farm(j){
 const crop=W.cropList[W.season(s.day)*5]
 const aim=(tool,palm,id)=>{
  let [x,y]=W.place189(j);at([x,y-.47]);s.hand=tool;s.palm=palm
  let a=W.targets(s,0)
  assert.equal(a?.id,id,JSON.stringify(a));assert.equal(a.j,j)
  return act('strike',0)
 }
 aim('hoe',null,'field')
 if(!W.count(s.bag,crop.seed))s.bag.push({k:crop.seed,n:2,exp:0})
 aim('hoe',crop.seed,'sow189')
 for(let n=0;n<=crop.days&&!W.ready189(s.farm[j]);n++){
  if(j>=36&&!W.wet189(s,s.farm[j])){
   at([W.water196[0],W.water196[1]-.46]);s.hand='pail';delete s.palm
   assert.equal(W.targets(s,0)?.id,'fill189');act('strike',0)
   aim('pail',null,'water')
  }
  night()
 }
 assert(W.ready189(s.farm[j]),JSON.stringify(s.farm[j]))
 console.log('harvest',j,aim('knife',null,'reap189'))
}
farm(0);step(13);at('home');act('extend');main('pen');fail('pen');main('pig');fail('pig');fail('sell');step(15)
s.store.push({k:'veg',n:8,exp:0})
for(let j=0;j<5;j++){if(j)night();main('feed_veg');fail('feed_rice')}
main('sell');fail('sell');step(16);fail('redeem');at('manor');s.cash=299;fail('redeem');s.cash=300;main('redeem');fail('redeem')
assert.equal(s.cash,0);assert.equal(s.farm.length,48);step(17);fail('close')
night();while(W.season(s.day)===3)night()
farm(36);step(18);at('home');main('close');fail('close');step(19)
let corrupt=structuredClone(s);corrupt.estate196.west=false;assert(!W.valid189(corrupt));assert(!W.valid196(corrupt))
s=W.fresh();Object.assign(s,{met:true,read:true,deed:true,roof:true,size:48,savings:78,bonus189:{crop15:0}})
delete s.estate196;s=W.restore(s);step(2);main('full');step(4);assert(s.estate196.saved&&s.estate196.picked)
while(W.skyDay(s.day)===2)night()
s.farm=Array.from({length:48},()=>({wild:'',soil:true,wet:0,crop:'crop15',age:0,days:7}));Object.assign(s.estate196,{west:true,asked:true,sales:1,pen:true})
s.t=360;s.visit189=-1;delete s.route189;act('wait',null,40)
assert.deepEqual(s.help189,[0,12,24]);assert.equal(s.farm.filter(c=>c.wet===s.day).length,36)
console.log('PASS',calls,'actions, old save, replay, four plots, 36 watered cells')
