   if(W.forage(id)){
    const berry=id==='fruit'
    // Keep the landscape RNG stream identical to the previous version.
    if(j<2)for(let n=0;n<(berry?54:16);n++)rand()
    const g=batch(px,pz,(b,c,r,k)=>{
     if(berry){
      c(0,.29,0,.065,.63,.091,oak)
      for(let i=0;i<7;i++){
       let angle=2.4*i+j,x=Math.sin(angle),z=Math.cos(angle),y=.47+.12*(i%3)
       c(.14*x,y-.13,.14*z,.032,.47,.045,wood,.64,angle)
       k(.28*x,y,.28*z,.54,.45,.52,[0x417747,0x729436,0x8eae47][i%3],.3,angle)
       for(let n=0;n<2;n++){
        const a=angle+n*.33
        r(.48*Math.sin(a),y+.08+n*.062,.48*Math.cos(a),.145,.155,.145,n?0xff9638:0xe84b1c)
       }
      }
      k(0,.86,0,.58,.42,.55,0x90ad4a,.15,j)
      for(let a of [j,j+2,j+4])r(.22*Math.sin(a),.98,.22*Math.cos(a),.14,.148,.14,0xff6821)
     }else{
      for(let m=0;m<3;m++){
       const u=(m-1)*.27,v=m===1?.15:-.11
       for(let i=0;i<10;i++){
        const a=i*2.39+j+m,rad=i<6?.155:.074,lean=i<6?1.06:.47
        k(u+Math.sin(a)*rad,i<6?.19:.27,v+Math.cos(a)*rad,.144,.45,.096,[0x58a13a,0x7ec83c,0xa7d949,0x4c9136][i%4],lean,a)
       }
       c(u,.23,v,.023,.47,.019,0xa8c65c)
       r(u,.48,v,.104,.083,.101,0xffde61)
      }
     }
    })
    props.push({g,id,j});continue
   }
