// Interior components for Changsha V1.61.0. Coordinates use the original plan in metres.
function templeInterior(api,T,root,mountain){
 const {box,post,ball,line,plan,plaque,put}=api
 const {sin,cos,PI,abs,max,min,pow}=Math, tau=2*PI, sides=[-1,1], cache=new Map()
 const wine=0x712a22, wood=0x48251e, gold=0xc99046, teal=mountain?0x215454:0x24403f
 function panel(key,x,y,z,w,h,paint,rx=0,ry=0,alpha=false){
   if(!cache.has(key)){
    let c=document.createElement('canvas');c.width=key.startsWith('banner')?192:768;c.height=768
    let g=c.getContext('2d');g.scale(c.width/768,1);paint(g)
    let tex=new T.Texture(c);tex.colorSpace='srgb';tex.anisotropy=4
    let mat=new T.Basic({map:tex,transparent:alpha,depthWrite:!alpha,side:2,toneMapped:false})
    if(key==='莲花藻井')mat.color.setScalar(mountain?.38:.49);cache.set(key,mat)
   }
   let mesh=new T.Mesh(new T.Plane(w,h),cache.get(key));mesh.position.set(x,y,z);mesh.rotation.set(rx,ry,0);mesh.name='寺院 · '+key;root.add(mesh);return mesh
 }
 function circle(g,x,y,r,col,l=2,fill=false){
  g.beginPath();g.arc(x,y,r,0,tau);g.strokeStyle=col;g.fillStyle=col;g.lineWidth=l;fill?g.fill():g.stroke()
 }
 function petals(g,n,base,tip,wide,fill,stroke='#edbd69'){
  for(let a=0;a<n;a++){
   g.rotate(tau/n);g.beginPath();g.moveTo(0,-base)
   g.bezierCurveTo(-wide,-base-9,-wide*.54,12-tip,0,-tip)
   g.bezierCurveTo(wide*.54,12-tip,wide,-base-9,0,-base)
   g.fillStyle=fill;g.fill();g.strokeStyle=stroke;g.lineWidth=1.6;g.stroke()
  }
 }
 function aureole(g){
  g.translate(384,384)
  let shade=g.createRadialGradient(0,0,20,0,0,375)
  shade.addColorStop(0,'#fff2aa');shade.addColorStop(.49,mountain?'#c98937':'#f4b953');shade.addColorStop(.74,'#63321c');shade.addColorStop(1,'#e5a54700')
  circle(g,0,0,376,shade,0,true)
  petals(g,52,264,368,17,'#bf6825','#ffcf71');petals(g,52,276,341,9,'#ffe591')
  circle(g,0,0,287,'#633518',8);circle(g,0,0,279,'#ffe2a3',5)
  for(let n=0;n<96;n++){g.rotate(tau/96);circle(g,0,266,5,'#ffdf8d',1,true)}
  petals(g,30,178,253,24,mountain?'#245f5a':'#873119');petals(g,30,175,234,12,'#f6bd54')
  circle(g,0,0,196,'#fff3ae',7);circle(g,0,0,177,'#fff6d3',2)
  for(let n=0;n<64;n++){g.rotate(tau/64);g.fillStyle='#fff5c278';g.fillRect(-1,60,2,109)}
 }
 function gleam(g){
  let c=g.createRadialGradient(384,384,1,384,384,380)
  c.addColorStop(0,'#fff7cbef');c.addColorStop(.13,'#ffba4a86');c.addColorStop(.42,'#ff881a36');c.addColorStop(1,'#ee671000');g.fillStyle=c;g.fillRect(0,0,768,768)
 }
 // Parametric sculpture. Each statue is one indexed mesh with baked diffuse and rim shading.
 function statue(x,y,z,scale,kind,standing){
  if(scale>1.32)scale*=standing?.815:mountain?.92:.878
  let white=kind==='释迦'||kind==='观音',guardian=kind==='天王'||kind==='侍', skin=white?0xffe9c6:0xffc55a,robe=white?0xe1d6be:guardian?0xc46e32:0xe18523
  let hair=white?0xb4a78e:0x372522,trim=white?0xc69149:0xffdb70,dark=white?0x785644:0x67320e
  let key=kind+Boolean(standing)
  if(!cache.has(key)){
   const pos=[],idx=[],cols=[],seams=[],tones=new Map(),hi=standing?.48:0
   function grid(n,m,fn,col,shade=1){
    let start=pos.length/3
    for(let j=0;j<=m;j++){
     let f=fn(0,j/m),t=fn(1,j/m),a=start+j*(n+1)
     if(Math.hypot(f[0]-t[0],f[1]-t[1],f[2]-t[2])<1e-6)seams.push([a*3,(a+n)*3])
    }
    for(let j=0;j<=m;j++)for(let i=0;i<=n;i++){
     let p=fn(i/n,j/m),at=start+j*(n+1)+i
     pos.push(p[0],p[1],p[2]);cols.push([col,shade*(p[3]||1)])
     if(i&&j)idx.push(at-n-2,at-n-1,at,at-n-2,at,at-1)
    }
   }
   function orb(a,b,c,w,h,d,col,angle=0,n=16,m=10){
    grid(n,m,(u,v)=>{
     let t=(v-.5)*3.1415,r=w*sin(tau*u)*cos(t),s=h*sin(t)
     return [a+r*cos(angle)-s*sin(angle),b+r*sin(angle)+s*cos(angle),c+d*cos(tau*u)*cos(t)]
    },col)
   }
   function lathe(rows,col,n=38,fold=0){
    grid(n,rows.length-1,(u,v)=>{
     let [h,w,d,l=0,ao=1]=rows[Math.round(v*(rows.length-1))],a=tau*u,k=1+fold*sin(16*a+v*2)
     return [w*sin(a)*k,h,l+d*cos(a)*k,ao]
    },col)
   }
   function stroke(path,r,col,n=14){
    let prev
    grid(6,n,(u,v)=>{
     let p=path(v),a=path(max(0,v-.002)),b=path(min(1,v+.002))
     let dx=b[0]-a[0],dy=b[1]-a[1],d=Math.hypot(dx,dy)||1,r1=r*(.42+.58*sin(v*PI)),q=r1*cos(tau*u)
     return [p[0]-dy/d*q,p[1]+dx/d*q,p[2]+r1*sin(tau*u)]
    },col)
   }
   lathe([[0,.76,.65],[.06,.84,.7],[.102,.84,.7],[.19,.69,.6],[.25,.73,.62],[.31,.8,.68],[.34,.65,.52]],0x995129)
   for(let row=0;row<2;row++)for(let j=0;j<20;j++){
    let a=tau*(j+row*.5)/20
    grid(6,6,(u,v)=>{
      let angle=a+.18*(2*u-1)*pow(sin(v*3.1415),.62),r=.683+.162*v+.053*sin(u*PI)*sin(v*PI)
      return [r*sin(angle),.097+row*.089+v*.193,.82*r*cos(angle),.57+.43*sin(u*PI)]
    },row?trim:0xd48533)
   }
   if(standing)lathe([[.29,.44,.37],[.35,.46,.39],[.58,.37,.33],[1.06,.295,.24],[1.31,.35,.29]],robe,44,.051)
   else{
    orb(0,.49,.025,.813,.226,.61,robe,0,30,15)
    for(let s of sides)orb(s*.356,.535,.156,.454,.192,.452,robe,s*.043,24,14)
    for(let j=0;j<6;j++)stroke(v=>{let a=(v-.5)*2.36;return [.79*sin(a),.49+j*.036-.077*cos(3*a+j*.45),.182+.451*cos(a)-j*.005]},.014,j%3?robe:trim,32)
   }
   // Robe, crossed collar, shoulders and hands in meditation
   lathe([[.50+hi,.54,.37],[.76+hi,.463,.345],[1+hi,.364,.273],[1.21+hi,.409,.284],[1.362+hi,.434,.246],[1.445+hi,.31,.209],[1.506+hi,.14,.13]],robe,48,.017)
   for(let s of sides){
    orb(s*.43,1.105+hi,.014,.179,.382,.217,robe,s*.278,22,13)
    orb(s*.329,.862+hi,.235,.342,.155,.171,robe,s*.355,22,12)
    
    orb(s*.139,.821+hi,.388,.17,.067,.102,skin,-s*.08)
    for(let j=0;j<4;j++)orb(s*.079,.787+j*.02+hi,.466-j*.004,.102,.014,.029,skin,-.06*s,10,5)
    orb(s*.072,.891+hi,.421,.086,.028,.032,skin,-s*.49)
   }
   for(let j=0;j<8;j++)stroke(v=>{let t=(v-.5)*2;return [.36*t,1.41+hi-j*.055-.174*(1-t*t)-.078*t,.289-.132*t*t+j*.004]},.012,j%3?robe:trim,22)
   lathe([[1.388+hi,.19,.17],[1.515+hi,.137,.142],[1.674+hi,.14,.139]],skin)
   let by=1.81+hi
   lathe([[-.282,.037,.06,.083,.69],[-.26,.107,.133,.06,.81],[-.23,.152,.165,.045],[-.164,.202,.202,.027],[-.064,.239,.216,.016],[.042,.248,.225,.009],[.152,.24,.221,0],[.22,.199,.191,0],[.29,.116,.123,0]].map(([h,...r])=>[h+by,...r]),skin,48)
   for(let s of sides){
    orb(s*.247,by-.062,.005,.046,.127,.047,skin,-s*.135)
    orb(s*.234,by-.174,.025,.037,.065,.03,skin)
    stroke(v=>[s*(.035+.139*v),by+.051+.025*sin(v*2.95),.239-.061*v*v-.013*v],.0095,dark)
    stroke(v=>[s*(.041+.121*v),by-.019-.014*sin(PI*v)+.012*v,.236-.046*v*v-.012*v],.008,dark)
    stroke(v=>[s*(.041+.115*v),by-.008-.013*sin(PI*v)+v*.011,.236-.045*v*v-.01*v],.011,skin)
   }
   orb(0,by-.042,.226,.026,.075,.034,skin)
   orb(0,by-.099,.242,.036,.021,.025,skin)
   orb(0,by+.094,.235,.015,.014,.009,trim)
   stroke(v=>[(v-.5)*.12,by-.159+.005*cos(tau*v)+.002*cos(2*tau*v),.229-.049*(v-.5)**2],.009,white?0xb47654:0x99441c)
   orb(0,by+.213,-.024,.256,.155,.241,hair,0,24)
   orb(0,by+.357,-.036,.119,.108,.12,hair)
   for(let j=0;j<5;j++){
    let n=24-j*3,r=.244-.009*j*j
    for(let i=0;i<n;i++){let a=(i+.5*(j%2))*tau/n;orb(r*sin(a),by+.157+j*.046+.024*cos(a),-.017+r*.94*cos(a),.038,.036,.039,hair,0,7,5)}
   }
   if(kind==='观音'||kind==='菩薩'||guardian||kind==='毗卢')for(let j=-2;j<=2;j++)orb(j*.092,by+.285-.033*abs(j),.168-.016*j*j,.071,.135-.027*abs(j),.042,trim,-j*.22)
   let geo=new T.Geo()
   geo.setAttribute('position',new T.Attribute(pos,3));geo.setIndex(idx);geo.computeVertexNormals()
   let rgb=[],normal=geo.attributes.normal.array
   for(let [a,b] of seams){
    let x=normal[a]+normal[b],y=normal[a+1]+normal[b+1],z=normal[a+2]+normal[b+2],d=Math.hypot(x,y,z)||1
    normal[a]=normal[b]=x/d;normal[a+1]=normal[b+1]=y/d;normal[a+2]=normal[b+2]=z/d
   }
   for(let i=0;i<cols.length;i++){
    let [col,ao]=cols[i],a=normal[i*3],b=normal[i*3+1],c=normal[i*3+2]
    if(!tones.has(col))tones.set(col,new T.Color(col))
    let color=tones.get(col),light=(.37+.52*max(0,b*.69-a*.46+c*.56)+.25*max(0,a*.75+c*.24-b*.62))*ao
    let gloss=pow(max(0,.858*c+.42*b-.29*a),white?14:24)*(white?.13:.48)*(.09+color.r)
    rgb.push(color.r*light+gloss,color.g*light+gloss*.84,color.b*light+gloss*.52)
   }
   geo.setAttribute('color',new T.Attribute(rgb,3))
   cache.set(key,[geo,new T.Basic({vertexColors:true,side:2})])
  }
  let mesh=new T.Mesh(...cache.get(key));mesh.position.set(x,y,z);mesh.name='造像 · '+kind;mesh.scale.setScalar(scale);root.add(mesh)
  panel('座影',x,y+.046,z,scale*2.6,scale*2.03,g=>{
   let c=g.createRadialGradient(384,384,52,384,384,380);c.addColorStop(0,'#1e0903fa');c.addColorStop(.57,'#1e09039d');c.addColorStop(1,'#17070100');g.fillStyle=c;g.fillRect(0,0,768,768)
  },-PI/2,0,true)
  let r=scale*(standing?1.31:1.65)
  panel('光背',x,y+(standing?2.19:1.8)*scale,z-scale*.39,r,r,aureole,0,0,true)
 }
 // Hand-drawn silk appliqué, lotus canopy and worn paving
 function silk(g){
  let c=g.createLinearGradient(0,0,768,0)
  for(let i=0;i<=24;i++)c.addColorStop(i/24,mountain?['#1a3936','#376961','#214942','#26534e'][i%4]:['#5a1411','#922e22','#791d1b','#702019'][i%4])
  g.fillStyle=c;g.fillRect(0,0,768,768)
  g.strokeStyle='#ca9249';g.lineWidth=16;g.strokeRect(22,8,724,752);g.lineWidth=5;g.strokeRect(60,19,648,730)
  g.translate(384,384);g.scale(1,.28)
  for(let j=-1;j<=1;j++){
   g.save();g.translate(0,j*827)
   circle(g,0,0,271,'#de9e4a',6);circle(g,0,0,254,'#e5b775',4)
   petals(g,16,48,232,55,'#ae602d');petals(g,10,22,143,49,'#663524')
   circle(g,0,0,49,'#dea04a',1,true);g.restore()
  }
 }
 function coffer(g){
  g.fillStyle=mountain?'#152d2c':'#351919';g.fillRect(0,0,768,768)
  for(let l=0;l<6;l++){g.lineWidth=l%2?4:9;g.strokeStyle=['#ae722a','#e2b161','#805125'][l%3];g.strokeRect(l*9,l*9,768-18*l,768-18*l)}
  g.translate(384,384)
  for(let i=0;i<4;i++){
   g.rotate(PI/2)
   for(let j=0;j<9;j++){g.save();g.translate(284-j*27,284-j*5);g.rotate(-.77);g.fillStyle='#995d31';g.fillRect(-8,-14,16,28+j*5);g.restore()}
  }
  circle(g,0,0,311,'#92663d',7);circle(g,0,0,291,'#d29452',3)
  petals(g,32,173,282,28,'#642b1b');petals(g,18,37,195,45,'#27605b');petals(g,12,24,119,34,'#884025')
  circle(g,0,0,36,'#cf9753',1,true)
 }
 function paving(g){
  let seed=73,rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
  g.fillStyle='#342522';g.fillRect(0,0,768,768)
  for(let j=0;j<16;j++)for(let i=0;i<16;i++){
   let k=42+rand()*10;g.fillStyle='rgb('+(k*1.13)+','+k+','+k*.91+')';g.fillRect(i*48,j*48,47,47)
  }
  for(let i=0;i<26000;i++){g.fillStyle=i%2?'#f3daa710':'#180c130f';g.fillRect(rand()*768,rand()*768,rand()*5,1)}
  let c=g.createRadialGradient(384,520,12,384,530,477);c.addColorStop(0,'#fdb96755');c.addColorStop(.78,'#1c13126a');c.addColorStop(1,'#110f0eba');g.fillStyle=c;g.fillRect(0,0,768,768)
  g.fillStyle=mountain?'#1d3a37':'#641e19';g.fillRect(317,414,134,355)
  for(let x of [321,326,441,446]){g.fillStyle='#b9813f';g.fillRect(x,414,1.5,354)}
  for(let j=0;j<5;j++){g.save();g.translate(384,459+j*68);g.scale(.51,.35);circle(g,0,0,68,'#a76535',2);petals(g,12,9,59,12,'#9c5d2c','#be853e');g.restore()}
 }
 function curtain(g){
  let c=g.createLinearGradient(0,0,0,768)
  c.addColorStop(0,'#190c0b');c.addColorStop(.6,mountain?'#21504b':'#762c22');c.addColorStop(1,'#301611')
  g.fillStyle=c;g.fillRect(0,0,768,768)
  for(let j=0;j<96;j++){g.fillStyle=['#1609032e','#1207044d','#d28a2825','#f695260b'][j%4];g.fillRect(j*8,0,8,768)}
  g.save();g.translate(384,351);g.scale(.48,1)
  for(let j=0;j<24;j++){g.rotate(tau/24);g.fillStyle='#e9ba6419';g.fillRect(-5,45,10,371)}
  for(let r of [247,255,324,326])circle(g,0,0,r,'#eaba654f',2)
  g.restore()
 }
 function light(x,y,z,r){
  for(let s of [-1,1])post(x,y+s*.43*r,z,.304*r,.081*r,wood)
  post(x,y,z,.28*r,.79*r,0xf2a43a)
  for(let i=0;i<8;i++)post(x+.277*r*cos(i*PI/4),y,z+.277*r*sin(i*PI/4),.016*r,.83*r,wood)
  post(x,y-.64*r,z,.042*r,.35*r,wine);post(x,y-.54*r,z,.065*r,.076*r,gold)
  panel('灯晕',x,y,z+.3*r,2.43*r,2.43*r,gleam,0,0,true)
 }
 function tabletop(g){
  let c=g.createLinearGradient(0,0,0,768)
  c.addColorStop(0,'#241110');c.addColorStop(.67,'#683320');c.addColorStop(.98,'#a55d32');c.addColorStop(1,'#462217')
  g.fillStyle=c;g.fillRect(0,0,768,768)
  for(let j=0;j<220;j++){
   g.strokeStyle=j%3?'#3715104a':'#ebb56933';g.lineWidth=.8;g.beginPath()
   for(let i=0;i<=768;i+=8)g.lineTo(i,3.5*j+1.7*sin(j*9+i*.06)+sin(j+i*.012)*1.6)
   g.stroke()
  }
  for(let v of [4,13,26]){g.lineWidth=3;g.strokeStyle='#e4a352';g.strokeRect(v,v,768-2*v,768-2*v)}
 }
 function smoke(g){
  for(let i=0;i<22;i++){
   g.strokeStyle='rgba(255,235,197,'+(.012+i*.0007)+')';g.lineWidth=3;g.beginPath()
   for(let j=0;j<=140;j++){
    let t=j/140;g.lineTo(384+sin(t*8)*t*87+sin(t*17+i*.08)*t*112+i*.66+t*3*i,768*(1-t))
   }
   g.stroke()
  }
  g.globalCompositeOperation='destination-in'
  let c=g.createLinearGradient(0,0,0,768);c.addColorStop(0,'#0000');c.addColorStop(.66,'#000b');c.addColorStop(1,'#0001')
  g.fillStyle=c;g.fillRect(0,0,768,768)
 }
 function room(x,z,w,d,h,type){
  let y=plan.floor(x,z),top=y+h,half=w*.5,back=z-d*.5,front=z+d*.5,main=type==='main',large=w>20
  const wall=mountain?0x293e38:0x59211a
  panel('金砖',x,y+.011,z,w-.36,d-.39,paving,-PI/2)
  // Upper beams, green and gold coffers. Keep the path behind the statues open.
  let count=large?7:5,bay=(w-.4)/count
  for(let j=0;j<count;j++)for(let k=0;k<3;k++){
   panel('莲花藻井',x+(j-(count-1)/2)*bay,top-.537,z+(k-1)*(d-.42)/3,bay-.07,(d-.42)/3-.08,coffer,PI/2)
  }
  for(let j of [-1,1]){
   let u=x+j*w*.317
   for(let k of [-1,1]){
    let zz=z+k*d*.217
    for(let n=0;n<3;n++){
     box(u,top-1.28+n*.235,zz,1.02+n*.68,.175,.57,n===1?gold:teal)
     box(u,top-1.18+n*.235,zz,.57,.151,1.12+n*.6,n===1?wood:wine)
    }
   }
   for(let p of [.21,.39,.66])box(u,top-1.4+p,z,.48,.084,d-.5,gold)
   box(u,top-1,z,.41,.81,d-.52,wood)
   let xx=x+j*(half-.23)
   for(let n=-2;n<=2;n++){
    let zz=z+n*d*.179
    panel('侧壁绣幡',xx,y+h*.514,zz,1.1,h*.67,silk,0,-j*PI/2)
    box(xx,y+.73,zz,.12,.095,d*.177,wood)
   }
  }
  for(let k of [-1,1]){
   let zz=z+k*d*.236
   box(x,top-.697,zz,w-.4,.34,.34,teal)
   for(let t of [-1,1])box(x,top-.707+t*.145,zz,w-.31,.038,.39,gold)
  }
  let span=mountain?w*.237:w*.84
  panel('经幔',x,y+h*.46,back+.21,span,h*.89,curtain)
  if(mountain)for(let s of sides)panel('经幔',x+s*w*.36,y+h*.46,back+.21,w*.26,h*.89,curtain)
  let base=mountain?z-1:z-d*.13,edge=base+d*(mountain?.17:.18),a=mountain?w*.59:w*.48
  let deck=y+(mountain?1.16:.95)
  panel('供案',x,deck+.012,base,a+.011,d*(mountain?.34:.36)+.012,tabletop,-PI/2)
  panel('香篆',x,deck+1.567,edge-.122,1.38,1.46,smoke,0,0,true)
  for(let n=0;n<4;n++)box(x,y+.125+n*.226,edge+.015,a+.015,.201,.098,n%2?wood:wall)
  for(let j=-4;j<=4;j++){
   let t=x+j*a*.108
   box(t,y+.45,edge+.082,a*.097,.56,.079,teal)
   box(t,y+.45,edge+.13,a*.088,.46,.041,wood)
   for(let k of [-1,1]){
    box(t,y+.45+k*.206,edge+.16,a*.087,.034,.03,gold)
    put('box',t+.081*k,y+.45,edge+.159,.192,.192,.036,gold,0,0,.785)
   }
  }
  for(let v of [.075,.138,.787,.881])box(x,y+v,edge+.112,a+.04,.039,.117,gold)
  for(let s of sides){
   let pos=x+s*w*(mountain?.263:.237),drop=top-.72,bh=h*.51
   panel('banner·垂幡',pos,drop-bh/2,base+.27,large?.84:.52,bh,silk)
   for(let k of [0,bh])box(pos,drop-k,base+.27,large?1.09:.71,.068,.09,gold)
   for(let j=-3;j<=3;j++)post(pos+j*(large?.112:.07),drop-bh-.144,base+.27,.019,.27,gold)
   for(let j of [0,1]){
    let zz=z+.184*d-j*d*.35,xx=x+s*w*.31,ly=top-(large?2.21:1.74)
    post(xx,(top+ly)/2,zz,.017,top-ly,gold);light(xx,ly,zz,large?1.16:.85)
   }
   let xx=x+s*a*.408,zz=edge-.44
   post(xx,deck+.18,zz,.199,.34,teal,'cup')
   ball(xx,deck+.352,zz,.224,.19,.224,teal)
   post(xx,deck+.528,zz,.109,.21,gold)
   for(let j=-2;j<=2;j++){
    let px=xx+j*.154,py=deck+1.21-.147*abs(j)
    line([xx,deck+.599,zz],[px,py,zz+.051],.017,0x62744a)
    for(let v=0;v<7;v++)put('ball',px+.098*cos(v*.9),py,zz+.051+.098*sin(v*.9),.065,.106,.057,j%2?0xffd8aa:0xdd8665,0,0,-.65*cos(v*.9))
   }
   // floor lamps flank the altar within the original collision envelope
   if(mountain)for(let j=0;j<3;j++){
    let u=x+s*(.136*a+j*.037*a),v=deck+.42+.065*j
    post(u,deck+.188,edge-.175,.042,.39,gold);post(u,v-.096,edge-.175,.117,.075,gold,'cup')
    ball(u,v,edge-.175,.05,.115,.05,0xffeb9e)
    panel('灯晕',u,v,edge-.102,.91,.91,gleam,0,0,true)
   }
   if(!mountain)for(let j=0;j<4;j++)panel('灯晕',x+s*(1.15+j*.65),y+1.72,edge+.09,1.44,1.44,gleam,0,0,true)
   // Kneeling mats and embroidered seams at ground height
   for(let j=0;j<(main?3:2);j++){
    let u=x+s*(1.59+j*1.45),v=edge+1.64
    post(u,y+.058,v,.51,.092,0x8d592a)
    post(u,y+.111,v,.453,.031,0xaf7840)
    post(u,y+.132,v,.368,.017,wine)
   }
  }
  // Incense vessel
  let cz=edge-.122
  post(x,deck+.066,cz,.314,.113,wood)
  ball(x,deck+.26,cz,.413,.212,.273,0x72512b)
  post(x,deck+.418,cz,.302,.062,gold)
  for(let i of [-1,0,1]){
   line([x+i*.038,deck+.406,cz],[x+i*.095,deck+.884,cz],.011,0xa35024)
   ball(x+i*.095,deck+.888,cz,.017,.024,.017,0xffbe55)
  }
  for(let s of sides)api.ring(x+s*.36,deck+.369,cz,.114,gold)
 }
 function study(x,z,w,d,h,dining){
  let y=plan.floor(x,z)
  for(let s of sides){
   let u=x+s*w*.25
   box(u,y+h-.365,z,.21,.35,d-.64,wood)
   post(u,y+h-1,z,.021,1.81,gold)
   light(u,y+h-1.36,z,.83)
   panel('banner·书斋',x+s*w*.397,y+h*.528,z-d/2+.21,.76,h*.61,silk)
  }
  if(!mountain){
   for(let k=-2;k<=2;k++){
    let u=x+k*.862
    post(u,y+1.16,z-.55,.154,.098,dining?0xf8d99c:teal,'cup')
    if(dining)ball(u,y+1.206,z-.55,.115,.039,.115,0xfff4d7)
    else for(let j=0;j<3;j++)box(u,y+1.128+.068*j,z-1.42,.581,.061,.373,j%2?0xdac495:teal,0,.09*j)
   }
  }
 }
 function build(){
  if(mountain){
   room(0,-14,25.5,19.4,7.12,'main');room(0,28,17,10,5.21);room(0,-50,21,16,5.9)
   study(-27,-5,15,10,4.8,true);study(-27,-22,14,11,4.27);study(27,-12,15,17,5.3)
  }else{
   room(0,-25,27,18,8.1,'main');room(0,9,18,11,5.6);room(0,-64,23,15,6.7);room(65,0,29,21,8.3)
   study(-32,-82,15,10,4.4,true);study(-32,-60,14,14,4.5);study(-32,-12,14,11,4.4)
  }
 }
 return {statue,build}
}
