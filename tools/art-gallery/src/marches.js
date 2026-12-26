import * as T from 'three'
import {world} from './changsha.js'
// One continuous outline is shared by the rendered slopes and walkability.
// Do not alter the surveyed height field or the actual river course.
export const limits=[416,936,406,707]
export function rimDistance(x,z){
 const w=t=>1.35+.59*Math.sin(.136*t)+.33*Math.sin(.37*t)
 return Math.min(x-416-w(z),936-x-w(-z),z-406-w(x),707-z-w(-x))
}
export function mountains(base){
 const p=[],indices=[],colors=[],rock=new T.Color(),up=new T.Color()
 const sides=[[416,406,936,406,0,1],[936,406,936,707,-1,0],[936,707,416,707,0,-1],[416,707,416,406,1,0]]
 for(const [x,z,u,v,n,m] of sides){
  const nSteps=Math.ceil(Math.hypot(u-x,v-z)/1.35)
  for(let i=0;i<=nSteps;i++){
   const k=i/nSteps,a=x+(u-x)*k,b=z+(v-z)*k
   const inset=-rimDistance(a,b)
   const h=base(a+n*inset,b+m*inset),t=(a+b)
   const relief=1.61+.56*Math.sin(t*.071)+.34*Math.sin(t*.27)+.14*Math.sin(t*1.65)
   const land=T.MathUtils.smoothstep(h,.0007,.009)
   const start=p.length/3
   for(const [j,[off,rise,tint]] of [[-.94,-.21,0x59613e],[0,.027,0x737044],[1.55,.18,0x435345],[4.4,.61,0x4a6154],[7.8,1,0x2d5947],[13,.65,0x315e51],[21,1.35,0x457569],[32,.1,0x36554b]].entries()){
    const width=off*(1+.18*Math.sin(t*.43+j))
    const pt=world([a+n*(inset-width),b+m*(inset-width)])
    // Water meets water. Sink the rocky bands where rivers cross the edge.
    const y=T.MathUtils.lerp(-.22,h+rise*relief,land)
    p.push(pt.x,y,pt.z)
    rock.setHex(tint).lerp(up.setHex(0x84a344),.09+.084*Math.sin(t*2.9+j)).multiplyScalar(.86+.14*Math.sin(t*.87))
    colors.push(...rock.toArray())
    const r=start+j
    if(i&&j)indices.push(r-9,r-1,r,r-9,r,r-8)
   }
  }
 }
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(p,3))
 g.setAttribute('color',new T.Float32BufferAttribute(colors,3));g.setIndex(indices);g.computeVertexNormals()
 const mesh=new T.Mesh(g,new T.MeshLambertMaterial({vertexColors:true,side:T.DoubleSide,flatShading:true}))
 mesh.name='长沙府 · 四境山脊';mesh.receiveShadow=true
 return mesh
}
