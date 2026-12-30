// One source of shape and colour for the world, icon and turntable.
const goods184=(()=>{
 const db=new Map(),icons=new Map()
 const pi=Math.PI,C=Math.cos,S=Math.sin
 function model(k){
  if(db.has(k))return db.get(k)
  const faces=[],cream=0xffe5a0,green=0x478138,leafGreen=0x9fc943,ochre=0xc78732,red=0xe84222,brown=0x713719
  const tri=(a,b,c,col)=>faces.push([a,b,c,col])
  const quad=(a,b,c,d,col)=>{tri(a,b,c,col);tri(c,d,a,col)}
  function lathe(x,y,z,rings,col,N=10,zs=1){
   const p=(j,i)=>[x+rings[j][0]*C(i*2*pi/N),y+rings[j][1],z+zs*rings[j][0]*S(i*2*pi/N)]
   for(let j=1;j<rings.length;j++)for(let i=0;i<N;i++)
    quad(p(j-1,i),p(j,i),p(j,i+1),p(j-1,i+1),rings[j][2]??col)
  }
  function bulb(x,y,z,r,c,h=r,d=r,N=9){
   lathe(x,y,z,Array.from({length:7},(_,i)=>[r*S(pi*i/6),-h*C(pi*i/6)]),c,N,d/r)
  }
  function tube(a,b,r,c,t=r,n=7){
   let [x,y,z]=a.map((v,i)=>b[i]-v),len=Math.hypot(x,y,z)
   if(len<1e-6)return
   x/=len;y/=len;z/=len
   const q=Math.hypot(x,z),u=q?[z/q,0,-x/q]:[1,0,0],v=[y*u[2],z*u[0]-x*u[2],-y*u[0]]
   const at=(p,r,j)=>p.map((b,i)=>b+r*(u[i]*C(j*2*pi/n)+v[i]*S(j*2*pi/n)))
   for(let j=0;j<n;j++){
    const A=at(a,r,j),B=at(b,t,j),D=at(a,r,j+1),E=at(b,t,j+1)
    quad(A,B,E,D,c);tri(a,A,D,c);tri(b,E,B,c)
   }
  }
  function leaf(x,y,z,a,l,h,w,c){
   const p=(t,b,d)=>[x+l*t*C(a)-S(a)*b,y+t*h+d,z+l*t*S(a)+C(a)*b]
   for(let side of [-1,1]){
    const b=side*w
    quad(p(0,0,0),p(.35,b,w*.24),p(.7,b*.83,w*.19),p(.5,0,w*.75),c)
    tri(p(.5,0,w*.75),p(.7,b*.83,w*.19),p(1,0,0),c)
   }
  }
  function crown(x,y,z,r,n=5,col=green){
   for(let j=0;j<n;j++)leaf(x,y,z,j*6.28/n,r,.32*r,r*.28,j%2?col:leafGreen)
  }
  function basket(r=.48){
   lathe(0,0,0,[[0,0],[r*.68,0],[r,.41],[r*.86,.4],[0,.22]],0xce8032)
   for(let j=0;j<4;j++)tube([0,.09+j*.103,0],[0,.115+j*.103,0],r*(.78+.077*j),brown,undefined,12)
  }
  function fish(x,y,z,l){
   bulb(x,y,z,l,0x5197a4,.43*l,.29*l)
   bulb(x+.11*l,y-.11*l,z+.03*l,.78*l,0xc0dfcd,.29*l,.28*l)
   for(let side of [-1,1]){
    bulb(x+.56*l,y+.093*l,z+side*.233*l,l*.09,0x13252b)
    tri([x-l*.7,y,z],[x-l*1.5,y+l*.46,z+side*.04],[x-l*1.46,y-l*.46,z+side*.04],0xdb6330)
   }
   tri([x-l*.4,y+.29*l,z],[x-l*.56,y+.73*l,z],[x+.15*l,y+.37*l,z],0xc75225)
  }
  const fruits={fruit:0xed471f,berry:0xe42d25,bayberry:0xab1841,peach:0xff9271,plum:0x9f3173,persimmon:0xf48013,pear:0xe8c146,haw:0xab1710}
  const greens={wild:0x65a532,shepherd:0x8baf37,purslane:0x34935a,toon:0xbb482b,teaLeaf:0x34713e,herb:0x2a8e72,roastTea:0x637228}
  const caps={springCap:[0xe79845,.2,.28],summerCap:[0xf6de8d,.265,.2],autumnCap:[0xae4321,.17,.24],winterCap:[0x895134,.14,.18],dryCap:[0x57322a,.095,.075]}
  const meals={bowl:0xfff6d7,greens:0x6eb642,eggs:0xffb901,soup:0xe0a358,mushRice:0x864125,nutRice:0xa64616,shootRice:0xf4ce68,gardenRice:0x389351,lotusSoup:0xde9b6a,brew:0x94a539}
  if(fruits[k]){
   const count=k==='haw'?4:k==='fruit'||k==='berry'?3:k==='plum'?2:1
   for(let j=0;j<count;j++){
    const r=count===1?.34:.212,a=j*6.28/count,x=count===1?0:.24*C(a),z=count===1?0:.245*S(a)
    let h=r*(k==='persimmon'?.78:k==='berry'?1.23:1)
    if(k==='berry'||k==='pear'){
     const pear=k==='pear'
     lathe(x,0,z,[[0,0],[r*(pear?.92:.48),h*.49],[r,h*(pear?.94:1.34)],[r*(pear?.39:.78),1.86*h],[0,2*h]],fruits[k])
     if(!pear)for(let m=0;m<8;m++)bulb(x+r*.83*C(m*2.4),h*(1.2+.24*S(m*2)),z+r*.83*S(m*2.4),.018,cream,.032)
    }else if(k==='peach'){
     for(const side of [-1,1])bulb(side*.1,.31,0,.262,side===1?0xff9169:0xffb578,.313,.316)
    }else if(k==='bayberry'){
     bulb(0,h,0,r*.96,fruits[k])
     for(let m=0;m<54;m++){const y=m/27-1,t=r*Math.sqrt(1-y*y);bulb(t*C(m*2.4),h+r*y,t*S(m*2.4),.067,m%3?0xc61e42:0x941131,.061,.068,5)}
    }else bulb(x,h,z,r,fruits[k],h)
    tube([x,h*1.79,z],[x+.05,h*2+.11,z],.024,brown,.015)
    if(['persimmon','berry'].includes(k))crown(x,h*1.9,z,r*.88,5)
    else leaf(x,h*2,z,j+2.56,.32,.12,.112,green)
   }
  }else if(greens[k]){
   const tea=k==='teaLeaf',dry=k==='roastTea',n=tea?5:dry?17:k==='toon'?10:k==='wild'?8:13
   for(let j=0;j<n;j++){
    const a=j*2.4,w=k==='purslane'?.117:k==='wild'?.146:tea?.087:.065
    const y=(dry?.05:.146)+j%3*.046
    tube([0,0,0],[.113*C(a),y,.113*S(a)],.018,k==='purslane'||k==='toon'?0xa63a24:0x84a73f,.011)
    leaf(.113*C(a),y,.113*S(a),a,(j%4*.047+.205)*(tea?.74:1),dry?.037:k==='purslane'?.078:tea?.57-j*.096:k==='toon'?j*.052:.146+.19*S(j),w,j%4||dry?greens[k]:leafGreen)
   }
   if(k==='herb'){tube([0,0,0],[0,.57,0],.018,green);for(let i=0;i<5;i++)bulb(.115*C(i*1.257),.6,.115*S(i*1.257),.105,0x9e64ce,.05);bulb(0,.62,0,.081,cream)}
   if(tea)tube([0,0,0],[0,.79,0],.03,0x89ae31,.01)
  }else if(k==='fern'){
   for(let j=0;j<3;j++)for(let i=0;i<7;i++){
    let a=j*2.1,p=i*.058,x=p*C(a),z=p*S(a)
    tube([x,i*.089,z],[(p+.058)*C(a),(i+1)*.089,(p+.058)*S(a)],.017,green)
    for(const d of [-1,1])leaf(x,i*.089,z,a+d*1.19,.24-i*.026,.11,.049,i%2?green:leafGreen)
   }
  }else if(caps[k]){
   const [color,h,y]=caps[k]
   for(const [x,z,f] of [[-.13,-.08,1.1],[.18,.123,.77]]){
    const H=y*f,w=f*(.287-y*.16)
    tube([x,0,z],[x,H+.033,z],f*.107,0xffdeb1,f*.07)
    lathe(x,H,z,[[0,0],[w,.01,cream],[w*.94,h*.53],[w*.67,h],[.01,h*1.2],[0,h*1.2]],color,11)
    if(k==='winterCap')for(let i=0;i<5;i++)leaf(x,H+h*1.236,z,i*1.257,w*.65,-.036,.023,cream)
    if(k==='autumnCap')tube([x,H*.48,z],[x,H*.55,z],f*.143,0xffce7a,f*.09)
    if(k==='springCap')for(let i=0;i<5;i++)bulb(x+w*.47*C(i*1.257),H+h*1.09,z+w*.47*S(i*1.257),.035,cream,.013)
   }
  }else if(k==='ear'){
   for(let i=0;i<9;i++){
    const a=i*2.4
    leaf(0,.018,0,a,.247,.134+.184*S(i*.86)**2,.19,i%2?0x4e2418:0x672f26)
    bulb(.22*C(a),.16+.18*S(i*.86)**2,.22*S(a),.116,0x381d1c,.058,.11)
   }
  }else if(['shoot','winterShoot'].includes(k)){
   let spring=k==='shoot'
   for(let j=0;j<5;j++){
    let y=j*(spring?.142:.089),r=(spring?.244:.303)-j*.043
    tube([0,y,0],[0,y+.162,0],r,j===4?green:spring?0x86a335:0xc08236,Math.max(.005,r-.072))
    leaf(0,y,0,2.4*j,r*1.2,.235,r*.75,spring?0x537739:0x87511d)
   }
   tube([0,spring?.704:.502,0],[0,spring?.89:.72,0],.083,spring?leafGreen:0x795431,.005)
  }else if(k==='grape'||k==='mulberry'){
   const grape=k==='grape'
   for(let i=0;i<(grape?16:26);i++){
    let r=grape?.133:.072,w=grape?.05+i*.011:.096
    bulb(w*C(i*2.4),.101+i*(grape?.034:.019),w*S(i*2.4),r,grape?(i%3?0x703dac:0x985bc3):i%3?0x361535:0x7c1639)
   }
   crown(0,.68,0,.31,4)
  }else if(['chestnut','pineNut','cone'].includes(k)){
   if(k==='cone'){
    for(let i=0;i<19;i++){let a=i*2.4,w=.163*S(.34+i*.141);bulb(w*C(a),.103+i*.033,w*S(a),.115,i%3?0x985127:0x66381f,.132,.11,6)}
    tube([0,.63,0],[.035,.84,0],.043,brown)
   }else for(let j=0;j<(k==='chestnut'?3:8);j++){
    let a=j*2.4,x=.23*C(a),z=.23*S(a)
    if(k==='chestnut')lathe(x,0,z,[[0,0],[.168,.022],[.185,.097,0xeab264],[.192,.21],[.143,.309],[.021,.392],[0,.42,cream]],j%2?0x8e3516:0xa44b1e,10,.87)
    else bulb(x,.142+(j%2)*.045,z,.067,j%2?cream:0xdca562,.142,.079)
   }
  }else if(k==='pod'||k==='lotus'){
   let pod=k==='pod'
   if(pod){tube([-.094,0,0],[0,.31,0],.041,green);tube([0,.29,0],[0,.56,0],.11,0x628722,.356)}
   else{tube([0,.06,0],[0,.39,0],.34,0xcd904e);tube([0,.39,0],[0,.41,0],.332,cream)}
   for(let j=0;j<8;j++)bulb(j?.219*C(j*.898):0,pod?.567:.414,j?.219*S(j*.898):0,.059,pod?0xc4d557:0x98592c,pod?.048:.01)
  }else if(k==='yam'){
   for(const side of [-1,1]){const a=[side*.1,.104,-.345],b=[side*.185,.153,.32];tube(a,b,.101,0xb88753,.147);for(let i=0;i<5;i++)tube([side*(.1+.017*i),.15,i*.119-.29],[side*(.31+.048*S(i)),.06,i*.119-.35],.015,0x875232,.004);tube(b,[b[0],.154,.33],.119,0xffefd1)}
  }else if(k==='clam'){
   bulb(0,.105,0,.43,0x253f4a,.117,.302)
   bulb(0,.173,0,.404,0xecd4ad,.065,.271)
   const fold=faces.length
   bulb(0,.19,0,.422,0x365468,.108,.299)
   bulb(0,.139,0,.402,0x91bec5,.079,.271)
   for(let j=-3;j<=3;j++)tube([0,.069,-.145],[j*.098,.094,.136],.012,0xffe3b8)
   const seen=new Set()
   for(let i=fold;i<faces.length;i++)for(let j=0;j<3;j++){
    const v=faces[i][j]
    if(seen.has(v))continue
    seen.add(v)
    const y=v[1]-.18,z=v[2]+.222
    v[1]=.18+y*.32+z*.947;v[2]=-.222+z*.32-y*.947
   }
   bulb(.068,.291,.076,.113,0xfff7d9)
   bulb(.046,.347,.15,.038,0xffffff)
  }else if(k==='caltrop'){
   bulb(0,.2,0,.276,0x521f27,.173,.187)
   for(const side of [-1,1])tube([.17*side,.169,0],[.459*side,.369,0],.141,0x722632,.008)
  }else if(k==='osmanthus'){
   crown(0,.088,0,.45,6)
   for(let i=0;i<7;i++){let a=i*2.4,x=.22*C(a),z=.22*S(a);for(let j=0;j<4;j++)bulb(x+.067*C(j*1.57),.21+.046*(i%3),z+.067*S(j*1.57),.058,j%2?0xffbb14:0xffdb5a,.029,.061,6)}
  }else if(k==='honey'){
   for(let j=0;j<7;j++){
    let x=j?.235*S(j*pi/3):0,z=j?.235*C(j*pi/3):0
    tube([x,0,z],[x,.192,z],.142,0xf5b324,undefined,6)
    tube([x,.192,z],[x,.202,z],.103,0xbc6410,undefined,6)
   }
  }else if(k==='rock'||k==='rot'){
   for(let j=0;j<5;j++)bulb(.22*C(j*2.4),.11+j*.02,.22*S(j*2.4),.203,k==='rock'?(j%2?0x708698:0x9aa6b1):0x73542f,k==='rock'?.21:.11,.196,5)
   if(k==='rot')crown(0,.328,0,.229,3)
  }else if(k==='fish')fish(0,.178,0,.38)
  else if(k==='egg'){for(let j=0;j<3;j++)bulb(.19*C(j*2.094),.215,.19*S(j*2.094),.159,j===1?0xf2c295:0xffebc4,.224)}
  else if(k==='veg'){crown(0,.16,0,.42,8);bulb(0,.277,0,.28,0xc5dc67,.313);crown(0,.46,0,.35,5)}
  else if(k==='rice'||k==='letter'||k==='seed'||k==='grain'){
   const grain=k==='grain'||k==='seed'
   lathe(0,0,0,[[0,0],[.282,.01],[.394,.19],[.333,.489],[.25,.54],[0,.533]],k==='letter'?0xffeed2:k==='seed'?0x729345:0xcb944b)
   tube([0,.413,0],[0,.465,0],.37,k==='letter'?red:brown)
   for(let i=0;i<24;i++)bulb(.26*S(i*2.4)*Math.sqrt(i/24),.594-i*.002,.26*C(i*2.4)*Math.sqrt(i/24),grain?.046:.056,k==='grain'?ochre:k==='seed'?brown:0xfff6d5,.046,.079,6)
   if(k==='letter')tube([-.124,.23,.318],[.118,.36,.318],.052,cream)
   if(k==='grain')for(let i=0;i<3;i++){
    const x=.142*(i-1)
    tube([0,.48,0],[x,.823,0],.012,ochre)
    for(let j=0;j<4;j++)bulb(x+.03*(j%2?1:-1),.712+j*.055,0,.033,cream,.053,.028,6)
   }
   if(grain)crown(0,.609,0,.176,3)
  }else if(['wood','free','branch','log','bamboo','fence184'].includes(k)){
   const big=k==='log',fine=k==='branch'||k==='free',fence=k==='fence184',r=big?.116:fine?.034:.066,bam=fence||k==='bamboo'
   const num=fence?5:big?3:k==='free'?4:7
   for(let j=0;j<num;j++){
    let x=fence?j*.17-.34:j===0?0:1.82*r*C(j*2.4),y=fence?0:.21+(j===0?0:1.64*r*S(j*2.4)),d=fence?0:.412-j%3*.051
    const A=[x,y,-d],B=[x+(fine?.188*S(j):0),y+(fence?.688:fine?.2:0),d]
    tube(A,B,r,bam?0x6d982d:j%2?0x914523:brown)
    tube(B,[B[0],B[1]+(fence?.01:0),B[2]+(fence?0:.012)],r*.81,cream)
    if(bam&&!fence)for(let z of [-.173,.147])tube([x,y,z],[x,y,z+.029],r*1.1,0xb7bd4c)
    if(fine)tube([x,y+.1,0],[x-.132,y+.276,.18],.026,ochre,.009)
   }
   if(fence)for(let y of [.14,.49])tube([-.442,y,.07],[.442,y,.07],.046,ochre)
   if(k==='branch')tube([-.28,.124,-.32],[.307,.22,.36],.035,brown,.024)
   if(k==='wood'||k==='free')for(let z of [-.17,.17])tube([0,.21,z],[0,.21,z+.036],r*(k==='free'?2:3),ochre)
  }else if(k==='reed'||k==='thatch'||k==='mat184'){
   if(k==='thatch')for(let i=0;i<21;i++){
    const x=.24*C(i*2.4),y=.183*S(i*2.4)
    tube([x,.22+y,-.36],[x*.58,.236+y*.78,.371],.042,0xe1a532,.019)
   }
   for(let i=0;i<15;i++){
    let x=(i-7)*.048,a=k==='mat184',reed=k==='reed',y=a?.041:reed?.58+.143*S(i):.35
    tube([x,0,-.31],[x*(a?1:.68),y,.31],.028,i%2?ochre:0xe7c163)
    if(reed)bulb(x*.68,y+.03,.31,.042,cream,.136,.039,6)
   }
   for(let z of [-.184,.184])tube([-.389,k==='mat184'?.063:.222+z*.6,z],[.389,k==='mat184'?.063:.222+z*.6,z],.024,brown)
  }else if(k==='basket184'){
   basket();for(let j=0;j<10;j++)tube([.435*C(j*pi/10),.386+.478*S(j*pi/10),0],[.435*C((j+1)*pi/10),.386+.478*S((j+1)*pi/10),0],.035,brown)
  }else if(k==='cake'||k==='sweet'||k==='dryFruit'){
   basket(.397)
   for(let i=0;i<6;i++){
    const x=.22*C(i*1.047),z=.22*S(i*1.047)
    if(k==='cake'){tube([x,.39,z],[x,.56,z],.135,0xffdb84,undefined,6);bulb(x,.57,z,.045,ochre,.021)}
    else bulb(x,.48,z,.127,k==='sweet'?0xe5770e:0x9d3b20,k==='sweet'?.122:.045)
   }
  }else if(k==='flowerWine'||k==='fruitWine'){
   lathe(0,0,0,[[0,0],[.23,0],[.33,.37],[.29,.53],[.138,.641],[.147,.754],[.189,.767],[0,.798]],k==='flowerWine'?0xb06424:0x5a364f)
   tube([0,.714,0],[0,.823,0],.208,k==='flowerWine'?ochre:red,.15)
   if(k==='flowerWine'){
    tube([0,.54,0],[0,.748,0],.146,0xb8843d,.124)
    for(let i=0;i<6;i++)bulb(.116*C(i*1.047),.362+.1*S(i*1.047),.346,.052,0xffbe25,.055,.035,6)
   }
   bulb(0,.365,.331,.147,k==='flowerWine'?cream:red,.15,.014)
  }else if(meals[k]){
   const tea=k==='brew',soup=k==='lotusSoup'||k==='soup'
   lathe(0,0,0,[[0,0],[.18,.01],[.21,.091],[.375,.202],[.459,.429],[.414,.434,cream],[.4,.376],[0,.375]],tea?0x418578:soup?0x994322:0x36778a)
   tube([0,.362,0],[0,.402,0],.413,tea||soup?meals[k]:0xffefd3,undefined,12)
   if(k==='soup')fish(0,.462,0,.247)
   else if(tea)leaf(0,.414,0,.7,.223,.022,.067,green)
   else if(k==='eggs'){bulb(0,.435,0,.287,0xfffbda,.072);bulb(0,.479,0,.148,0xffb51c,.083)}
   else for(let i=0;i<11;i++){
    const x=.098*Math.sqrt(i)*C(i*2.4),z=.098*Math.sqrt(i)*S(i*2.4)
    bulb(x,.478-i*.005,z,.097,i%4?meals[k]:cream,k==='lotusSoup'?.027:.079,.095,7)
    if(k==='greens'&&i===0)bulb(.046,.553,.05,.149,0x91bb43,.085)
    if(k==='gardenRice'&&i%3===0)tube([x,.54,z],[x+.071,.59,z],.049,0xe86821)
    if(k==='gardenRice'||k==='greens')leaf(x,.506,z,i,.129,.066,.056,i%2?leafGreen:green)
    if(k==='shootRice'&&i%3===0)tube([x,.5,z],[x+.06,.677,z],.079,ochre,.012)
    if(k==='mushRice'&&i%3===0)bulb(x,.557,z,.118,brown,.059)
    if(k==='nutRice'&&i%3===1)lathe(x,.5,z,[[0,0],[.125,.046],[.104,.103],[.024,.168],[0,.186,cream]],0xb8631d,8)
    if(k==='lotusSoup'&&i===0)for(let j=0;j<6;j++)bulb(.123*C(j*1.047),.547,.123*S(j*1.047),.032,brown,.012)
   }
  }else throw Error('缺少物品模型 '+k)
  db.set(k,faces);return faces
 }
 // Orthographic miniature. A shared depth buffer keeps leaves, handles
 // and overlapping fruit readable without creating another WebGL context.
 function render(k,angle=-.48,N=112,canvas=document.createElement('canvas')){
  canvas.width=canvas.height=N
  const ctx=canvas.getContext('2d'),img=ctx.createImageData(N,N),pixels=img.data
  const zbuf=new Float32Array(N*N).fill(-Infinity)
  let l=Infinity,r=-Infinity,t=Infinity,u=-Infinity
  const sin=S(angle),cos=C(angle)
  function project([x,y,z]){
   const X=x*cos-z*sin,Z=x*sin+z*cos,Y=Z*.54-y*.84
   l=Math.min(l,X);r=Math.max(r,X);t=Math.min(t,Y);u=Math.max(u,Y)
   return [X,Y,Z*.84+y*.54]
  }
  const faces=model(k).map(([a,b,c,h])=>[project(a),project(b),project(c),h])
  const scale=N*.87/Math.max(r-l,u-t)
  for(const f of faces){
   for(let j=0;j<3;j++){
    const v=f[j]
    v[0]=(v[0]-(l+r)/2)*scale+N/2;v[1]=(v[1]-(t+u)/2)*scale+N/2;v[2]*=scale
   }
   const [[x,y,z],[a,b,c],[d,e,g],col]=f
   const A=a-x,B=b-y,D=d-x,E=e-y,det=A*E-B*D
   if(Math.abs(det)<.001)continue
   const nx=(B*(g-z)-E*(c-z))/det,ny=(D*(c-z)-A*(g-z))/det
   const light=.67+.49*Math.max(0,(.6-.36*nx-.71*ny)/Math.hypot(nx,ny,1))
   const xmax=Math.ceil(Math.max(x,a,d)),ymax=Math.ceil(Math.max(y,b,e))
   for(let j=Math.floor(Math.min(y,b,e));j<=ymax;j++)for(let i=Math.floor(Math.min(x,a,d));i<=xmax;i++){
    const m=((i-x)*E-(j-y)*D)/det,n=((j-y)*A-(i-x)*B)/det
    if(m<0||n<0||m+n>1)continue
    const depth=z+m*(c-z)+n*(g-z),idx=j*N+i
    if(depth<=zbuf[idx])continue
    zbuf[idx]=depth
    pixels[idx*4]=(col>>16)*light;pixels[idx*4+1]=(col>>8&255)*light
    pixels[idx*4+2]=(col&255)*light;pixels[idx*4+3]=255
   }
  }
  ctx.putImageData(img,0,0)
  return canvas
 }
 function icon(k){if(!icons.has(k))icons.set(k,render(k).toDataURL());return icons.get(k)}
 return {model,render,icon}
})()
function sceneGoods184(T,z,W,v){
 const meshes=new Map(),ob=new T.obj(),mat=new T.mat({vertexColors:true,side:2})
 function make(k){
  const pos=[],color=[],g=new l5()
  let low=Infinity
  for(const [a,b,c,h] of goods184.model(k)){
   const tone=new F1(h)
   for(const pt of [a,b,c]){
    low=Math.min(low,pt[1]);pos.push(...pt);color.push(tone.r,tone.g,tone.b)
   }
  }
  g.setAttribute('position',new W1(pos,3));g.setAttribute('color',new W1(color,3));g.computeVertexNormals()
  g.translate(0,-low,0)
  const inst=new T.inst(g,mat,W.plots[k].length)
  inst.count=0;inst.frustumCulled=false;inst.userData.noDye=true
  z.group.add(inst);meshes.set(k,inst)
  return inst
 }
 let last,x=Infinity,y=Infinity,before
 return (s,a,u)=>{
  const rows=W.scatter(s),hit=a&&W.forage(a.id)&&u>=.48?a:null
  if(last===rows&&s.used===before&&!hit&&Math.hypot(s.pos[0]-x,s.pos[1]-y)<1.1)return
  last=hit?null:rows;x=s.pos[0];y=s.pos[1];before=s.used
  for(const m of meshes.values())m.count=0
  for(const {k,j,p} of rows.all){
   const d=Math.hypot(x-p[0],y-p[1])
   if(d>=26||W.spent(s,k,j)||hit?.id===k&&hit.j===j)continue
   const inst=meshes.get(k)||make(k)
   ob.position.copy(v(...p,.012))
   ob.rotation.y=2.4*j
   const size=['reed','bamboo','branch','fern'].includes(k)?.52:.414
   ob.scale.setScalar(.082*size*Math.min(1,(26-d)/6))
   ob.updateMatrix();inst.setMatrixAt(inst.count++,ob.matrix)
  }
  for(const m of meshes.values()){m.visible=m.count>0;if(m.visible)m.instanceMatrix.needsUpdate=true}
 }
}
