// Keep the original bind positions, joint weights and colors. Only store reduced triangle lists.
import './prepare-cast.mjs'
import {MeshoptSimplifier} from 'three/addons/libs/meshopt_simplifier.module.js'
import {readFileSync,writeFileSync} from 'node:fs'
const atlas=JSON.parse(readFileSync('out/cast.json')),levels={}
await MeshoptSimplifier.ready
for(const kind of Object.keys(atlas.rigs).filter(k=>k!=='human')){
 const [,points,indices]=atlas.parts[kind]
 const xyz=new Float32Array(points.filter((_,i)=>i%7<3))
 // Preserve small disconnected features such as eyes, collars and bill tips.
 const colors=Object.keys(atlas.colors),locks=new Uint8Array(xyz.length/3)
 const strides={nose:2,white:3,brass:4,red:2,bill:5,horn:5,hoof:6,carmine:5,leather:4}
 for(let i=0;i<locks.length;i++){
  const step=strides[colors[points[i*7+3]]]
  if((step&&i%step===0)||points[i*7+1]<150)locks[i]=1
 }
 levels[kind]=[.55,.32].map(r=>{
  const [ix]=MeshoptSimplifier.simplifyWithAttributes(new Uint32Array(indices),xyz,3,new Float32Array(0),0,[],locks,3*Math.floor(indices.length*r/3),.05)
  return Array.from(ix)
 })
 console.log(kind,[indices,...levels[kind]].map(a=>a.length/3))
}
writeFileSync('out/animal-lods.json',JSON.stringify(levels))
