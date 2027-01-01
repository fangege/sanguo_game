const assert=(x,m)=>{if(!x)throw Error(m)}
s.seed174=2751;s.met=true;s.t=630;s.day=15;s.pos=W.xy('home')
const files=[],all=[],route=[]
for(const [i,q] of W.tales195.entries()){
 const [elder,hut,cave]=q.sites
 for(const [a,b] of [[W.xy(q.base),elder],[elder,hut],[hut,cave],[cave,elder]]){
  const u=routes.plan({...s,pos:a},'wild',b)
  route.push(u?.length)
  assert(u&&W.dist(u.at(1).p,b)<.72,'route '+[i,a,b])
 }
 s.pos=elder;land();close();use()
 assert(view==='elder195','host '+i)
 doIt(':vow195 '+i)
 assert(s.tales195[i].met,'accept')
 for(const j of [1,2]){
  s.pos=q.sites[j];land();close();pins();draw(s,.01);use()
  assert(room195,'enter '+i+j)
  const {a,act}=room195
  if(!i)files.push(z.render.domElement.toDataURL('image/jpeg',.84))
  for(let n=0;n<45;n++)a.step(0,-.055)
  const side=Math.sign(a.points[0].x)
  for(let n=0;n<45;n++)a.step(-side*.056,0)
  assert(a.focus()?.kind===(j===1?'shelf':'vein'),'stash')
  act('use')
  assert(W.state195(s,i)[a.focus().kind],'loot')
  for(let n=0;n<47;n++)a.step(side*.055,0)
  for(let n=0;n<36;n++)a.step(0,-.05)
  for(let n=0;n<33;n++)a.step(side*.05,0)
  assert(a.focus()?.kind===(j===1?'paper':'seal'),'target '+JSON.stringify(a.player))
  act('use')
  if(j===2){
   for(const c of '松松松')act(c)
   assert(!W.state195(s,i).seal,'bad runes')
   for(const c of q.runes)act(c)
  }
  assert(W.state195(s,i)[j===1?'paper':'seal'],'objective')
  act('out')
  s=W.restore(read());assert(!room195&&W.dist(s.pos,q.sites[j])<.05,'save')
  all.push([i,j])
 }
 s.pos=elder;land();close();use()
 let cash=s.cash
 doIt(':vow195 '+i)
 assert(W.done195(s,i)&&s.cash===cash+60,'reward')
 doIt(':vow195 '+i)
 assert(s.cash===cash+60,'dupe')
}
panel('tales195')
assert($('paper').textContent.includes('3 / 3'),'journal')
return {all,route,files}
