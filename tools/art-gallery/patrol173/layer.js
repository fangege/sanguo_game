// Rasterize only the three parts of the county with patrols. Use the same
// classification as encounters, including refuge cutouts and overlapping woods.
let masks173
function riskLayer(c){
 if(!active||showing)return
 if(!masks173)masks173=[[844,551,101,47],[436,612,36,27],[739,493,26,26]].map(([x,d,w,h])=>{
  const canvas=document.createElement('canvas'),g=canvas.getContext('2d')
  const nx=canvas.width=w*4,ny=canvas.height=h*4
  const ids=new Uint8Array(nx*ny),image=g.createImageData(nx,ny)
  for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){
   const name=W.wildPlace([x+(i+.5)/4,d+(j+.5)/4])
   ids[i+nx*j]=1+W.patrolNames.indexOf(name)
  }
  return {canvas,g,x,d,w,h,nx,ny,ids,image}
 })
 const pass=W.patrolNames.map(name=>W.cleared(s,name)),key=pass.join()
 c.save()
 for(const m of masks173){
  if(m.key!==key){
   const {image,ids,nx}=m
   const red=[197,53,23,96],jade=[10,137,87,120]
   for(let i=0;i<ids.length;i++){
    const k=ids[i]
    if(!k)continue
    const color=pass[k-1]?jade:red
    image.data.set(color,i*4)
    if(ids[i-1]!==k||ids[i+1]!==k||ids[i+nx]!==k||ids[i-nx]!==k)image.data[i*4+3]=245
   }
   m.g.putImageData(image,0,0);m.key=key
  }
  c.drawImage(m.canvas,m.x,m.d,m.w,m.h)
 }
 c.restore()
}
function patrolLabel(p){
 const name=W.wildPlace(p)
 if(!name)return ''
 return '　·　'+(W.cleared(s,name)?'今夜已放行':'子夜有匪')
}
