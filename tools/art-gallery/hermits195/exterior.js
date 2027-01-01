 const landmarks195=[]
 W.tales195.forEach((q,i)=>q.sites.forEach(([x,d],j)=>{
  const y=f.floor(x,d),earth=[0xb68b58,0x927c57,0xa16743][i],moss=0x516533
  const mesh=batch(x,d,(b,c,r,k)=>{
   const foot=(a,z)=>((f.floor(x+a,d+z)??y)-y)/.082
   if(!j){
    for(let n=0;n<3;n++)k(.62+n*.12,.1,-.7-n*.16,.51,.28,.39,0x77705a)
    b(.74,.37,-.92,.91,.051,.47,0x67452a)
    for(let n=0;n<=2;n++)c(.46+n*.219,.461,-.95,.148,.165,.148,n===1?earth:0x575041)
    for(let n=0;n<3;n++)b(-.51+n*.14,.16,-1.03,.168,.34,.8,0x634224,.1,0,.03)
    b(-.76,.66,-.91,.068,1.67,.068,wood)
    b(-.76,1.29,-.9,.61,.296,.057,0x805132,0,.12,.08)
    for(let n=0;n<3;n++)b(-.91+n*.155,1.3,-.853,.075,.092,.03,0xffd88a,0,0,.79)
   }else if(j===1){
    const floor=.08
    b(0,floor-.31,-1.55,3.54,.62,2.1,0x635b4b)
    b(0,.086,-.47,1.02,.16,.51,0x89765a)
    b(0,.72,-1.54,3.33,1.36,1.88,earth)
    for(let a of [-1,1]){
     for(let m=0;m<6;m++)k(a*(.45+m*.226),.18,-.56,.36,.33,.23,0x696052,0,.21*m)
     b(1.63*a,.75,-.53,.1,1.55,.13,wood)
     b(.395*a,.66,-.52,.083,1.26,.11,wood)
     b(a*.98,.872,-.572,.642,.56,.105,0x382a1e)
     for(let t=-2;t<=2;t++)if(t!==i-2)b(a*.98+t*.119,.87,-.499,.037,.59,.056,wood,0,0,t===0?.12:0)
     for(let n of [-1,1])b(a*.98,.87+.294*n,-.49,.71,.043,.1,wood)
     for(let n=0;n<9;n++)b(a*(.5+n*.12),1.4,-1.55,.18,.89-n*.043,1.78,earth)
     for(let n=0;n<16;n++){
      if(a===1&&n>=7+i&&n<=9+i)continue
      const u=(n-7.5)*.242
      b(u,1.729,-1.55+a*.63,.24,.086,1.47,[0x746044,0x776045,0x8b724e][n%3],.43*a,0,.016*Math.sin(n))
      for(let t=-1;t<=1;t++)b(u+t*.076,1.738,-1.55+a*.63,.047,.115,1.49+.08*Math.sin(n*t),[0x5f4b31,0x877044,0x95764b][t+1],.43*a)
     }
    }
    b(0,2.067,-1.55,3.97,.145,.2,wood)
    b(0,1.36,-.49,3.64,.129,.15,wood)
    b(0,.68,-.54,.774,1.21,.146,0x231e18)
    for(let n=0;n<5;n++)b(-.324+.148*n,.65,-.439,.137,1.11,.056,n%2?0x68432b:0x593a29,0,0,n===3?.083:0)
    b(.02,.58,-.393,.76,.092,.054,0x825432,0,0,.17)
    for(let t=0;t<42;t++){
     const a=1.68*Math.sin(t*7.13)
     if(Math.abs(a)>.5)k(a,.304+.18*Math.sin(t*.61),-.59,.18,.185,.112,moss)
    }
    b(1.34,.234,-.048,.108,.103,1.64,wood,0,.37,.11)
    for(let n=0;n<5;n++)b(1.45,.32,-.47+n*.16,.59,.05,.083,oak,.5,.5,.69)
   }else{
    for(let a of [-1,1]){
     for(let m=0;m<15;m++){
      const u=a*(.78+(m%5)*.324),w=-.88-Math.floor(m/5)*.78+.22*Math.sin(m*3.6)
      const h=1.38+1.4*Math.cos((m%5)*.32)+.49*Math.sin(m*7.43+i)
      k(u,foot(u,w)*.55+h*.29,w,1.22,h,1.16,[0x615e52,0x6a695e,0x504f4a,0x777467][m%4],.17,a*.3*m,a*.2)
      if(m%3===0)k(u,h*.69,w+.21,1,.65,1.06,moss)
     }
     k(.57*a,1.67,-.94,1.61,1.46,1.6,0x56574d,.12,a*.53,a*.34)
     for(let m=0;m<9;m++)k(a*(.61+m*.112),.061,-.19+.45*Math.sin(m),.37,.27,.39,m%2?moss:0x756950)
    }
    k(0,2.17,-1.97,3.16,2.01,2.33,0x6c6d62,.22,.33,.07)
    k(0,1.006,-.649,1.71,2.57,.96,0x1b2425)
    k(0,.55,-.434,1.235,1.934,.93,0x101617)
    for(let n=0;n<11;n++)c(-.82+.153*n,1.826-.15*Math.sin(n),-.32,.026,.29+.3*Math.cos(n*4),.026,moss,0,0,.1)
   }
  })
  const beacon=batch(x,d,(b,c,r,k)=>{
   if(j===2)for(let n=0;n<5;n++)k(.68+.08*n,.186,-.014*n,.094,.27+.14*Math.sin(n*2),.12,q.tone,.18,0,.21*n)
   if(j===1)b(.026,.848,-.401,.172,.25,.034,0xe3c585,0,0,.26)
   if(!j)r(-.76,1.05,-.86,.13,.184,.131,0xffaf46)
  },true)
  const elder=j?null:folk.person({i:44+i,job:'街坊长者',id:q.who})
  if(elder){elder.root.scale.setScalar(.032);elder.root.position.copy(v(x,d-.42));group.add(elder.root)}
  landmarks195.push({x,d,mesh,beacon,elder})
 }))
 function update195(s,dt,t){
  for(const a of landmarks195){
   const {x,d,mesh,beacon,elder}=a,r=W.dist(s.pos,[x,d])
   mesh.visible=r<62;beacon.visible=r<38
   if(elder&&(elder.root.visible=r<40)){
    elder.root.rotation.y=r<3?Math.atan2(s.pos[0]-x,s.pos[1]-d+.42):0
    folk186(elder,0,t*1.3,false,r<2?'招呼':'',dt,f,[x,d-.42])
   }
  }
 }
