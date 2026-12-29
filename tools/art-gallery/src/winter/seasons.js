// V1.59.1  Ground cover, foliage palette, weather and wind
export function seasons(T,z,W){
 const {group,f}=z,sky=(()=>{let a=group;while(a.parent)a=a.parent;return a})(), sl=new T.obj(), col=new T.color(),pi=Math.PI
 let timer=0,seed=483,rand=()=>((seed=seed*16807%2147483647)/2147483647)
 const unit=.082,grid=(x,d,h=0)=>T.vec([x,d,(f.floor(x,d)??f.base(x,d))+unit*h])
 let dyes=[[0x73934b,0xa0b460,0xffcfbe],[0x3c7037,0x76993e,0xdcd056],[0xb07a2e,0xbd4830,0xf7bf53],[0xa48d63,0xb6a478,0xd7c99e]]
 const leaf={value:3},wet={value:0},sun={value:0},wind={value:0}
 let done=new WeakSet()
 function recolor(){
  sky.traverse(o=>{
   if(!o.isMesh||o.isSkinnedMesh||o.userData.noDye)return
   for(let mat of [].concat(o.material||[])){
    if(done.has(mat)||mat.isShaderMaterial||mat.isMeshBasicMaterial||mat.transparent)continue
    done.add(mat)
    let fn=mat.onBeforeCompile,old=mat.customProgramCacheKey()
    mat.customProgramCacheKey=()=>old+'zhuxi595'
    mat.onBeforeCompile=function(sh,r){
     fn.call(this,sh,r)
     Object.assign(sh.uniforms,{zxSeason:leaf,zxWet:wet,zxSun:sun,zxWind:wind})
     sh.fragmentShader='uniform float zxSeason,zxWet,zxSun,zxWind;\n'+sh.fragmentShader.replace('#include <opaque_fragment>',`
     vec3 garden=diffuseColor.rgb;
     float greenness=smoothstep(.001,.043,garden.g-max(garden.r*.98,garden.b*1.08));
     vec3 straw=mix(vec3(.99,.95,.65),vec3(.60,.84,.70),step(.5,zxSeason));
     if(zxSeason>1.5)straw=mix(vec3(1.22,.64,.25),vec3(1.06,.86,.59),step(2.5,zxSeason));
     outgoingLight=mix(outgoingLight,straw*(dot(outgoingLight,vec3(.24,.62,.14))+.004),greenness*(zxSeason>2.5?.84:.64));
     outgoingLight*=mix(vec3(1.),vec3(1.1,.88,.75),zxSun*.72);
     outgoingLight*=1.-zxWet*.13;
     ${mat.name==='Loam'?`float wx=texture2D(grain,vSite.xz*1.8).g;
     outgoingLight*=.86+.24*wx;
     if(zxSeason>2.5){outgoingLight=mix(outgoingLight,vec3(.52,.56,.59),smoothstep(.56,.93,wx)*greenness*zxWet*.45);}
     `:''}
     #include <opaque_fragment>`)
    }
    mat.needsUpdate=true
   }
  })
 }
 recolor()
 const box=new T.box, poly=new T.rock(.5),round=new T.sphere(.5,7,5)
 function batch(g,n,lit=true,alpha=1){
  let mat=lit?new T.mat:new T.basic
  if(alpha<1){mat.transparent=true;mat.opacity=alpha;mat.depthWrite=false}
  let m=new T.inst(g,mat,n);m.frustumCulled=false;m.receiveShadow=lit;m.count=0;m.userData.noDye=true;group.add(m)
  return m
 }
 const lay=(m,p,w,h,d,c,a=0,b=0,e=0)=>{
  sl.position.copy(p);sl.rotation.set(a,b,e);sl.scale.set(w*unit,h*unit,d*unit);sl.updateMatrix()
  m.setMatrixAt(m.count,sl.matrix);m.setColorAt(m.count++,col.setHex(c))
 }
 function flush(m){m.instanceMatrix.needsUpdate=true;if(m.instanceColor)m.instanceColor.needsUpdate=true}
 let ground=batch(poly,2400),stems=batch(box,1900),leaves=batch(poly,1200),rocks=batch(poly,640)
 let center=[0,0],season=-1
 function fill(x,d){
  center=[x,d];seed=101+Math.floor(x)*19+Math.floor(d)*31
  let palette=dyes[season];ground.count=stems.count=leaves.count=rocks.count=0
  for(let i=0;i<1150;i++){
   let X=x+(rand()-.5)*29,Z=d+(rand()-.5)*29
   if(f.floor(X,Z)==null||f.afloat(X,Z)||Math.abs(X-923)<3.1&&Math.abs(Z-586)<2.5||Math.hypot(X-926,Z-576)<2.6||X>927&&X<935&&Z>589&&Z<593)continue
   let path=f.track(X,Z)!=null||Math.abs(Z-589-(X-920)*.404)<.64,small=path||X>553&&X<608&&Z>508&&Z<625
   let scale=rand()*.11+.038,height=small?.005:scale
   let p=grid(X,Z,.004)
   if(!small&&rand()<.63){
    for(let j=0;j<3&&stems.count<1898;j++)lay(stems,grid(X+rand()*.06,Z,height*.46),.012,height,.015,palette[j],.1,rand()*pi,(j-1)*.5)
   }
   if(rand()<.38&&rocks.count<640)lay(rocks,p,scale*2,small?.009:scale*.52,scale,rand()<.5?0x938573:0x786b56,0,rand()*pi)
   if(rand()<.54)lay(ground,p,.04+rand()*.09,.009,.033,small?0x88765b:palette[i%3],.04,rand()*pi)
   if(W.dist([X,Z],[923,587])>21&&!small&&leaves.count<1194&&rand()<.065){
    for(let j=0;j<6;j++)lay(leaves,grid(X+rand()*.28,Z+rand()*.32,.11),.23,.26,.24,[0x4f623b,0x635929,palette[1]][j%3],.2,j,.5)
   }
  }
  for(let m of [ground,stems,leaves,rocks])flush(m)
 }
 const air=batch(poly,145,false,.66),mist=batch(round,46,false,.18),rain=batch(box,240,false,.46),water=batch(round,46,false,.44)
 const bits=Array.from({length:240},()=>[rand(),rand(),rand(),rand()])
 let weather=-1,nearby=0
 function tick(s,dt){
  timer+=dt;wind.value=timer
  const [x,d]=s.pos,yr=s.tint??3,climate=s.sky??([0,1,0,2,0,1,3,0,1,2,0,3,1,0][(s.day-1)%14])
  if(climate!==weather){weather=climate;z.weather([0,1,2,1][weather]);wet.value=weather===2?1:weather===3?.82:0}
  if(yr!==season||Math.hypot(center[0]-x,center[1]-d)>6){season=leaf.value=yr;fill(x,d)}
  sun.value=Math.max(0,1-Math.min(Math.abs(s.t-420),Math.abs(s.t-1020))/102)
  let t=timer,v=bits,night=s.t>1080||s.t<340
  if((nearby+=dt)>5){nearby=0;recolor()}
  stems.rotation.set(0,0,0);stems.position.x=Math.sin(t*2)*.00078
  air.count=rain.count=water.count=mist.count=0
  let indoors=Math.abs(x-923)<2.13&&Math.abs(d-584.95)<1.1
  if(!indoors){
   for(let i=0;i<(weather===2?224:weather===3?145:28);i++){
    let [a,b,c,e]=v[i],X=x+(a-.5)*13,Z=d+(b-.5)*13
    let speed=weather===2?1.35:weather===3?.16:.107
    let y=(1-(t*speed+c)%1)*4.9
    let p=T.vec([X+Math.sin(t+e*18)*.46,Z,z.sim.s.player[2]+y*unit])
    if(weather===2)lay(rain,p,.006,.22,.006,0xd3efff,0,0,.19)
    else if(weather===3)lay(air,p,.026,.024,.025,0xfffefa)
    else if(yr!==3||i<9)lay(air,p,.049,.016,.03,yr===1&&night?0xf7ff96:dyes[yr][i%3],t+c,i,t)
   }
   if(weather===2)for(let i=0;i<30;i++){
    let [a,b,c]=v[i],r=((t*1.55+c)%1)*.18
    lay(water,grid(x+a*6-3,d+b*6-3,.018),r,.005,r,0xbacfd2)
   }
   if(yr===3&&t%3<1.23){
    let a=z.sim.s.player,b=z.sim.s.yaw,r=t%3
    for(let i=0;i<4;i++)lay(mist,T.vec([x+Math.sin(b)*(.13+r*.19),d+Math.cos(b)*(.13+r*.19),a[2]+.047+r*.009+i*.001]),.04+r*.085,.04+r*.04,.059,0xfffcf4)
   }
  }
  if(W.dist(s.pos,[926,576])<20)for(let i=0;i<11;i++)lay(water,grid(926,576,.113),.26+Math.sin(t*2+i)*.08,.008,.04,0xd1eae4,0,i,.03),water.setMatrixAt(water.count-1,(()=>{sl.position.x+=Math.sin(i*11+t*.16)*.113;sl.position.z+=Math.cos(i*53+t*.25)*.081;sl.updateMatrix();return sl.matrix})())
  for(let m of [air,rain,mist,water])flush(m)
  document.getElementById('land').dataset.sky=night?'night':s.t<485?'dawn':s.t>966?'dusk':weather===2?'rain':weather===3?'snow':'day'
 }
 return {tick,lay,batch,grid,flush,box,poly,round,get weather(){return weather},get season(){return season}}
}
