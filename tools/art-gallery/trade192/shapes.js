  function shopArt(){
   if(!(kits192[k]||packs192[k]||bites192[k]))return false
   const iron=0x516273,gold=0xf2bc59,edge=0xdce9e4,teal=0x21786e,oak=0xa35025
   const box=(x,y,d,w,h,l,c)=>{
    const a=w/2,b=h/2,e=l/2,p=(i,j,n)=>[x+i*a,y+j*b,d+n*e]
    for(const s of [-1,1]){
     quad(p(-1,-1,s),p(1,-1,s),p(1,1,s),p(-1,1,s),c)
     quad(p(-1,s,-1),p(1,s,-1),p(1,s,1),p(-1,s,1),c)
     quad(p(s,-1,-1),p(s,-1,1),p(s,1,1),p(s,1,-1),c)
    }
   }
   if(kits192[k]){
    const slot=kits192[k][2],rank=Number(k.at(-1)),metal=[iron,iron,0x35808a,0x263e5a][rank]||iron
    if(slot==='pail'){
     const classic=k==='can1'
     lathe(0,-.43,0,[[0,0],[.15,0],[.19,.31],[.17,.31],[.16,.27],[0,.27]],classic?oak:metal,12)
     for(const y of [-.38,-.16])tube([0,y,0],[0,y+.024,0],y<-.2?.171:.191,classic?iron:gold)
     tube([0,-.166,0],[0,-.155,0],.158,0x52bad9)
     for(const i of [-1,1])tube([i*.18,-.21,0],[i*.12,0,0],.017,iron)
     tube([-.135,0,0],[.135,0,0],.027,oak)
     if(!classic){
      tube([0,-.34,.113],[0,-.13,.495],.068,metal,.033)
      tube([0,-.13,.495],[0,-.079,.588],.04,gold,.107)
      for(let j=-1;j<2;j++)bulb(.046*j,-.076,.591,.011,iron)
     }
    }else if(slot==='seedbag'){
     lathe(0,-.42,0,[[0,0],[.04,0],[.035,.25],[.185,.41],[.155,.41],[0,.38]],oak,8)
     tube([-.23,0,0],[.23,0,0],.026,brown)
     for(let i=0;i<8;i++)bulb(.1*C(i),-.044,.1*S(i),.031,gold)
     tube([0,-.32,-.13],[0,-.32,.13],.103,iron,undefined,10)
    }else if(k==='saw192'){
     box(0,.23,0,.49,.136,.04,edge)
     for(let j=0;j<12;j++)tube([-.222+.04*j,.17,0],[-.234+.04*j,.095,0],.021,iron,.002,4)
     for(let i of [-1,1])tube([i*.24,-.05,0],[i*.24,.34,0],.035,oak)
     box(0,.314,0,.514,.056,.055,brown)
     tube([-.24,0,0],[.24,0,0],.025,brown)
    }else if(slot==='rod'){
     for(let j=0;j<7;j++){
      tube([0,j*.28-.16,0],[0,j*.28+.12,0],.045-.005*j,j%2?teal:0x588043,.041-.005*j)
      tube([0,j*.28+.094,0],[0,j*.28+.12,0],.05-.005*j,gold)
     }
     tube([0,1.8,0],[.39,.83,0],.007,cream)
     bulb(.39,.82,0,.035,red,.11)
    }else{
     const len=slot==='hoe'?1.26:slot==='knife'?.53:.98
     tube([0,-.16,0],[0,len-.16,0],.036,rank===3?0x74312b:oak,.028)
     for(let j=0;j<rank+1;j++)tube([0,.034*j-.125,0],[0,.034*j-.1,0],.041,j%2?gold:teal)
     const y=len-.255
     tube([0,y-.103,0],[0,y+.077,0],.052,metal)
     if(slot==='axe'){
      const w=.103+rank*.017
      box(-.045,y,0,.213,.143,.098,metal)
      for(let j=0;j<5;j++){
       const z=.06+j*.045
       box(z,y-z*.15,0,.055,w+z*.74,.089-j*.013,j===4?edge:metal)
      }
      bulb(.073,y,.047,.03,gold)
     }else if(slot==='pick'){
      for(const i of [-1,1])for(let j=0;j<5;j++){
       const step=n=>[i*n*(.065+.004*rank),y-.005*n*n,0]
       tube(step(j),step(j+1),.065-.012*j,j===4?edge:metal,.053-.012*j,5)
      }
     }else if(slot==='hoe'){
      box(.142,y,0,.342,.05,.083,metal)
      for(let j=0;j<4;j++)box(.22+.044*j,y-j*.026,0,.062,.047,.09+rank*.046+j*.036,j===3?edge:metal)
     }else for(let j=0;j<11;j++){
      const pt=n=>[(.174+.035*rank)*(1-C(n*.254)),y+.165*S(n*.254)-.012*n,0]
      tube(pt(j),pt(j+1),.056-j*.004,metal,.052-j*.004,5)
      const [x,t]=pt(j);tube([x,t-.053+.004*j,0],pt(j+1),.016,edge,.008)
     }
    }
   }else if(packs192[k]){
    const n=packs192[k][0]/8,main=[0,0,0x9c5b32,teal,0x3c5176][n]
    box(0,.25,0,.51,.5,.248,main);box(0,.41,.13,.55,.229,.042,main)
    for(let i of [-1,1]){
     box(.173*i,.26,.159,.05,.495,.026,brown)
     box(.173*i,.28,.181,.076,.056,.035,gold)
     if(n>=3)box(.29*i,.14,.012,.09,.204,.195,oak)
    }
    tube([-.302,.557,0],[.302,.557,0],.074,cream)
    if(n===4)bulb(0,.166,.178,.098,red)
   }else if(k==='bun192'){
    for(let i=-1;i<=1;i++){
     let x=i*.237,d=i?0:.18
     bulb(x,.144,d,.191,0xffefc6,.152)
     for(let j=0;j<8;j++)tube([x+.124*C(j*.79),.231,d+.124*S(j*.79)],[x,.301,d],.037,0xf5c580,.015)
    }
   }else if(k==='cake192'){
    for(let j=0;j<3;j++)tube([j*.044,j*.084,0],[j*.044,j*.084+.079,0],.312,j%2?ochre:gold,undefined,12)
    for(let j=0;j<14;j++)box(.083+.205*C(j*3),.25,.182*S(j*1.94),.045,.014,.026,green)
   }else if(k==='noodle192'||k==='tea192'){
    const tea=k==='tea192'
    lathe(0,0,0,[[0,0],[.17,0],[.361,.214],[.364,.247],[.344,.26],[0,.256]],tea?0x8c4c22:teal)
    tube([0,.258,0],[0,.269,0],.342,tea?0x89b65a:0xdf8a35)
    if(!tea)for(let i=0;i<9;i++){
     tube([-.181,.277,.028*i-.11],[.161,.57,.1],.011,cream)
     if(i<2)tube([-.049,.58,.103+i*.04],[.61,.71,.18+i*.06],.018,brown)
    }
    for(let j=0;j<8;j++)bulb(.26*C(j*2.4),.274,.25*S(j*2.4),.033,tea?cream:j%2?green:red,.016)
   }else if(k==='dry192'){
    for(let j=0;j<3;j++){
     const y=j*.18
     bulb(0,y,0,.292,0xad6a34,.086,.055)
     tri([-.205,y,0],[-.398,y+.106,0],[-.398,y-.092,0],ochre)
     bulb(.202,y,.043,.018,iron)
    }
    tube([-.125,-.124,.05],[-.116,.507,.05],.015,cream)
   }else{
    for(let i=0;i<10;i++)leaf(0,0,0,i*2.4,.39,.189,.22,i%2?green:0x697e2e)
    bulb(0,.172,0,.26,cream,.15)
    bulb(.06,.301,0,.14,ochre,.093)
    tube([.115,.301,0],[.291,.411,0],.058,0xf1ba6d,.038)
   }
   return true
  }
