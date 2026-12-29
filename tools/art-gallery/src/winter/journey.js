// V1.59.4  Local paths use the same walkability and height as the traveler.
// For long routes, join the existing road graph. Boat edges end at the pier.
export function journey(z,W){
 const {f,roads,sites}=z,D=W.dist
 const dest={city:0,office:2,temple:4,dock:5,east:6,west:7,school:9,peak:10,tomb:14,pier:36,port:37}
 for(const [k,id] of Object.entries(dest))if(k!=='city'&&sites[id])W.spots[k].splice(1,2,...sites[id][1].slice(0,2))
 const good=(x,y,closed)=>{
  if(Math.hypot(x-926,y-576)<1.74||Math.abs(x-923)<2.15&&Math.abs(y-584.95)<1.13)return false
  return f.floor(x,y,closed)!=null&&!f.afloat(x,y)
 }
 function local(a,b,closed){
  let dist=D(a,b),step=dist>35?.68:.31
  if(dist<step)return [a,b]
  let heap=[],seen=new Map()
  function push(t){
   let j=heap.length;heap.push(t)
   while(j){let i=(j-1)>>1;if(heap[i].rank<=t.rank)break;heap[j]=heap[i];j=i}heap[j]=t
  }
  function pop(){
   let t=heap[0],q=heap.pop(),j=0
   if(heap.length){while(2*j+1<heap.length){let i=j*2+1;if(i+1<heap.length&&heap[i+1].rank<heap[i].rank)i++;if(heap[i].rank>=q.rank)break;heap[j]=heap[i];j=i}heap[j]=q}
   return t
  }
  push({p:a,i:0,j:0,cost:0,rank:0})
  for(let l=0;heap.length&&l<18000;l++){
   let t=pop(),key=t.i*10000+t.j
   if(seen.has(key))continue
   seen.set(key,true)
   if(D(t.p,b)<step*1.2){
    let r=good(...b.slice(0,2),closed)?[b]:[]
    for(;t;t=t.prev)r.push(t.p)
    return r.reverse()
   }
   for(let v=-1;v<2;v++)for(let u=-1;u<2;u++){
    let i=t.i+u,j=t.j+v
    if(seen.has(i*10000+j))continue
    let x=a[0]+i*step,y=a[1]+j*step
    if(!good(x,y,closed)||!good((x+t.p[0])/2,(y+t.p[1])/2,closed))continue
    let road=f.track(x,y)!=null||Math.abs(y-589-(x-920)*.404)<.7
    let p=[x,y],cost=t.cost+(road?.77:1)*Math.hypot(u,v)*step
    push({i,j,p,prev:t,cost,rank:cost+1.04*D(p,b)})
   }
  }
  return []
 }
 function plan(s,key){
  let a=s.pos,b=W.xy(key),closed=s.t<360||s.t>=1140,over=false
  let legs=[],from=a,points=[],to=key
  const onEast=x=>x>=826
  let id=dest[key]
  if(id==null&&!onEast(a[0]))id=37
  if(id!=null&&(D(a,b)>47||W.fare(s,key)>0)){
   legs=roads.route(a,id)
   if(!legs.length)return null
   points=local(a,legs[0].a,closed)
   if(!points.length)return null
   for(let l of legs){
    if(l.boat){let d=['pier','port','east','west'].sort((x,y)=>D(W.xy(x),l.a)-D(W.xy(y),l.a))[0];to=d;over=true;break}
    const n=Math.ceil(D(l.a,l.b)/.38)
    for(let i=1;i<=n;i++){
     let p=l.a.map((v,j)=>v+(l.b[j]-v)*i/n)
     if(closed&&f.floor(...p,true)==null&&f.floor(...p,false)!=null)return null
     points.push(p)
    }
   }
   if(!over&&D(points.at(-1),b)>.15){
    let end=local(points.at(-1),b,closed);if(!end.length)return null;points.push(...end)
   }
  }else if(a[0]>867&&['town','inn','manor'].includes(key)){
   let via=W.xy('road'),first=local(a,via,closed),last=local(via,b,closed)
   points=first.length&&last.length?first.concat(last):local(a,b,closed)
  }else points=local(a,b,closed)
  if(!points.length)return null
  let len=0,ps=[]
  for(let p of points){
   let last=ps.at(-1),x=p[0],d=p[1]
   if(last&&D(p,last.p)<.001)continue
   if(last)len+=D(last.p,p)
   ps.push({p:[x,d,f.floor(x,d)??f.base(x,d)+.002],n:len})
  }
  if(len<.05)return over?{at:()=>({p:ps[0].p,yaw:0}),length:0,to,key,over,minutes:0}:null
  function at(t){
   let n=Math.min(len,t*len),i=1
   while(i<ps.length-1&&ps[i].n<n)i++
   let a=ps[i-1],b=ps[i],r=(n-a.n)/(b.n-a.n)
   let c=ps[Math.max(0,i-2)].p,e=ps[Math.min(ps.length-1,i+2)].p
   return {p:a.p.map((v,j)=>v+(b.p[j]-v)*r),yaw:Math.atan2(e[0]-c[0],e[1]-c[1])}
  }
  return {at,length:len,to,key,over,minutes:Math.max(1,Math.round(len*1.06))}
 }
 return {plan,dest}
}
