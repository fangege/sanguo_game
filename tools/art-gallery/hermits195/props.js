  // Worn fittings and evidence of the craft practiced at each site.
  const pot195=(x,y,d,w,clay)=>{
   ball(x,y+.34*w,d,w*.77,w*.79,w*.77,clay)
   cyl(x,y+.691*w,d,w*.49,.146*w,w*.49,bark)
   cyl(x,y+.789*w,d,w*.55,.08*w,w*.55,clay)
   cyl(x,y+.833*w,d,w*.44,.027*w,w*.44,0x211c19)
  }
  if(!cave){
   for(let m=0;m<92;m++){
    const x=(rand()-.5)*8.6,d=(rand()-.5)*6.8
    if(Math.abs(x)<2.78&&Math.abs(d)<2.34)continue
    stone(x,.061,d,.06+rand()*.258,.026,.13+rand()*.15,[0x735039,0xae7541,0x806332,0x645433][m%4],.12,m,.17)
   }
   for(let m=0;m<8;m++){
    let x=m*.145-2.55
    box(x,.043,1.96,.135,.03,1.26,[0xb08749,0x9c7042,0xc79954][m%3],0,0,.03)
   }
   for(const z1 of [1.46,2.38])box(-2.04,.063,z1,1.19,.018,.036,0x563623)
   const shelfX=-left*3.85
   for(const x of [shelfX-.53,shelfX+.53])box(x,.92,-2.62,.092,1.84,.113,bark)
   for(let n=0;n<3;n++){
    box(shelfX,.18+n*.63,-2.64,1.35,.094,.72,oak)
    for(let k=0;k<3;k++)pot195(shelfX+(k-1)*.39,.246+n*.63,-2.61,.36+rand()*.11,[0x916045,0x395d55,0xb47c49][(k+n)%3])
   }
   for(let k=0;k<3;k++){
    let x=left*(.59+.35*k)
    box(x,.186,-3.04,.23,.49,.21,bark,0,.11,k*.1)
    box(x,.51,-3.04,.042,.28,.046,dark)
   }
   if(i===0){
    box(0,2.341,-2.96,2.77,.054,.081,bark)
    for(let n=-2;n<=2;n++){
     let x=n*.49
     cyl(x,2.071,-2.937,.025,.56,.025,bone)
     for(let k=-3;k<=3;k++)ball(x+k*.042,1.629+.046*Math.abs(k),-2.969+.1*rand(),.134,.677,.094,k%2?0x637237:0x495025,.17,0,k*.171)
     cyl(x,1.872,-2.94,.131,.079,.13,0x972e21)
    }
   }else if(i===1){
    for(let n=0;n<12;n++){
     const x=-1.195+.163*n,h=1.13+.83*rand()
     cyl(x,h*.5,-3,.134,h,.134,n%2?0xae854a:0x876135,0,0,.25)
     cyl(x-.12,h*.77,-3,.142,.051,.14,0x583825,0,0,.25)
    }
   }else{
    for(let n=0;n<5;n++)pot195(1.47-.43*n,.069,-2.89,.52+rand()*.74,n%2?0x7d4630:0x377b75)
    for(let n=0;n<14;n++)stone(1.3+rand(),.109,-2.55+rand()*.45,.195,.122,.31,n%3?0x945037:0x4f9891,rand(),rand()*4)
   }
  }else{
   for(let k=0;k<118;k++){
    let x=(rand()-.5)*8.7,d=(rand()-.5)*7.05
    if(Math.abs(x)<3.3&&Math.abs(d)<2.6)continue
    stone(x,.078,d,.09+rand()*.34,.146+rand()*.19,.22+rand()*.33,[0x485f55,0x2a403b,0x586365][k%3],0,k)
   }
   if(i===0){
    for(let n=0;n<7;n++)box(.29+n*.075,1.28,-3.087,.076,2.52-rand()*.21,.06,n%2?0x80afa7:0x569b9c,-.139,0,0)
    for(let m=0;m<14;m++)ball(.17+rand()*.77,.15,-2.82+rand()*.25,.24,.14,.15,0x9bbdb3)
   }else if(i===1){
    for(let m=0;m<8;m++){
     const x=(m-3.5)*.37,h=1.21+m*.17
     stone(x,h*.4,-3.12,.486,h,.476,[0x536d7f,0x758993,0x4a6973][m%3])
     box(x,h*.76,-2.94,.173,.077,.025,q.tone,0,0,0,true)
    }
   }else{
    for(let n=0;n<4;n++)for(let m=0;m<8;m++)
     box(-1.32+.366*m+.07*(n%2),.12+n*.219,-2.93,.35,.208,.271,m%2?0x964832:0x683b2d)
    for(let n=0;n<4;n++)pot195(-.8+.54*n,.951,-2.94,.575,n===2?0x70af9e:0xae6040)
   }
  }
