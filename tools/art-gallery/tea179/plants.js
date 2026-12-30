// Local space: y up. Folded blades share a ridge and taper to a point.
function plant179(kind,season=3){
 const p=[],c=[],indices=[],rnd=T3(17945),sin=Math.sin,cos=Math.cos
 function face(points,rgb,tri=[0,1,2]){
  const start=p.length/3,tone=new F1(rgb)
  for(const pt of points){p.push(...pt);c.push(tone.r,tone.g,tone.b)}
  for(const index of tri)indices.push(start+index)
 }
 function leaf(x,y,z,a,l,w,h,rgb){
  const dx=cos(a),dz=sin(a),u=x+l*.46*dx,v=z+l*.46*dz
  const b=y+h*.59+w*.31
  face([[x,y,z],[u-w*dz,b,v+w*dx],[u,b+.46*w,v],[u+w*dz,b,v-w*dx],[x+l*dx,y+h,z+l*dz]],
   rgb,[0,1,2,2,1,4,0,2,3,3,2,4])
 }
 function twig(x,y,z,X,Y,Z,width,rgb){
  for(let i=0;i<3;i++){
   const point=(a,b,d,j,s)=>[a+width*s*cos(j*2.0944),b,d+width*s*sin(j*2.0944)]
   face([point(x,y,z,i,1),point(X,Y,Z,i,.48),point(x,y,z,i+1,1),point(X,Y,Z,i+1,.48)],rgb,[0,1,2,2,1,3])
  }
 }
 if(kind==='tea'||kind==='briar'){
  const tea=kind==='tea',n=tea?18:10
  twig(0,-.055,0,.012,.21,-.015,.061,0x714023)
  for(let j=0;j<n;j++){
   const a=j*2.4,r=.29*Math.sqrt((j+.5)/n),h=.62-r*.74+rnd()*.105,x=cos(a)*r,z=sin(a)*r
   twig(.009,.11,-.01,x,h,z,.022,j%2?0x704429:0x885631)
   for(let k=0;k<3;k++){
    const q=.47+.24*k,b=a+1.93*k,dx=q*x,dz=q*z,y=.11+(h-.11)*q
    const X=dx+.075*cos(b),Z=dz+.075*sin(b)
    twig(dx,y,dz,X,y+.082,Z,.009,tea?0x716235:0x97542b)
    const pal=tea?(k===0?[0x284c30,0x245335,0x3a6032]:k===1?[0x427831,0x366d38,0x64863d]:[0x77a451,0x518541,0x70a24b,0x95b945]):[0x95471e,0xb26e2e,0x88572e,0xa38337]
    for(let t=0;t<(tea?4:2);t++){
     const angle=b+t*2.4+rnd()*.6
     leaf(X,y+.06+t*.009,Z,angle,(.115+rnd()*.107)*(tea?1:.69),.041+rnd()*.027,
      (k-1)*.04+rnd()*.12-.057,pal[Math.floor(rnd()*pal.length)])
    }
   }
  }
 }else if(kind==='rice'){
  for(let j=0;j<5;j++){
   const x=.128*cos(j*2.4),z=.128*sin(j*2.4)
   const h=[.22,.49,.56,.104][season]*(.8+.38*rnd())
   for(let k=0;k<4;k++){
    const a=j+k*1.57,l=(season===3?.04:.14)*(.5+rnd())
    leaf(x,-.016,z,a,l,.017,h*(.8+rnd()*.22),[0x76a23b,0x598238,0x998e37,0xb0995b][season])
   }
   if(season===2){
    twig(x,0,z,x,h+.08,z,.013,0x93752f)
    for(let k=0;k<4;k++)leaf(x+.022*k,h+.08-.012*k,z,0,.067,.024,-.01*(k+1),0xe1ae37)
   }
  }
 }else if(kind==='blade'||kind==='rush'){
  const tall=kind==='rush'
  for(let j=0;j<(tall?12:4);j++){
   const a=2.4*j,r=rnd()*.15,h=.43+rnd()*.59
   leaf(r*cos(a),-.05,r*sin(a),a,.21+rnd()*.56,tall?.056:.085,h,0xffffff)
  }
 }else if(kind==='reed'){
  twig(0,-.055,0,.099,1,0,.017,0x82753f)
  for(let j=0;j<8;j++){
   const a=j*2.4,h=.18+j*.076
   leaf(.095*h,h,0,a,.34,.038,.29+rnd()*.17,j%2?0xb29a5b:0x898141)
   leaf(.096+j*.009,.89+j*.022,0,a,.08,.024,.14,j%2?0xdabb83:0xefe0c2)
  }
 }else if(kind==='litter'){
  leaf(-.47,0,0,0,.94,.19,.035,0xffffff)
 }
 const geo=new l5()
 geo.setAttribute('position',new W1(p,3));geo.setAttribute('color',new W1(c,3))
 geo.setIndex(indices);geo.computeVertexNormals();geo.computeBoundingSphere()
 geo.name=kind+'179'
 return geo
}
