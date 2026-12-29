   let [px,pz]=W.point(id,j)
   if(id==='wood'){
    const stump=batch(px,pz,(b,c)=>{
     c(0,.1,0,.26,.23,.31,wood);c(0,.22,0,.24,.02,.24,0xdcab71)
     for(let i=0;i<5;i++)c(.12*Math.sin(i*1.25),.08,.12*Math.cos(i*1.25),.085,.25,.07,oak,-.8,i*1.25)
    })
    const tree=batch(px,pz,(b,c,r,k)=>{
     c(0,1.08,0,.145,2.1,.255,wood)
     for(let h=0;h<5;h++){
      const a=h*2.39+j,x=Math.sin(a),z=Math.cos(a),y=1.28+.18*h
      c(.18*x,y,.18*z,.045,.93,.113,oak,.81,a)
      k(.41*x,y+.54,.41*z,.99,1.1,.97,[0x777642,0x91773b,0x595938,0xaa8943][(j+h)%4],.1,a,.18)
     }
     k(0,2.79,0,1.16,1.08,1.12,0xb29953,.12,j)
    })
    tree.position.copy(v(px,pz,.2))
    const branch=batch(px,pz,(b,c)=>{c(.22,.91,.08,.04,.68,.069,oak,0,0,-.8);c(.32,1.12,.08,.029,.28,.041,oak)})
    const timber=batch(px,pz,(b,c)=>{
     c(.36,.14,.12,.246,1.21,.23,oak,0,0,1.57)
     c(.97,.14,.12,.23,.025,.23,0xecc285,0,0,1.57)
    })
    props.push({id,j,g:tree,branch,timber});continue
   }
   let g=batch(px,pz,(b,c,r,k)=>{
