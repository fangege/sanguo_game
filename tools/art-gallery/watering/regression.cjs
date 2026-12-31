const fs=require('node:fs'), assert=require('node:assert/strict')
const text=fs.readFileSync(process.argv[2],'utf8')
const extract=(start,stop)=>{const a=text.indexOf(start),b=text.indexOf(stop,a);assert(a>0&&b>a);return text.slice(a,b)}
const game=extract('const wheels167=', 'const meshCache192=')
const W=Function(game+';return Winter()')()
function setup(n=36,day=15){
 const s=W.fresh()
 Object.assign(s,{day,met:true,t:360,gift189:true,water189:2})
 s.farm=Array.from({length:n},()=>({wild:'',soil:true,wet:0,crop:'crop0',age:0,days:4}))
 return s
}
const at=(s,t)=>W.act(s,'wait',null,t-s.t)[0]
const cells=s=>s.farm.filter(b=>b.wet===s.day).length
const counts=s=>[s.help189.length,cells(s)]
let s=setup()
for(const [time,plots] of [[365,0],[380,0],[381,1],[386,2],[391,3],[870,3]]){
 s=at(s,time)
 assert.deepEqual(counts(s),[plots,plots*12]);assert.equal(s.water189,2);assert(W.valid189(s))
 s=W.restore(JSON.parse(JSON.stringify(s)))
 console.log(time,counts(s))
}
const after=W.act(s,'sleep','home')[0]
assert.equal(after.day,16);assert.equal(after.farm.filter(b=>b.age===1).length,36)
assert.deepEqual(counts(after),[0,0]);assert.deepEqual(counts(at(after,400)),[3,36])
let four=at(setup(48),450)
assert.deepEqual(counts(four),[3,36]);assert(four.farm.slice(36).every(b=>b.wet===0))
const mixed=setup()
mixed.farm[0].wet=16;mixed.farm[1].age=4;mixed.farm[2].dead=true
delete mixed.farm[3].crop
for(const b of mixed.farm.slice(12,24))b.wet=15
let result=at(mixed,405)
assert.deepEqual(result.help189,[0,24]);assert.deepEqual(result.farm.slice(0,4).map(b=>b.wet),[16,0,0,0]);assert.equal(cells(result),32)
const skipped=at(setup(48),367)
for(const b of skipped.farm.slice(0,12))b.wet=15
assert.deepEqual(at(skipped,393).help189,[12,24,36])
let unplanted=setup();unplanted.farm.forEach(b=>delete b.crop);assert.deepEqual(counts(at(unplanted,410)),[0,0])
const rain=at(setup(36,18),420);assert.deepEqual(counts(rain),[0,0]);assert(rain.farm.every(b=>W.wet189(rain,b)))
const away=setup();away.met=false;assert.deepEqual(counts(at(away,400)),[0,0])
let old=setup();delete old.helpPlots194
old.help189=[0,1,2];old.t=700;old.visit189=15;old.route189=Array.from({length:33},(_,i)=>i+3)
old.farm.slice(0,3).forEach(b=>b.wet=15)
assert(W.valid189(old));const updated=W.restore(old);assert.deepEqual(counts(updated),[3,36]);assert(W.valid189(updated))
assert.deepEqual(counts(at(updated,721)),[3,36])
const manual=setup();manual.farm[17].age=3
assert.deepEqual(at(manual,381).help189,[12])
assert.deepEqual(counts(W.act(setup(),'sleep','home')[0]),[0,0])
assert(W.act(setup(),'sleep','home')[0].farm.every(b=>b.age===1))
assert(!W.valid189({...result,help189:[0,1,2]}))
const round=Function('W','fieldClock189',game+extract(' function round189(s){',' let bucket189')+';return round189')(W,()=>0)
let anim=at(setup(),370)
for(let i=0;i<3;i++)for(let row=0;row<3;row++){
 const a=round({...anim,t:378.98+i*5+row*1.1});assert(a.pour);assert.equal(a.p[0],W.place189(12*i)[0]+.654)
}
console.log("PASS 3 plots, fourth excluded, mixed beds, rain, migration, overnight, in-flight player watering, 9 animation stops")
