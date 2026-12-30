// One shared mesh per seasonal detail level. Only the autumn preview
// uses the full, streamed CS-028 heads. Do not touch the source in the gallery.
function fieldKit178(){
 const kit=new Map()
 function geometry(yr,close){
  const key=yr*2+Number(close)
  if(kit.has(key))return kit.get(key)
  const soil=yr===3,random=T3(17841),pos=[],colors=[],indices=[]
  function quad(a,b,c,d,tone){
   const i=pos.length/3,col=new F1(tone)
   for(const p of [a,b,c,d]){pos.push(...p);colors.push(col.r,col.g,col.b)}
   indices.push(i,i+1,i+2,i,i+2,i+3)
  }
  function strip(x,x1,z,z1,y,h,c){
   quad([x,y,z],[x,y,z1],[x1,h,z1],[x1,h,z],c)
  }
  strip(-3,3,-2,2,.064,.064,soil?0x866946:yr===0?0x8e9d78:0x6b853c)
  for(let k=0;k<14;k++){
   const x=-2.79+k*.417
   strip(x-.16,x,-1.94,1.94,.065,.095,soil?0x97764b:0x829052)
   strip(x,x+.16,-1.94,1.94,.095,.065,soil?0xac8b5d:0x99a45a)
  }
  for(const side of [-1,1]){
   strip(-3,3,side*1.93-.07,side*1.93+.07,.121,.121,0xb5915f)
   strip(side*2.94-.06,side*2.94+.06,-2,2,.121,.121,0xb5915f)
  }
  if(close)for(let j=0;j<14;j++)for(let k=0;k<10;k++){
   if(random()<(soil?.16:.03))continue
   const x=-2.79+j*.417+(random()-.5)*.07,z=-1.72+k*.38+(random()-.5)*.08
   for(let l=0;l<3;l++){
    const a=l*2.094+random()*.57,s=Math.sin(a),c=Math.cos(a)
    const h=(soil?.119:yr===0?.255:.69)*(.62+random()*.54)
    const dx=.024*c,dz=.024*s,bend=soil?.046:h*.34
    const p=[x+dz,.087,z-dx],v=[x+s*bend,.087+h,z-c*bend]
    const color=soil?[0xb58e55,0xd6b878,0xa38955]:yr===0?[0x88a449,0xb1bd65,0x8ca253]:[0x628837,0x759632,0x98ad4d]
    quad([p[0]-dx,p[1],p[2]-dz],[v[0]-dx*.48,v[1],v[2]-dz*.48],[v[0]+dx*.48,v[1],v[2]+dz*.48],[p[0]+dx,p[1],p[2]+dz],color[l])
   }
  }
  const g=new l5()
  g.setAttribute('position',new W1(pos,3));g.setAttribute('color',new W1(colors,3))
  g.setIndex(indices);g.computeVertexNormals();g.computeBoundingSphere()
  kit.set(key,g)
  return g
 }
 function swap(batch,src,close){
  if(src.name!=='CS-028')return
  const yr=window.__ice.season178??3
  const geo=yr===2?(close?src.geometry:far178):geometry(yr,close)
  if(batch.geometry!==geo){batch.geometry=geo;batch.boundingSphere=null;batch.boundingBox=null}
 }
 let far178
 return {swap,far(g){far178=g},dispose(){for(const g of kit.values())g.dispose()}}
}
