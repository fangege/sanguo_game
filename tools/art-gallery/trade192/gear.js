const meshCache192=new Map()
function goodsMesh192(T,k,mat){
 let g=meshCache192.get(k)
 if(!g){
  const pos=[],rgb=[]
  for(const [a,b,c,h] of goods184.model(k)){
   const col=new T.color(h)
   for(const p of [a,b,c]){pos.push(...p);rgb.push(col.r,col.g,col.b)}
  }
  g=new l5()
  g.setAttribute('position',new W1(pos,3));g.setAttribute('color',new W1(rgb,3))
  g.computeVertexNormals();g.computeBoundingBox();meshCache192.set(k,g)
 }
 const m=new T.Mesh(g,mat);m.userData.noDye=true;m.name='货品 · '+k
 return m
}
