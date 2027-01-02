 const sty196=batch(...W.pen196,(b,c,r,k)=>{
  b(0,.026,0,1.98,.067,1.54,0x77553a)
  for(const x of [-.93,0,.93])for(const d of [-.72,.72]){
   c(x,.37,d,.106,.76,.105,0x583929)
   c(x,.76,d,.09,.015,.09,0xb18a5d)
  }
  for(const h of [.22,.48])for(const j of [-1,1]){
   b(j*.93,h,0,.065,.09,1.45,0x865330)
   b(0,h,j*.72,1.91,.094,.056,0x84532f)
  }
  for(let j=0;j<39;j++)b(-.43+.33*Math.sin(j*3),.067+j*.0006,-.17+.28*Math.sin(j*5),.33,.012,.034,j%2?0xb58a43:0xbba16c,0,j)
  for(const x of [-.9,-.08])c(x,.58,-.64,.072,1.16,.072,0x5b4129)
  for(let i=0;i<20;i++)b(-1+i*.054,1.046,-.37,.078,.096,.94,i%3?0x937244:0xa98954,.24)
  for(const x of [.33,.74])b(x,.16,.41,.054,.21,.38,0x5b3d2c)
  for(const d of [.25,.57])b(.54,.16,d,.43,.21,.045,0x906342)
 })
 const pig196=batch(...W.pen196,(b,c,r,k)=>{
  const hide=0xd79c7c,black=0x493733
  r(0,.342,0,.92,.494,.52,hide);r(-.218,.377,.006,.48,.466,.529,black)
  r(.397,.36,0,.456,.443,.47,hide);r(.61,.316,0,.17,.155,.238,0xba735e)
  for(let j of [-1,1]){
   r(.684,.334,j*.057,.019,.045,.036,black)
   r(.517,.412,j*.169,.053,.054,.058,0x231914)
   k(.355,.558,j*.146,.194,.215,.126,j<0?black:0xc78167,j*.43,0,-.31)
   for(let x of [-.267,.236]){
    c(x,.196,.134*j,.111,.237,.104,hide)
    c(x,.091,.134*j,.106,.068,.107,black)
   }
  }
  for(let i=0;i<14;i++)r(-.47+.053*Math.cos(i*.48),.43+.054*Math.sin(i*.48),.012*i,.041,.04,.04,hide)
 })
 const westBank196=batch(...W.water196,(b,c)=>{
  c(0,.208,0,.439,.41,.439,0x69402c)
  for(let y of [.09,.358])c(0,y,0,.449,.037,.449,0x362b24)
  c(0,.412,0,.378,.02,.378,0x699693)
  c(-.29,.43,0,.061,.86,.061,0x69452c)
  b(-.29,.743,0,.36,.19,.048,0xc0a069,0,.17)
 })
 function yard196(s,t){
  const e=s.estate196
  westBank196.visible=!!e.west&&W.dist(s.pos,W.west196)<65
  sty196.visible=!!e.pen&&W.dist(s.pos,W.pen196)<65
  pig196.visible=sty196.visible&&!!e.pig
  if(!pig196.visible)return
  const size=.57+.08*e.feeds
  pig196.scale.set(T.scaleX*size,.082*size*(1+.012*Math.sin(3*t)),T.scaleZ*size)
  pig196.position.copy(v(...W.pen196,.06*(1-size)))
  pig196.position.x+=T.scaleX*(-.16+.12*Math.sin(t*.61))
  pig196.rotation.y=-.37+.21*Math.sin(t*.93)
 }
