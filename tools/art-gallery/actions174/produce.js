    const g=batch(px,pz,(b,c,r,k)=>{
     if(berry){
      for(let i=0;i<3;i++){
       const a=j+i*2.094,x=.205*Math.sin(a),z=.185*Math.cos(a),h=i===0?.165:.136
       r(x,.024,z,h*2,.035,h*1.95,0x634725)
       r(x,h+.018,z,h*2,h*1.85,h*1.95,[0xeb441b,0xff8b20,0xd73012][i],.18,a)
       c(x,h*2+.02,z,.018,.11,.02,wood,-.37,a)
       k(x+.058*Math.sin(a),h*2+.04,z+.058*Math.cos(a),.079,.04,.172,0x86b543,.16,a)
       r(x-.059,h*1.64,z+.062,.05,.036,.046,0xffdb78)
      }
     }else{
      for(let side of [-1,1]){
       const x=.16*side,d=.09*side
       r(x,.024,d,.4,.04,.42,0x514523)
       for(let i=0;i<10;i++){
        const a=2.4*i+j+side,radius=.157-.011*i
        const X=radius*Math.sin(a),Z=radius*Math.cos(a)
        r(x+X,.079+i*.014,d+Z,.144,.063,.306,([0x29723b,0x58a23e,0x9fc536,0xb9dc53])[i>>2],-.36-i*.094,a)
        c(x+X*.55,.078+i*.005,d+Z*.55,.023,.17,.021,0xd9e48a,1.16-i*.067,a)
       }
       r(x,.276,d,.068,.064,.068,0xffdf51)
      }
     }
    })
    for(const mesh of g.children){mesh.userData.noDye=true;mesh.material=freshMat}
