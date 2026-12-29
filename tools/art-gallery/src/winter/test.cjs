const assert=require('node:assert/strict'),fs=require('fs')
const W=Function(fs.readFileSync(require('node:path').join(__dirname,'winter-core.js'),'utf8').replace('export function Winter','function Winter')+';return Winter()')()
let s
function act(...a){if(a[0]==='go')s.visits[a[1]]=true; s=W.act(s,...a)[0]}
function go(k){act('go',k)}
function init(hard=false,veg=false){s=W.fresh(hard);act('meet',veg?'veg':null);act('eat');act('chest')}
for(const mode of ['standard','hard','basic','rice','ricehard']){
 init(mode.includes('hard'),!mode.startsWith('rice'));act('lock')
 for(let i=0;i<7;i++){
 let [w,r,f,sw,j,days,gear]=[[5,2,2,4,0,4],[5,3,1,2,1,0],[6,0,2,4,0,4],[4,4,0,1,2,0,'hoe'],[5,2,2,2,0,6],[5,2,1,3,3,0,'pail'],[5,2,2,2,0,0,'seed']][i]
 if(i)act('eat')
 for(let [k,n] of Object.entries({wood:w,rock:r,fruit:f}))if(n){go(k);act('gather',k,n)}
 go('home');act('put','wood',w-sw)
 if(!mode.startsWith('rice'))act('recipe','veg')
 act('sleep');s=JSON.parse(JSON.stringify(s));act('jar');act('eat')
 go('town');act('lock');act('lock');act('bulk');go('manor');if(!i)act('deed')
 act('job',String(mode==='basic'?0:j));assert.throws(()=>act('job','0'))
 go('town');if(days)act('basket',mode.startsWith('rice')?'rice':'veg',days)
 if(gear)gear==='seed'?act('buy','seed',12):act('gear',gear)
 go('home');act('unload','all');act('sleep')
 }
 console.log(mode,s.cash,W.rice(s),W.wood(s),s.days.length);assert.equal(s.cash,({standard:280,hard:114,basic:232,rice:364,ricehard:198})[mode]);if(!mode.startsWith('rice'))assert.equal(W.count(s.store,'veg'),4);assert.equal(s.days.length,14);assert(s.days.every(d=>d.food&&d.mom));assert.equal(W.rice(s),4);assert.equal(W.wood(s),5);assert.equal(Object.keys(s.goals).length,8)
}
init();s.store=[];act('sleep','none');assert.equal(s.power,40);act('rescue','twig');act('rescue','scribe');go('wild');act('gather','wild');go('home');act('put','wild',2);act('eat');assert(s.thin)
init();s.store=[{k:'rice',n:4},{k:'wood',n:3}];s.cash=100;go('inn');act('sleep');act('meal');act('sleep');assert.equal(W.rice(s),2);assert.equal(W.wood(s),1);assert(!s.advice);assert.equal(s.cash,64)
init();go('wood');act('gather','wood',6);go('rock');act('gather','rock',4);go('fruit');let a=JSON.stringify(s);assert.throws(()=>act('gather','fruit'));assert.equal(a,JSON.stringify(s))
init();let x=JSON.parse(JSON.stringify(s));s=x;assert.throws(()=>act('eat'));act('sleep');assert(s.advice);assert.equal(W.rice(s),0)
s=W.fresh();act('sleep','none');assert.equal(s.power,25);console.log('PASS')
