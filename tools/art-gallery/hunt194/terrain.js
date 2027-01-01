const check=(v,m)=>{if(!v)throw Error(m)}
s.seed174=2751;s.met=true;s.day=15;s.t=525
let stats=[],visits=[],checkpoints=[],origin=W.fresh()
for(let day=1;day<=112;day++){
 let h={...s,day},r=W.scatter(h)
 const bins=Array(24).fill(0),rare=Array(24).fill(0)
 for(const a of r.window194([576,540],810)){
  const [x,y]=a.p,j=W.region194(x,y)
  check(f.floor(x,y)!=null&&!f.afloat(x,y)&&!f.solid177(x,y,.14),'site '+a.j)
  if(a.k==='cache194')continue
  check(W.current(h,a.k),'season')
  bins[j]++
  if(a.rare)rare[j]++
 }
 check(Math.min(...bins)>0&&Math.min(...rare)>0,"empty sector")
 stats.push([day,bins.reduce((a,b)=>a+b),Math.min(...bins),Math.min(...rare),rare.reduce((a,b)=>a+b)])
 if(day===1)checkpoints=r.sites
}
s.pos=[870,628]
panel('hunt194')
check($('paper').querySelector('#chart194 canvas'),'chart')
close()
for(const [i,p] of checkpoints.entries()){
 if(!p){visits.push('missing '+i);continue}
 s.pos=p
 draw(s,.01)
 const a=W.targets(s,0)
 if(a?.id!=='cache194'||a.j!==i){visits.push('skipped '+i);continue}
 ;[s]=W.act(s,'strike',0)
 check(W.targets(s,0)?.id!=='cache194','dupe')
}
save()
check(read()&&W.count194(read())===W.count194(s),'load')
panel('hunt194')
check($('paper').textContent.includes('采药囊'),'journal')
panel('almanac')
for(let k of W.rare194)detail184(k)
for(const k of [...W.rare194,'cache194'])check(goods184.model(k).length>20,'model')
for(const p of checkpoints)if(p){s.pos=p;draw(s,.01)}
check(!visits.length&&W.count194(s)===24,'sites '+visits);return {days:stats.length,minima:stats[0].map((_,i)=>Math.min(...stats.map(a=>a[i]))),maxima:stats[0].map((_,i)=>Math.max(...stats.map(a=>a[i]))),visits,found:W.count194(s),checkpoints,fromHome:W.scatter(origin).window194([870,628],12).map(a=>a.k)}
