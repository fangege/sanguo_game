export function makeYard(T,z,W){
 const {group,f}=z,geo=[new T.box,new T.cylinder(.5,.5,1,10),new T.sphere(.5,9,7),new T.rock(.5)],mat=new T.mat,fire=new T.basic,ob=new T.obj
 const v=(x,d,y=0)=>T.vec([x,d,(f.floor(x,d)??f.base(x,d))+y*.082])
 let seed=316,rand=()=>((seed=seed*16807%2147483647)/2147483647)
 const wood=0x613b28,oak=0x995839,paper=0xe0c8a2,wall=0xc9ae85,gray=0x585a59,tile=0x3e4547,red=0xb5371e,light=0xffbc53
 function batch(x,d,draw,glow=false){
  let g=new T.Group,b=[[],[],[],[]]
  g.position.copy(v(x,d));g.scale.set(T.scaleX,.082,T.scaleZ);group.add(g)
  const put=(j,X,Y,Z,a,h,c,color,rx=0,ry=0,rz=0)=>{ob.position.set(X,Y,Z);ob.scale.set(a,h,c);ob.rotation.set(rx,ry,rz,'YXZ');ob.updateMatrix();b[j].push([ob.matrix.clone(),new T.color(color)])}
  draw(...geo.map((_,j)=>(...p)=>put(j,...p)))
  b.forEach((ls,j)=>{if(!ls.length)return;let mesh=new T.inst(geo[j],glow?fire:mat,ls.length)
   ls.forEach(([m,c],i)=>{mesh.setMatrixAt(i,m);mesh.setColorAt(i,c)})
   mesh.receiveShadow=mesh.castShadow=!glow;g.add(mesh)})
  return g
 }
 const X=923,D=584.95
 const roof=(x,d,wide,deep,h)=>batch(x,d,(b,c)=>{
  for(let side of [-1,1]){
   b(0,h,side*deep*.5,wide,.095,deep*1.08,tile,side*.36)
   for(let j=0;j<wide/.094;j++){
    let a=-wide/2+j*.094
    c(a,h+.044,side*deep*.5,.054,deep*1.075,.054,[gray,0x676863,0x555a5a][j%3],1.571+side*.36)
   }
   for(let j=0;j<5;j++)b(0,h+(j-2)*.072+.052,side*deep*(.92-j*.21),wide,.018,.024,0x757570)
   b(0,h-deep*.2,side*deep,wide+.09,.07,.092,wood)
   b(side*wide*.5,h+.26,0,.1,.23,.15,gray)
  }
  b(0,h+.25,0,wide+.13,.123,.14,gray)
 })
 const top=roof(X,D,4.76,1.28,1.24)
 const shell=batch(X,D,(b,c,r)=>{
  b(0,-.071,0,4.29,.156,2.44,0x7d7462)
  for(let j=0;j<22;j++)b(-2.01+j*.191,.018,0,.186,.028,2.04,j%3?0xab835c:0x9e7756)
  b(0,.595,-.89,4.2,1.15,.095,wall);b(0,.89,-.82,4.2,.09,.08,wood)
  for(let j=-2;j<=2;j++)for(let s of [-1,1]){
   c(j,.57,s*.88,.09,1.13,.09,wood);c(j,.08,s*.88,.143,.15,.143,gray)
  }
  for(let s of [-1,1]){
   b(2.03*s,.54,0,.084,1.09,1.84,wall)
   b(1.48*s,.16,.88,.92,.3,.09,oak)
   b(1.48*s,.615,.88,.92,.59,.045,paper)
   for(let i=0;i<9;i++)b((1.08+i*.1)*s,.616,.91,.022,.59,.027,wood)
   for(let i=0;i<5;i++)b(1.48*s,.32+i*.146,.91,.94,.026,.026,wood)
   b(.395*s,.48,.86,.072,.96,.095,wood)
   b(.691*s,.48,.88,.514,.94,.071,oak)
   for(let i=0;i<6;i++)b((.46+.085*i)*s,.48,.922,.012,.94,.012,wood)
   b(.39*s,.495,.921,.064,.66,.01,red)
   for(let j=0;j<6;j++)b(s*.39,.27+.09*j,.93,.032,.029,.01,0xe3aa68,0,0,.7*j)
   b(.92*s,.77,1.1,.01,.16,.01,oak)
   r(.92*s,.783,1.1,.178,.234,.178,red)
   for(let j of [-1,1])c(.92*s,.783+.112*j,1.1,.107,.031,.107,0xd39844)
   c(.92*s,.612,1.1,.02,.1,.02,red)
   b(s*1.56,.124,-.43,.606,.204,.686,wood);b(s*1.56,.246,-.43,.59,.056,.67,0x546c6b);b(s*1.56,.305,-.63,.379,.078,.147,paper)
  }
  b(0,1.014,.914,4.18,.136,.11,wood);b(0,.996,.981,.65,.116,.024,0x462e25)
  b(-.76,.11,1.47,.69,.08,.42,wood);b(-.76,.166,1.47,.74,.053,.46,oak)
  for(let s of [-1,1]){c(-.76+s*.192,.226,1.47,.115,.076,.115,paper);b(-.76+s*.192,.268,1.47,.16,.009,.012,tile,0,.08)}
  b(-1.81,.168,1.36,.63,.357,.4,0x79502c);b(-1.81,.365,1.36,.68,.054,.43,wood)
  for(let j of [-1,1])b(-1.81+j*.21,.19,1.57,.055,.36,.025,0xb58a48)
  b(1.35,.17,1.33,.75,.32,.45,gray);b(1.35,.18,1.565,.23,.138,.016,0x46271c)
  c(1.35,.363,1.33,.39,.158,.39,tile);c(1.35,.454,1.33,.42,.046,.42,oak);c(1.35,.5,1.33,.08,.08,.08,wood)
  c(1.88,.18,1.36,.26,.34,.26,0x935e38);c(1.88,.352,1.36,.29,.04,.29,wood)
  b(1.62,1.2,-.33,.216,.88,.232,gray)
 })
 batch(X,D,(b,c,r)=>{
   b(0,.258,-.56,.89,.055,.39,oak)
   for(let a of [-1,1])for(let e of [-1,1])b(.36*a,.121,-.56+.13*e,.055,.25,.055,wood)
   for(let j=0;j<4;j++)b(-.23,.301+j*.025,-.55,.201,.021,.261,j%2?paper:0x3b4a57,0,.09*j)
   b(.05,.29,-.55,.22,.012,.275,paper)
   for(let i=0;i<5;i++)b(i*.033,.298,-.55,.004,.004,.16,wood)
   c(.32,.349,-.55,.08,.14,.08,red);r(.32,.447,-.55,.04,.082,.04,light)
   b(-1.91,.67,.18,.19,.052,1,oak)
   for(let j=0;j<5;j++)c(-1.91,.77,-.22+j*.19,.12,.18,.12,j%2?paper:0x8e5534)
  })
 const flame=batch(X,D,(b,c,r)=>{r(1.35,.176,1.58,.176,.108,.023,light);for(let s of [-1,1])c(.92*s,.79,1.1,.186,.094,.186,light)},true)
 const patch=batch(X,587,(b,c,r,k)=>{
  for(let i=0;i<340;i++){
   let x=rand()*6.8-3.4,d=rand()*4-1.6
   if(Math.abs(x)<.67||Math.abs(x)>2.35||d>1.3)k(x,.01+(f.base(X+x,587+d)-f.base(X,587))/.082,d,.045+rand()*.31,.018,.08+rand()*.21,[0xc39863,0x967547,0xab9962,0xc0ad7a][i%4],0,rand()*3)
  }
  for(let j=0;j<12;j++){
   let u=.06*Math.sin(j*.7),v=j*.29-.75,level=.024+j*.002
   let join=.17*Math.sin(j*3.4+1),a=.41+join,e=.41-join
   for(let sign of [-1,1]){
    let px=sign<0?join-a/2:join+e/2
    b(u+px,level,v,(sign<0?a:e)-.023,.025,.26,[0x978673,0xa69983,0xa28f74,0x8a816e][j%3+(sign>0?1:0)],0,.075*Math.sin(j))
    for(let n=0;n<3;n++)k(u+sign*(.445+n*.049),level*.68,v+.12*Math.sin(n*j),.062,.048,.095,n===2?0x798145:0x856d55,.3,j)
   }
  }
  for(let s of [-1,1]){
   for(let i=0;i<12;i++){
    let x=s*2.85,d=i*.357-1.72;c(x,.25,d,.063,.55,.067,wood)
    if(i<11)for(let y of [.19,.4])b(x,y,d+.18,.042,.054,.37,oak)
   }
   for(let j=0;j<6;j++){let x=s*(.87+.39*j);c(x,.26,2.22,.065,.51,.06,wood);if(j<5)for(let y of [.19,.4])b(x+.19*s,y,2.22,.403,.05,.05,oak)}
   c(s*.76,.5,2.22,.102,.98,.11,wood)
  }
  for(let j=0;j<14;j++){let a=j*.45;c(-2+.35*Math.cos(a),.2,.67+.35*Math.sin(a),.174,.363,.156,0x868070)}
  c(-2,.25,.67,.637,.04,.637,0x496b68)
  for(let x of [-2.41,-1.59])b(x,.58,.67,.048,1.12,.048,wood)
  b(-2,1.098,.67,1,.077,.077,oak);c(-2,.75,.67,.015,.69,.015,wood)
  for(let j=0;j<30;j++)r(2.1+rand()*.5,.13,rand()*1.7,.1,.23,.12,0x84834a)
 })
 const woodpile=Array.from({length:10},(_,i)=>batch(925.39,586.35,(b,c)=>{c(0,.048+.077*Math.floor(i/3),i%3*.085,.084,.56,.084,i%2?oak:wood,0,.08,1.57)}))
 const props=[]
 for(let id of ['town','manor','inn','road']){
  let [,x,d]=W.spots[id]
  if(id!=='road'){
   roof(x,d-1.72,id==='manor'?5:3.85,1.1,1.31)
   batch(x,d-1.72,(b,c,r)=>{
    b(0,.51,-.39,3.54,1.2,.82,wall);b(0,.936,.12,3.62,.166,.11,wood)
    for(let i=-5;i<=5;i++){b(i*.31,.39,.072,.295,.82,.08,i%2?wood:oak)}
    for(let i of [-1.6,-.6,.6,1.6])c(i,.53,.78,.08,1.18,.085,wood)
    for(let i of [-1,1])r(i*1.41,.84,.83,.2,.29,.2,red)
    for(let i=-6;i<=6;i++)b(i*.268,.94,.53,.267,.042,1.12,id==='inn'?0x375955:id==='town'?i%2?0xb75c33:0xd9ac68:0x70342a,.22)
    for(let i of [-1,1]){b(i*.96,.165,1,.93,.32,.35,oak);for(let j=0;j<9;j++)r(i*(.57+j*.091),.372,1,.12,.17,.14,id==='inn'?0xab6336:0xc9ab77)}
   })
  }
  batch(x+1.15,d+.38,(b,c)=>{c(0,.452,0,.073,.96,.071,wood);b(0,.8,0,.68,.202,.064,oak);b(0,.8,.036,.52,.06,.008,paper)})
 }
 for(let id of ['wood','fruit','rock','log','wild','fish']){
  let [x,d]=W.xy(id)
  for(let j=0;j<W.nodes[id][0];j++){
   let g=batch(x-1+j*.41,d-.95,(b,c,r,k)=>{
    if(id==='rock')k(0,.21,0,.52,.61,.6,j%2?gray:0x8c908c,.26,.58)
    if(id==='wood'){c(0,.17,0,.29,.36,.29,wood);c(0,.354,0,.25,.018,.25,0xc99a5c);c(.06,.48,0,.084,.36,.087,oak,.66,j)}
    if(id==='log')for(let i=0;i<3;i++)c(0,.101+i*.117,0,.18,.98,.18,oak,1.38,j*.54)
    if(id==='fruit')for(let i=0;i<18;i++)r(rand()*.7,.32+rand()*.45,rand()*.38,.09,.085,.09,red)
    if(id==='wild')for(let i=0;i<8;i++)k(rand()*.27,.12,rand()*.27,.14,.36,.16,0x547042,.29,.55,i*.5)
    if(id==='fish')r(.9,.048,-1.02,.27,.15,.44,0xcd6b27)
   });props.push({g,id,j})
  }
 }
 batch(926,576,(b,c,r,k)=>{r(0,0,0,5,.218,3.25,0x508487);for(let j=0;j<72;j++){let a=j*.0873;k(Math.cos(a)*2.46,.03,1.58*Math.sin(a),.41,.34,.38,j%3?gray:0x857867);if(j%2)c(Math.cos(a)*2.35,.18,1.52*Math.sin(a),.03,rand()*.62,.034,0xb38b48)}})
 const fields=[0,1,2].map(j=>{let x=928+j*2
  batch(x,590,(b)=>{for(let a=0;a<4;a++)for(let i=0;i<3;i++)b(a*.436,.02,i*.58,.397,.079,.52,0x916a45)})
  return [0,1,2,3].map(a=>batch(x,590,(b,c,r,k)=>{for(let i=0;i<14;i++)k(a*.436+rand()*.21,.144,rand()*1.6-.25,.083,.32,.081,0x9c914b,rand(),0,.51)}))})
 // staggered winter grove, curved hill path
 for(let [x,d] of [[919.5,585.6],[926.6,585.9],[908.65,579],[937.6,580.6],[919,577],[841,553],[834,559],...[...Array(90)].map((_,i)=>[923+Math.sin(i*2.4)*(7+rand()*19),585+Math.cos(i*2.4)*(7+rand()*18)])]){
  let size=.8+rand()*.65
  batch(x,d,(b,c,r,k)=>{c(0,size,0,.123,size*2,.124,wood)
   for(let j=0;j<5;j++){let a=j*1.256,xx=Math.cos(a),dd=Math.sin(a)
    c(.28*xx,1.39*size,.28*dd,.063,1.2,.065,wood,.81,1.57-a)
    k(.54*xx,1.98*size+rand()*.36,.54*dd,1.48,1.36,1.38,[0x485d40,0x617344,0x394f37,0x948243,0x647541][j],.17,a,.2)}
  }).traverse(o=>{if(o.isMesh)o.castShadow=true})
 }
 for(let j=0;j<10;j++)batch(920-j*8.6,589-j*3.47,(b,c,r,k)=>{
  for(let i=0;i<75;i++){let x=-i*.1146,d=x*.404+Math.sin(i/75*6.28)*.29+(rand()-.5)*1.25
   k(x,(f.base(920-j*8.6+x,589-j*3.47+d)-f.base(920-j*8.6,589-j*3.47))/.082+.016,d,.42,.035,.43,rand()<.5?0xae9568:0xbca97c,0,rand())}
 })
 const folk=T.people(),mom=folk.person({i:18,job:'母亲',id:'母亲'});group.add(mom.root);mom.root.scale.setScalar(.03)
 const crowd=['town','manor','inn','road','town','town','town','inn']
 const others=crowd.map((id,i)=>{let p=folk.person({i:7+i,job:['掌柜','账房','店家','车夫','客商','村民','菜农','脚夫'][i]});group.add(p.root);let [x,d]=W.xy(id);p.root.scale.setScalar(.03);p.root.position.copy(v(x+.45,d-.47));return p})
 let clock=0,mp=[924,586.84]
 return (s,dt)=>{
  clock+=dt;let cooking=s.ready>s.t,pt=z.feast?[922.73,586.6]:cooking?[924.26,586.8]:s.t>=1260?[921.54,584.69]:s.t<540?[923.7,586.86]:s.t<660?[921.68,587.22]:s.t<840?[922.53,586.95]:s.t<1020?[924.54,588]:[923.82,586.8]
  let r=W.dist(mp,pt)
  mp=mp.map((a,i)=>a+(pt[i]-a)*Math.min(1,dt*1.06/Math.max(.001,r)))
  z.mom=mp;mom.root.position.copy(v(...mp));mom.root.rotation.y=r>.08?Math.atan2(pt[0]-mp[0],pt[1]-mp[1]):cooking?3.1:-.61
  if(z.feast)mom.root.rotation.y=-1.89;mom.pose(0,clock*1.9,clock,r>.08,cooking?'烹饪':'')
  others.forEach((p,i)=>{let [x,d]=W.xy(crowd[i]),a=clock*.58+i
   p.root.visible=W.dist(s.pos,[x,d])<32&&(i===2||i===3&&s.t<1050||i!==3&&s.t>=465+i*5&&s.t<1080-i*2)
   if(!p.root.visible)return
   if(i>2){p.root.position.copy(v(x+(i===3?-.82:Math.sin(a)*1.68),d+(i===3?-.52:.29+(i-4)*.41)));p.root.rotation.y=i===3?1.71:Math.cos(a)>0?1.57:-1.57}
   p.pose(0,clock*4,clock,i>3,i===0?'清点':'')})
  flame.visible=cooking||s.t>1010;top.visible=!(Math.abs(s.pos[0]-X)<2.12&&Math.abs(s.pos[1]-D)<1.02)
  woodpile.forEach((g,i)=>g.visible=i<W.wood(s))
  props.forEach(({g,id,j})=>g.visible=j<W.left(s,id));fields.forEach((f,j)=>f.forEach((g,i)=>g.visible=i<s.plants[j]))
 }
}
