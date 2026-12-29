const assert=require('node:assert/strict')
const W=Function(require('fs').readFileSync(require('path').join(__dirname,'winter-core.js'),'utf8').replace('export function Winter','function Winter')+';return Winter()')()
let s
function act(...a){if(a[0]==='go')s.visits[a[1]]=true; s=W.act(s,...a)[0]}
function day(r,w,at='home'){s=W.fresh();act('meet');act('eat');s.cash=3000;s.store=[{k:'rice',n:r},{k:'wood',n:w}].filter(x=>x.n);s.pos=W.xy(at);act('sleep')}
day(8,4);assert(!s.advice);assert.equal(W.rice(s),6);assert.equal(W.wood(s),3)
day(2,3);assert.match(s.advice,/米/);assert.equal(W.rice(s),0);assert.equal(W.wood(s),2)
day(4,0);assert.match(s.advice,/柴/);assert.equal(W.rice(s),4);s.bag=[{k:'wood',n:1}];act('put','wood');assert.equal(W.rice(s),2);assert.equal(W.wood(s),0);assert.equal(s.first,'wood')
let hot=JSON.stringify(s);act('box');act('go','town');s=JSON.parse(hot);act('box');act('go','manor');act('eat');assert.throws(()=>act('eat'));assert.equal(W.rice(s),2);assert.equal(s.pot,2)
day(4,3,'city');act('meal');act('sleep');assert(!s.advice);assert.equal(W.rice(s),2);assert.equal(W.wood(s),1)
day(4,3);act('go','town');assert.throws(()=>act('tailor'));act('go','city');act('tailor');assert.equal(s.cap,16);act('tailor');assert.throws(()=>act('claim'));act('wait','-',360);act('claim');assert.equal(s.cap,24);act('sleep');act('wait','-',120);act('tailor');act('wait','-',360);act('claim');assert.equal(s.cap,32)
day(4,3);act('go','town');act('gear','hoe');act('gear','pail');act('buy','seed',12);act('go','field');act('plan','0',12);assert.equal(W.count(s.bag,'seed'),12);assert.deepEqual(s.plan,[0,12])
day(0,0);act('rescue','borrow');act('eat');assert.throws(()=>act('rescue','borrow'));act('debt');assert(!s.owe)
day(4,3);act('go','wood');act('gather','wood',4);act('go','rock');act('gather','rock',1);act('go','home');act('put','rock');act('tag','rock');act('sleep');act('loadtag');assert.equal(W.count(s.bag,'rock'),1);assert(!s.tag)
console.log('PASS morning, meals, lodging, tailoring, field plan, relief, loadout')
