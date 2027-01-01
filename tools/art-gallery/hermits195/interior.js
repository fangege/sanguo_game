 // A cutaway room uses the map renderer and an independent camera.
 function space195(i,j){
  const q=W.tales195[i],cave=j===2
  const scene=new F0(),cam=new Z5(40,1,.1,80),obj=new T.obj()
  const geo=[new T.box,new T.cylinder(.5,.5,1,10),new T.rock(.5),new T.sphere(.5,12,8),new T.cylinder(.028,.5,1,6)]
  const batches=new Map(),resources=new Set(geo),lights=[]
  let seed=3411+i*853+j*17,rand=()=>((seed=Math.imul(seed,16807)>>>0)/4294967296)
  const put=type=>(x,y,d,w,h,l,col,rx=0,ry=0,rz=0,lit=false)=>{
   const key=type+(lit?5:0)
   if(!batches.has(key))batches.set(key,[])
   obj.position.set(x,y,d);obj.scale.set(w,h,l);obj.rotation.set(rx,ry,rz,'YXZ');obj.updateMatrix()
   batches.get(key).push([obj.matrix.clone(),new T.color(col)])
  }
  const [box,cyl,stone,ball,tip]=geo.map((g,t)=>put(t))
  const dark=0x39271f,oak=0x845233,bark=0x5a3829,bone=0xe7c28c,ink=0x263531
  const light=(x,y,d,col,intensity,reach)=>{
   const a=new z.three.point(col,intensity,reach,1.8)
   a.position.set(x,y,d);scene.add(a);lights.push(a);return a
  }
  const spot=(x,d,w,l)=>ball(x,.044,d,w,.028,l,cave?0x182528:0x493628)
  const lantern=(x,d,y)=>{
   cyl(x,y+.075,d,.34,.15,.34,dark)
   cyl(x,y+.17,d,.26,.055,.26,0xcd8934)
   ball(x,y+.309,d,.125,.23,.135,0xffdb7a,.04,0,.1,true)
   light(x,y+.52,d,0xff9a41,3.8,4.6)
  }
  const left=i===1?1:-1,points=[
    {kind:cave?'seal':'paper',x:left*2.88,d:-1.84,name:cave?'三纹石锁':q.paper},
    {kind:cave?'vein':'shelf',x:-left*3.23,d:.65,name:cave?'岩隙藏物':'灶边米瓮'},
    {kind:'leave',x:0,d:3.1,name:cave?'走出洞口':'推门离开'}
  ]
  const dim=cave?0x101e24:0x28231e
  scene.background=new T.color(dim)
  scene.add(new H0(cave?0xb7d8ed:0xffe7bd,cave?0x426575:0x91694c,cave?.97:1.55))
  let key=new Q2(cave?0x98caff:0xffe3ab,cave?.85:1.5)
  key.position.set(-5,9,4);scene.add(key)
  box(0,-.415,0,10.02,.76,8.06,cave?0x1d3339:0x49372b)
  for(let n=0;n<19;n++)for(let m=0;m<14;m++){
   const x=(n-9)*.506,d=(m-6.5)*.51
   if(cave)stone(x,-.084,d,.83,.21+rand()*.05,.89,[0x556365,0x405257,0x64726c,0x566162][(rand()*4)|0],0,rand())
   else box(x,-.041,d,.497,.13,.503,[0x966d50,0x93684a,0x805b43,0x75543e][(rand()*4)|0])
  }
  const crystal=(x,y,d,n)=>{
   for(let a=0;a<n;a++){
    let h=.21+rand()*.87,u=x+rand()*.65-.32,v=d+rand()*.59-.3
    tip(u,y+h/2,v,.242,h,.26,a%3===0?q.tone:0x357980,.31*rand(),.26,rand()-.5,a%3===0)
   }
  }
  const markX=points[0].x,stash=points[1].x
  if(cave){
   for(let n=0;n<90;n++){
    const back=n<30,x=back?(n-15)*.355:(n%2===0?-1:1)*(4.89+rand()*.4),d=back?-3.93-rand()*.36:(n-60)*.28
    const h=(back?2.45:1.12)+rand()*2.2-.21*d
    stone(x,h*.31-.36,d,1.1+rand()*.96,h+.92,1.38+rand()*.82,[0x344c53,0x4c6066,0x374850,0x506365][n%4],rand()*.45,rand()*3,rand()*.31)
    if(n%4===0)stone(x*.87,.26,d*.86,.8,1,.85,0x526755)
    if(back&&n%3===1)tip(x,2.45+rand(),d+.21,.47,1.2+rand(),.66,0x33515d,Math.PI)
   }
   for(let r=0;r<4;r++){
    let x=(r-1.6)*2.18
    crystal(x,.06,-3.15,7)
    if(r%2===1)light(x,.86,-2.62,q.tone,3.4,4)
   }
   for(let t=0;t<45;t++){
    const a=rand()*6.28
    stone(1.47*Math.cos(a)-left*.42,.056,-2.87+.47*Math.sin(a),.21,.218,.2,0x33474c)
   }
   ball(-left*.42,.049,-2.87,2.93,.042,.882,0x197e86)
   for(let a=0;a<6;a++)box(-left*.42+rand()-.5,.082,-2.87+rand()*.49-.24,.13+rand()*.29,.012,.018,0xa9d9ce,0,0,0,true)
   spot(markX,-1.84,2,1.7)
   for(let a=0;a<4;a++)box(markX,.14+a*.21,-1.84,1.45-a*.156,.21,1.18-a*.11,a%2?0x525e57:0x3e4843,0,.028*a)
   for(let a=-1;a<=1;a++){
    cyl(markX+a*.33,.975,-1.84,.32,.28,.32,0xc39c56)
    box(markX+a*.33,.977,-1.67,.11,.11,.032,q.tone,0,0,.78,true)
   }
   lantern(markX-left*.83,-1.91,.083)
   stone(stash,.24,.68,1.3,.96,1.21,0x354846)
   crystal(stash,.55,.65,9);light(stash,1,.7,q.tone,2,3.5)
   for(let a of [-1,1]){
    for(let n=0;n<6;n++)stone(a*(1.55+n*.6),.057,3.62,.92,.75+rand(),.88,0x354549)
    lantern(a*1.03,3,.12)
   }
  }else{
   const plaster=[0xb98d5d,0xc09966,0xb87750][i]
   box(0,1.39,-3.63,9.52,2.78,.24,plaster)
   for(let a of [-1,1]){
    box(a*4.68,1,0,.22,2.12,7.36,plaster)
    box(a*2.91,.242,3.59,3.67,.55,.3,bark)
    for(let m=-2;m<=2;m++)box(a*4.54,1.265,m*1.72,.21,2.65,.18,bark)
    for(let n=0;n<2;n++)box(a*4.61,.3+n*1.82,0,.31,.16,7.46,bark)
    box(a*2.12,1.56,-3.471,1.93,1.63,.18,bark)
    box(a*2.12,1.56,-3.343,1.71,1.42,.09,0xedc689,0,0,0,true)
    for(let m=-3;m<=3;m++)if(m!==i-2)box(a*2.12+m*.232,1.56,-3.23,.054,1.56,.061,dark)
    for(let m=-1;m<=1;m++)box(a*2.12,1.55+m*.505,-3.23,1.84,.049,.081,dark)
    box(a*2.11,1.56,-3.163,1.98,.14,.08,oak,0,0,a*.33)
    cyl(a*1.14,.42,3.6,.24,.96,.24,oak)
   }
   for(let n=-2;n<=2;n++)box(2.23*n,1.47,-3.42,.22,3.11,.22,bark)
   box(0,2.8,-3.41,9.54,.244,.36,dark)
   for(let a=0;a<40;a++){
    const x=rand()*8-4
    box(x,.14+rand()*.67,-3.45,.057+rand()*.3,.14+rand()*.37,.04,0x78523b,0,0,rand())
    if(a%3===1)box(4.1*(a%2?1:-1),.084,rand()*6-3,.092,.098,.46+rand()*.7,bark,.05,rand())
   }
   spot(markX,-1.84,2.56,1.65)
   for(let a of [-1,1])for(let t of [-1,1])box(markX+.8*a,.416,-1.84+.35*t,.14,.824,.14,bark)
   box(markX,.836,-1.84,2.13,.14,1.09,oak)
   box(markX,.929,-1.76,.92,.035,.555,0xffdd9b,0,-.11)
   for(let n=-3;n<=3;n++)box(markX+n*.098,.951,-1.77,.025,.02,.15+.17*rand(),ink,0,-.11)
   lantern(markX+.77,-1.856,.923)
   if(i===1){
    box(markX,1.17,-2.89,2.57,.28,.42,dark)
    for(let n=0;n<6;n++)box(markX,1.34,-3+n*.048,2.44,.015,.013,bone)
   }
   for(let n=0;n<5;n++)box(stash,.1+n*.19,-.4,1.48,.19,1.15,n%2?0x675246:0x806253)
   for(let n=0;n<3;n++)ball(stash+n*.4-.4,1,-.38,.35,.486,.36,0x774632)
   ball(stash,.457,.75,.9,.93,.91,0x834724)
   cyl(stash,.862,.75,.68,.11,.68,0x432819);cyl(stash,.925,.75,.51,.054,.51,0xefcd85)
   for(let m=0;m<14;m++)box(2.14*left+rand(),.047,2.51+rand()*.51,.12,.038,1.47,m%2?oak:bark,0,1.33)
   lantern(-1.22,2.94,.08)
  }
  for(let n=0;n<3;n++)box(0,.053,3.06+n*.213,1.91,.11,.193,cave?0x6b7974:oak)
  // CRAFT_DETAILS
  for(const [idx,rows] of batches){
   const mat=idx>=5?new T.basic():new T.mat(),mesh=new T.inst(geo[idx%5],mat,rows.length)
   resources.add(mat);resources.add(mesh)
   rows.forEach(([m,c],n)=>{mesh.setMatrixAt(n,m);mesh.setColorAt(n,c)})
   scene.add(mesh)
  }
  const people=T.people(),hero=people.person({i:0,id:'书生',job:'旅人'})
  scene.add(hero.root);hero.root.scale.setScalar(.87)
  const shadow=new T.Mesh(geo[3],new T.basic({color:0x130e09,transparent:true,opacity:.46}))
  shadow.scale.set(.85,.026,.55);scene.add(shadow);resources.add(shadow.material)
  const glow=new T.basic({color:0xffde81}),spark=points.map(()=>new T.Mesh(geo[2],glow))
  scene.add(...spark);resources.add(glow)
  const walkable=(x,d)=>Math.abs(x)<3.89&&Math.abs(d)<3.23&&
   !(Math.abs(x-markX)<1.17&&Math.abs(d+1.84)<.78)&&!(Math.abs(x-stash)<.91&&d> -1.02&&d<1.38)&&
   !(cave&&d< -2.13&&Math.abs(x+left*.42)<1.65)
  const player={x:0,d:2.41,step:0}
  function step(dx,dz){
   let a=player,x=a.x,d=a.d
   if(walkable(x+dx,d))a.x+=dx
   if(walkable(a.x,d+dz))a.d+=dz
   const len=Math.hypot(a.x-x,a.d-d)
   if(len>.00001){a.step+=len*5.2;hero.root.rotation.y=Math.atan2(a.x-x,a.d-d)}
   return len
  }
  function focus(){
   return points.find(p=>Math.hypot(player.x-p.x,player.d-p.d)<(p.kind==='leave'?.61:1.69))
  }
  const lamp=light(0,1.66,2,0xffbb60,cave?4.7:2.7,4.86)
  function paint(time,walking){
   const aspect=z.render.domElement.width/z.render.domElement.height
   cam.aspect=aspect;cam.position.set(0,10,10.6);cam.lookAt(0,.36,0)
   cam.fov=Math.max(40,Math.atan(.419/aspect)*114.592);cam.updateProjectionMatrix()
   hero.root.position.set(player.x,.07,player.d)
   hero.pose(0,time,player.step,walking,'')
   lamp.position.set(player.x+.31,1.55,player.d+.35)
   shadow.position.set(player.x,.114,player.d)
   spark.forEach((v,n)=>{
    const a=points[n]
    v.visible=!W.state195(s,i)[a.kind]
    v.position.set(a.x,(n===2?.41:1.47)+.095*Math.sin(time*2.9),a.d)
    v.scale.set(.125,.266,.125);v.rotation.set(.16,time,.09)
   })
   lights[0].intensity=3.55+.18*Math.sin(time*7.7)
   z.render.render(scene,cam)
  }
  function dispose(){
   hero.root.traverse(o=>{if(o.geometry)resources.add(o.geometry);if(o.material)resources.add(o.material);if(o.skeleton)resources.add(o.skeleton)})
   for(const r of resources)r.dispose?.()
  }
  return {scene,step,focus,paint,dispose,player,points,walkable}
 }
