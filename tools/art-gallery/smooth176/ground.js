 // A 5x5 window of stable 6-unit cells. Keep the four existing GPU batches.
 // New edge cells are built privately. Only publish a complete window.
 const meshes=[ground,stems,leaves,rocks],cells=new Map()
 const side=6,samples=49,maxCells=64
 let season=-1,cx,cz,windowCells=[],pending=[]
 function scratch(cap){
  return {count:0,mx:new Float32Array(16*cap),rgb:new Float32Array(3*cap),
   setMatrixAt(i,m){m.toArray(this.mx,16*i)},setColorAt(i,c){c.toArray(this.rgb,3*i)}}
 }
 function cell(x,d){
  const key=x+','+d
  let o=cells.get(key)
  if(o)cells.delete(key)
  else o={x,d,n:0,seed:(Math.imul(x,73856093)^Math.imul(d,19349663))>>>0,
    parts:[1,3,6,1].map(k=>scratch(k*samples))}
  cells.set(key,o)
  return o
 }
 function grow(tile,limit){
  const [ground,stems,leaves,rocks]=tile.parts,palette=dyes[season]
  const rand=()=>((tile.seed=(Math.imul(tile.seed,1664525)+1013904223)>>>0)/4294967296)
  const end=Math.min(samples,tile.n+limit)
  for(;tile.n<end;tile.n++){
   const X=(tile.x+rand())*side,Z=(tile.d+rand())*side
   if(f.clear166(X,Z)||Math.abs(X-923)<3.1&&Math.abs(Z-586)<2.5||Math.hypot(X-926,Z-576)<2.6||X>927&&X<935&&Z>589&&Z<593)continue
   const y=f.floor(X,Z)
   if(y==null||f.afloat(X,Z))continue
   const small=f.track(X,Z)!=null||Math.abs(Z-589-(X-920)*.404)<.64||X>553&&X<608&&Z>508&&Z<625
   const scale=rand()*.11+.038,height=small?.005:scale,p=T.vec([X,Z,y+.004*unit])
   if(!small&&rand()<.63){
    for(let j=0;j<3;j++)lay(stems,T.vec([X+rand()*.06,Z,y+height*.46*unit]),.012,height,.015,palette[j],.1,rand()*pi,(j-1)*.5)
   }
   if(rand()<.38)lay(rocks,p,scale*2,small?.009:scale*.52,scale,rand()<.5?0x938573:0x786b56,0,rand()*pi)
   if(rand()<.54)lay(ground,p,.04+rand()*.09,.009,.033,small?0x88765b:palette[tile.n%3],.04,rand()*pi)
   if(!small&&Math.hypot(X-923,Z-587)>21&&rand()<.065){
    for(let j=0;j<6;j++)lay(leaves,grid(X+rand()*.28,Z+rand()*.32,.11),.23,.26,.24,[0x4f623b,0x635929,palette[1]][j%3],.2,j,.5)
   }
  }
 }
 function publish(){
  meshes.forEach((mesh,i)=>{
   if(!mesh.instanceColor)mesh.setColorAt(0,col)
   let at=0
   for(const tile of windowCells){
    const p=tile.parts[i],n=Math.min(p.count,mesh.instanceMatrix.count-at)
    if(n===0)continue
    mesh.instanceMatrix.array.set(p.mx.subarray(0,n*16),at*16)
    mesh.instanceColor.array.set(p.rgb.subarray(0,n*3),at*3)
    at+=n
   }
   mesh.count=at
   flush(mesh)
  })
 }
 function fill(x,d,yr){
  const a=Math.floor(x/side),b=Math.floor(d/side),tint=yr!==season
  // A little hysteresis avoids churn when walking along a boundary.
  const change=tint||Math.abs(x-(cx+.5)*side)>side*.55||Math.abs(d-(cz+.5)*side)>side*.55
  if(!change&&!pending.length)return
  const jump=tint||Math.abs(cx-a)>2||Math.abs(cz-b)>2
  if(change){
   if(tint){cells.clear();season=leaf.value=yr}
   cx=a;cz=b;windowCells=[]
   for(let r=0;r<3;r++)for(let i=-r;i<=r;i++)for(let j=-r;j<=r;j++){
    if(Math.max(Math.abs(i),Math.abs(j))===r)windowCells.push(cell(a+i,b+j))
   }
   while(cells.size>maxCells)cells.delete(cells.keys().next().value)
   pending=windowCells.filter(o=>o.n<samples)
  }
  // Normal movement only adds a row or column. Limit work by time and count.
  const until=performance.now()+1.25
  let left=72
  while(pending.length){
   const o=pending[0],n=jump?samples:Math.min(8,samples-o.n,left)
   grow(o,n)
   if(o.n===samples)pending.shift()
   if(!jump&&((left-=n)<=0||performance.now()>=until))break
  }
  if(!pending.length)publish()
 }
