 // A stand owns its geometry, goods and keeper. Build nearby streets on demand.
 const shops192=z.shops192=new Map(),paint192=new T.mat({vertexColors:true,side:2})
 function stand192(m){
  const {i,x,z:d,paint,kind}=m,rot=m.r*Math.PI/2
  const fire=['smith','fine'].includes(kind),dining=['diner','noodle','tea','inn'].includes(kind)
  const high=['inn','cloth','diner','depot'].includes(kind),shed=['fruit','veg','fish','farm','supply'].includes(kind)
  const dark=0x42241b,cedar=0x854525,light=0xe0a14f,brass=0xffce73,ink=0x28383e,plaster=0xe3c68b
  const h=1.09+(i%3)*.06,side=i%2?1:-1
  const g=batch(x,d,(b,c,r,rock)=>{
   const plank=(X,Y,Z,w,t,l,col=cedar)=>b(X,Y,Z,w,t,l,col)
   const beam=(X,Y,Z,w,t,l,col=dark)=>b(X,Y,Z,w,t,l,col)
   const lamp=(u,y,v)=>{
    c(u,y+.174,v,.014,.19,.014,dark)
    r(u,y,v,.156,.208,.156,0xcf3624)
    for(let s of [-1,1])c(u,y+s*.094,v,.098,.039,.098,brass)
    c(u,y-.158,v,.031,.1,.031,0xbd3825)
   }
   function roof(y,w,l,tile){
    for(let s of [-1,1]){
     for(let j=0;j<7;j++){
      const n=(j+.5)/7
      b(0,y+.336*(1-n)**1.4,l*n*s,w,.054,l/7+.028,tile,s*Math.atan(.47*(1-n)**.4/l))
     }
     for(let j=-11;j<=11;j++)b(j*w/23,y+.154,s*l*.5,.022,.028,l*1.04,tile===ink?0x4b6061:0x626963,s*.295)
     for(let a of [-1,1])for(let n=0;n<4;n++)
      b(a*(w*.5-.037),y+.021+n*n*.009,s*(l-.224+n*.094),.09,.07,.129,tile,-s*.13*n)
    }
    beam(0,y+.351,0,w+.123,.082,.086,ink)
    for(let s of [-1,1])b(s*(w*.5+.031),y+.401,0,.202,.064,.076,ink,0,0,s*.49)
   }
   plank(0,-.071,0,2.06,.27,1.58,0x776659)
   plank(0,.07,0,2.05,.05,1.61,0xaf7750)
   plank(0,h/2,-.69,1.94,h, .056,shed?cedar:plaster)
   for(let s of [-1,1]){
    for(let j of [-.68,.64]){beam(s*.946,h/2,j,.092,h,.092);c(s*.946,.178,j,.155,.193,.155,0x6c6459)}
    beam(0,h,s*.65,2.16,.117,.127)
    if(!shed){
     plank(s*.938,h*.49,-.142,.077,h-.095,1.052,plaster)
     for(let j=0;j<4;j++)beam(s*.978,.56,-.56+j*.258,.042,.86,.036)
    }
   }
   for(let q=-4;q<=4;q++)beam(q*.184,.53,-.638,.032,.919,.037)
   for(let y of [.29,.57,.83])beam(0,y,-.485,1.82,.044,.334)
   if(high){
    plank(0,h+.362,0,1.91,.714,1.35,plaster)
    for(let n=-2;n<=2;n++){
     beam(.398*n,h+.34,.69,.32,.412,.066)
     plank(.398*n,h+.34,.732,.251,.327,.027,0xffd383)
     for(let j=-1;j<=1;j++)beam(.398*n+.067*j,h+.34,.752,.021,.34,.026)
    }
    beam(0,h+.113,.804,2.16,.075,.321)
    roof(h+.68,2.29,.908,ink)
    b(0,h+.06,.84,2.24,.066,.551,ink,.184)
   }else if(!shed)roof(h+.069,2.32,1.02,i%2?ink:0x42565a)
   if(shed){
    for(let n=-6;n<=6;n++){
     const col=(n+i)%3?paint:0xffe6ae
     b(n*.172,h+.12,0,.174,.059,1.92,col,.164)
     b(n*.172,h-.083,.943,.173,.19,.032,col)
     r(n*.172,h-.175,.94,.171,.089,.033,col)
    }
   }
   beam(0,.203,.65,1.674,.288,.278)
   for(let j=-3;j<=3;j++)plank(j*.225,.207,.799,.213,.232,.023,paint)
   plank(0,.356,.649,1.82,.055,.35,light)
   if(!shed)for(let j of [-1,1])lamp(j*.802,h-.208,.799)
   else lamp(-.86,h-.31,.76)
   if(fire){
    const u=.659*side
    beam(u,1.03,-.256,.305,2.02,.332,0x574639)
    for(let j=0;j<4;j++)plank(u,1.74+.11*j,-.256,.377,.055,.399,0x887361)
    c(u,.452,.617,.43,.136,.412,ink)
    for(let j=0;j<5;j++)rock(u+.101*C192(j),.529,.62+.091*S192(j),.131,.147,.122,j%2?0xf56a22:0xffc241)
    beam(-u,.49,.59,.19,.225,.151,ink);beam(-u,.618,.59,.39,.06,.192,0x667882)
   }else if(kind==='cloth'){
    for(let j=0;j<7;j++)plank(-.73+j*.239,.69,-.285,.208,.741,.044,[0xcc7362,0xe3b44c,0x35736e,0x6e5c95][j%4])
   }else if(kind==='carpenter'||kind==='farm'||kind==='tackle'){
    for(let j=0;j<5;j++){
     b(-.734+.095*j,.59,.014,.037,.968,.042,light,0,0,.18)
     if(kind==='farm')beam(-.806+.093*j,.99,.049,.079,.102,.164,0x495963)
    }
    if(kind==='carpenter')for(let j=0;j<3;j++)c(.63,.151+j*.114,.048,.154,.72,.154,cedar,Math.PI*.5)
    if(kind==='tackle')for(let j=0;j<4;j++)r(.707,.461+j*.123,.292,.081,.099,.082,j%2?red:paper)
   }else if(kind==='herb'||kind==='seed'){
    for(let j=-3;j<=3;j++)for(let q=0;q<4;q++){
     plank(j*.25,.23+q*.206,-.393,.231,.186,.195,kind==='herb'?cedar:paint)
     r(j*.25,.23+q*.206,-.277,.044,.046,.039,brass)
    }
   }else if(dining){
    for(let j=0;j<(kind==='noodle'?5:3);j++)c(-.59,.398+j*.071,.608,.326,.065,.326,light)
    for(let j=-2;j<=2;j++)r(.29*j,.698,-.46,.151,.216,.151,paint)
   }else if(kind==='fish'){
    for(let j=0;j<5;j++)b(.174*j-.74,.692,-.031,.109,.286,.069,0x929e9d,0,0,.32)
    c(.581,.384,.661,.422,.142,.394,cedar);c(.581,.464,.661,.382,.018,.382,0x4695a2)
   }else{
    for(let q=0;q<3;q++){
     const u=.634*side
     if(kind==='depot'||kind==='supply')plank(u,.211+q*.22,.009,.43,.2,.39,q%2?light:cedar)
     else if(kind==='grain')r(u,.221+q*.183,.094,.462,.254,.32,0xddb97c)
     else for(let j=0;j<5;j++)r(u+.121*C192(j),.441+.046*q,.626+.103*S192(j),.117,.115,.118,kind==='veg'?0x74a436:0xe26232)
    }
   }
   // Facade silhouettes and fittings identify the trade even with the sign hidden.
   if(kind==='grain'){
    for(let n=-4;n<=4;n++){
     const x=.097*n
     b(x,h+.56,0,.026,.55,.027,light,0,0,-x)
     for(let q=0;q<4;q++)r(x*1.28,h+.71+q*.043,0,.071,.084,.049,brass)
    }
   }else if(kind==='seed'||kind==='herb'){
    for(const s of [-1,1]){
     const x=s*.86
     c(x,.435,.813,.202,.16,.13,kind==='seed'?0xbd5f35:0x364939)
     for(let n=-2;n<=2;n++)b(x+n*.041,.563+.05*(n%2),.823,.043,.203,.051,n%2?0x84a737:0x3c7c40,0,0,-n*.36)
     if(kind==='seed')r(x,.72,.825,.122,.11,.086,0xffcb28)
     else for(let j=0;j<3;j++)r(x-.17*s,.76+j*.083,.732,.095,.113,.093,0xb54925)
    }
   }else if(kind==='carpenter'||kind==='tackle'){
    for(let j=0;j<5;j++)b(-.85+j*.41,h+.34,0,.07,.07,1.58,kind==='carpenter'?cedar:0x636e35)
    if(kind==='tackle')for(let j=0;j<6;j++)r(-.6+j*.116,.995-Math.sin(j*.6)*.132,.955,.067,.067,.067,j%2?paper:red)
   }else if(kind==='fine'){
    for(let s of [-1,1]){
     b(0,1.66,.362,.084,.901,.052,0xbabeba,0,0,s*.931)
     b(.252*s,1.466,.365,.249,.046,.069,brass,0,0,s*.931)
    }
   }else if(kind==='cloth'){
    for(let s of [-1,1])for(let n=0;n<6;n++)b(.814*s,.46+n*.096,.864+.04*Math.sin(n),.167,.106,.022,n%3?paint:brass)
   }else if(kind==='depot'){
    for(let s of [-1,1])b(.71*s,h+.328,.835,.068,.736,.06,dark,0,0,s*.81)
   }else if(dining){
    const tones={noodle:0xbd552e,diner:0x992f29,tea:0x38734e,inn:0x354a60}
    for(let n=-3;n<=3;n++){
     const u=n*.183
     b(u,h-.189,.873,.173,.247,.025,tones[kind])
     b(u,h-.284,.889,.163,.025,.012,brass)
    }
    if(kind==='diner')for(let j=-1;j<=1;j++)lamp(.39*j,h+.41,.948)
   }else if(shed){
    const tone=kind==='veg'?0xa9d766:kind==='fruit'?0xff8a38:kind==='fish'?0x71b1c8:light
    for(let q=-1;q<=1;q++){
     const u=.854*q
     c(u,h+.165,0,.059,.61,.056,cedar)
     if(q)b(u-q*.132,h+.34,0,.252,.189,.044,tone)
    }
   }
  })
  g.name='铺面 · '+m.title;g.rotation.y=rot
  function S192(n){return Math.sin(n*2.39)}
  function C192(n){return Math.cos(n*2.39)}
  function sign(text,w,y,color){
   const cv=document.createElement('canvas');cv.width=512;cv.height=132
   const ctx=cv.getContext('2d')
   ctx.fillStyle=color;ctx.fillRect(0,0,512,132);ctx.lineWidth=6;ctx.strokeStyle='#e2b664';ctx.strokeRect(7,7,498,118)
   ctx.fillStyle='#ffeba8';ctx.textAlign='center';ctx.textBaseline='middle'
   ctx.font='bold 92px "Noto Serif CJK SC",serif';ctx.fillText(text,256,64,465)
   const map=new z.three.texture(cv);map.colorSpace='srgb';map.needsUpdate=true
   const obj=new T.Mesh(new z.three.plane(w,w*.258),new T.basic({map,side:2}));obj.position.set(0,y,high?1.156:1.045);g.add(obj);return obj
  }
  sign(m.title,1.192,h+.067,'#321d15')
  const board=sign('今日打烊',.938,.604,'#59261e')
  const door=new T.Mesh(geo[0],new T.mat({color:0x6e4028}));door.scale.set(1.81,.752,.042);door.position.set(0,.705,.412);g.add(door)
  const display=new T.Group();g.add(display)
  const ware=m.stock.filter(k=>k!=='bowl'&&k!=='wood'&&k!=='veg'&&k!=='rice')
  for(let n=0;n<3;n++){
   const k=ware[n%ware.length],mesh=goodsMesh192(T,k,paint192)
   const u=mesh.geometry.boundingBox,size=u.getSize(new T.obj().position)
   const scale=(kits192[k]?.[2]==='rod'?.55:.245)/Math.max(size.x,size.y,size.z)
   mesh.position.set(-.303+n*.303,.396-scale*u.min.y,.661);mesh.scale.setScalar(scale)
   display.add(mesh)
  }
  const who=folk.person({i:i+32,job:'掌柜',id:m.who})
  who.root.name='掌柜 · '+m.who
  who.root.scale.setScalar(.032+(i%4)*.001)
  const point=[m.x+.32*Math.sin(rot),m.z+.32*Math.cos(rot)]
  who.root.position.copy(v(x,d,.095));who.root.position.x+=T.scaleX*.32*Math.sin(rot);who.root.position.z+=T.scaleZ*.32*Math.cos(rot)
  group.add(who.root)
  const skull=who.root.getObjectByName('Head')
  if(skull){
   const band=new T.Mesh(new T.cylinder(.203,.215,.089,10),new T.mat({color:paint}))
   band.position.y=.211;skull.add(band)
   const top=new T.Mesh(geo[2],new T.mat({color:i%2?dark:paint}))
   top.position.y=.286;top.scale.set(.387,.133+.037*(i%3),.39);skull.add(top)
  }
  return {g,who,door,display,board,point,rot}
 }
 function shopTick(s,dt,t){
  for(const m of W.market192){
   let a=shops192.get(m.i)
   const dist=W.dist(s.pos,[m.x,m.z])
   if(!a&&dist>56)continue
   if(!a){a=stand192(m);shops192.set(m.i,a)}
   const {g,who,door,board,display,point,rot}=a
   g.visible=dist<54
   const open=W.open192(s,m)
   door.visible=board.visible=!open;display.visible=open&&dist<24
   who.root.visible=open&&dist<26
   if(!who.root.visible)continue
   const dx=s.pos[0]-point[0],dz=s.pos[1]-point[1]
   who.root.rotation.y=dist<2.6?Math.atan2(dx,dz):rot
   folk186(who,0,t*2+m.i,false,dist<2.6?'招呼':'清点',dt,f,point)
  }
 }
