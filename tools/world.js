// Pure data adapter. World units are metres, positive z points south.
function world(d){
 const ok=(v,msg)=>{if(!v)throw Error(msg)},pos=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isInteger)
 ok(d.version==='1.0'&&d.grid.layout==='odd-r','需要 1.0 / odd-r')
 ok(typeof d.id==='string'&&typeof d.name==='string'&&Number.isInteger(d.seed),'需要地图名称、ID 与整数种子')
 ok([d.strategy.cityMP,d.strategy.roadMP].every(n=>Number.isFinite(n)&&n>0),'检查策略费用')
 const {rows,radius:R}=d.grid,A=R*Math.sqrt(3),W=rows[0].length,H=rows.length
 ok(Number.isFinite(R)&&R>=12&&R<=200&&W*H<=12000&&W&&rows.every(r=>typeof r==='string'&&r.length===W),'检查行宽、半径或格数')
 const cells=new Map,sites=new Map,edges=new Set
 const get=p=>cells.get(String(p)),land=c=>c&&c.style!=='water'&&c.mp!=null
 const near=(a,b)=>a&&b&&Math.abs(Math.hypot(a.x-b.x,a.z-b.z)-A)<.01
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){
 let code=rows[j][i],t=d.tiles[code],p=[i,j]
 ok(t&&/^#[\da-f]{6}$/i.test(t.color)&&Number.isFinite(t.height)&&(t.mp===null||Number.isFinite(t.mp)&&t.mp>0)&&['peak','hill','trees','grass','water','farm'].includes(t.style)&&(t.style!=='peak'||t.mp===null),'地形定义错误 '+code+' @ '+p)
 cells.set(String(p),{...t,code,p,x:A*(i+(j%2)/2),z:1.5*j*R,y:t.height})
 }
 for(let {at,height} of d.elevations){ok(pos(at)&&get(at)&&Number.isFinite(height),'高度错误');get(at).y=height}
 function at(x,z){
 let j=Math.round(z/(1.5*R)),min=Infinity,c
 for(let b=j-1;b<=j+1;b++){
 let a=Math.round(x/A-Math.abs(b%2)/2),dist=(x-A*(a+Math.abs(b%2)/2))**2+(z-b*1.5*R)**2
 if(dist<min){c=get([a,b]);min=dist}}
 return c}
 const neighbors=c=>Array.from({length:6},(_,i)=>at(c.x+A*Math.cos(i*Math.PI/3),c.z+A*Math.sin(i*Math.PI/3))).filter(Boolean)
 for(let c of cells.values()){
 c.ring=Array.from({length:6},(_,i)=>{
 let t=(i+.5)*Math.PI/3,x=c.x+R*Math.cos(t),z=c.z+R*Math.sin(t),cs=[c,...neighbors(c).filter(k=>Math.hypot(x-k.x,z-k.z)<R+.01)]
 return [x,cs.find(k=>k.style==='water')?.y??cs.reduce((n,k)=>n+k.y,0)/cs.length,z]})
 c.center=[c.x,c.y,c.z]}
 // Interpolate the same triangle fan used by the renderer.
 function height(x,z){
 const c=at(x,z);if(!c)return 0
 let dx=x-c.x,dz=z-c.z,i=(Math.floor(Math.atan2(dz,dx)*3/Math.PI-.5)+6)%6,a=c.ring[i],b=c.ring[(i+1)%6]
 let det=R*R*Math.sqrt(3)/2
 return c.y+((dx*(b[2]-c.z)-dz*(b[0]-c.x))*(a[1]-c.y)+((a[0]-c.x)*dz-(a[2]-c.z)*dx)*(b[1]-c.y))/det}
 for(let s of d.sites){
 let c=get(s.at);ok(pos(s.at)&&land(c)&&!c.site&&s.id&&!sites.has(s.id)&&['point','city','gate','port'].includes(s.type),'地点重复或不可用 '+s.id)
 c.site=s;sites.set(s.id,c)}
 function reach(start,blocked=[]){
 let set=new Set([start])
 for(let c of set)for(let n of neighbors(c))if(land(n)&&!blocked.includes(n))set.add(n)
 return set}
 for(let [id,f] of Object.entries(d.strategy.owners))ok(sites.has(id)&&/^#[0-9a-f]{6}$/i.test(d.strategy.factions[f]),'归属引用错误 '+id)
 for(let c of sites.values())if(c.site.type==='port'){
 let s=c.site
 ok(s.berths.length&&s.berths.every(p=>pos(p)&&get(p)?.style==='water'&&near(c,get(p))),s.name+' 泊位须紧邻水格')
 if(s.city)ok(sites.get(s.city)?.site.type==='city'&&reach(c).has(sites.get(s.city)),s.name+' 主城不可达')}
 for(let road of d.roads)road.forEach((p,i)=>{
 let a=get(p),b=get(road[i-1]);ok(pos(p)&&land(a)&&(!i||near(a,b)),'道路断开或越界 '+p)
 if(i){edges.add(a.p+'|'+b.p);edges.add(b.p+'|'+a.p)}})
 function cost(a,b){return !near(a,b)||!land(a)||!land(b)?Infinity:b.site?.type==='city'?d.strategy.cityMP:edges.has(a.p+'|'+b.p)?d.strategy.roadMP:b.mp}
 const w=d.walk
 ok(land(get(w.spawn))&&[w.speed,w.eye,w.boatSpeed].every(n=>Number.isFinite(n)&&n>0)&&Number.isFinite(w.yaw),'检查出生点与漫游参数')
 for(let f of w.ferries){
 let [a,b]=f.ports.map(id=>sites.get(id));ok(a?.site.type==='port'&&b?.site.type==='port'&&a!==b,'渡口引用错误')
 let path=[a.site.berths[0],...f.via,b.site.berths[0]].map(get)
 ok(path.every((c,i)=>c?.style==='water'&&(!i||near(c,path[i-1]))),'航线必须沿相邻水格')}
 return {d,R,A,W,H,cells,get,at,height,land,sites,neighbors,cost,reach}
}
if(typeof module!=='undefined')module.exports=world
