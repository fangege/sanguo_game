    if(id==='rock'){
     const tint=[0x70787b,0x968d79,0x808887,0x677577][j%4]
     const h=[.38,.57,.46,.52][j%4],a=j*2.4
     k(-.025,.33*h,0,.49,h,.46,tint,-.17,a,.16+j*.25)
     k(.16*Math.sin(a),.092,-.155*Math.cos(a),.321,.293,.39,0x555f69,.32,a,-.51)
     k(-.198*Math.sin(a+.6),.063,.19*Math.cos(a+.6),.276,.18,.244,0x92897f,-.28,.8,-.3)
     for(let t=0;t<3;t++)k(.18+.068*t,.027,.16-.06*t,.119,.087,.109,tint,.12,t)
    }
    if(id==='log'){
     const a=j*.54
     for(let i=0;i<3;i++){
      const u=i===2?0:i===0?-.08:.08,h=i===2?.212:.079,l=.87+i*.084
      const x=u*Math.cos(a),z=-u*Math.sin(a)
      c(x,h,z,.17,l,.17,i===1?wood:oak,Math.PI/2,a)
      for(let side of [-1,1]){
       const offset=side*l*.501
       c(x+Math.sin(a)*offset,h,z+Math.cos(a)*offset,.133,.008,.133,0xe6b16a,Math.PI/2,a)
      }
     }
    }
