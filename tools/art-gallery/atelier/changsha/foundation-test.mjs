import {Matrix4} from 'three'
import {precinct} from '../../src/precinct.js'
import {unit} from '../../src/grounds.js'
import assert from 'node:assert/strict'

// Inspect actual render instances, independently sampling the graded survey
// at ten times the resolution of the footing builder.
export function inspectFoundations(place,geo){
 if(place.plan.tomb)return
 const room=precinct(place.title.id,place),m=new Matrix4()
 try{
  const boxes=room.scene.children.find(o=>o.isInstancedMesh&&o.geometry.type==='BoxGeometry')
  let min=Infinity,checks=0
  function check(x,z,w,d,top){
   function close(a,b){return Math.abs(a-b)<.00001}
   for(let i=0;i<boxes.count;i++){
    boxes.getMatrixAt(i,m)
    const a=m.elements
    if(!close(a[12],x)||!close(a[14],z)||!close(a[0],w)||!close(a[10],d)||!close(a[13]+a[5]/2,top))continue
    const base=a[13]-a[5]/2
    function probe(u,v){
     const y=(geo.base(...place.map(x+u,z+v))-place.origin.y)/unit
     min=Math.min(min,y-base)
     assert(y-base>.09,place.title.name+' floating foundation at '+[x+u,z+v,y-base])
     checks++
    }
    for(const sign of [-1,1]){
     for(let j=0;j<=Math.ceil(w*20);j++)probe(w*(j/Math.ceil(w*20)-.5),sign*d/2)
     for(let j=0;j<=Math.ceil(d*20);j++)probe(sign*w/2,d*(j/Math.ceil(d*20)-.5))
    }
    return
   }
   assert.fail('Missing support at '+[x,z,top])
  }
  check(0,.81,16.9,22.72,-.01)
  const office=place.title.id==='office'
  for(const s of [-1,1])check(s*8.7,office?1.85:.85,1.8,office?24:22,-.01)
  for(let i=0;i<7;i++)check(0,12.01+(i+.5)*3/7,3.93,.44,-place.lift/unit*(i+.5)/7)
  console.log('PASS',place.title.name,checks,'probes, minimum embed (m)',min.toFixed(3))
 }finally{room.dispose()}
}
