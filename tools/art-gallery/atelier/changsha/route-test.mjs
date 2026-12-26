import assert from 'node:assert/strict'
import * as T from 'three'
import {schoolRun,stamp} from '../../src/ferry.js'
export function inspectRoute(view){
 const {path,actor,ferries,root,update}=schoolRun(view.district)
 const at=new T.Vector3(),home=path.sample(350).p
 assert(home.distanceTo(path.sample(1070).p)<1e-8)
 assert.equal(stamp(390),'06:30');assert.equal(stamp(990),'16:30')
 for(const [t,i] of [[394,0],[409,1],[994,1],[1009,0]]){
  update(t);assert.equal(actor.parent,ferries[i])
 }
 for(const t of [350,380,401,450,950,980,1001,1070]){
  update(t);assert.equal(actor.parent,root)
 }
 for(const line of [...path.piers,...path.roads]){
  for(const [x,z,y] of line)assert(y>=view.district.base(x,z),[x,z])
 }
 let last=home,depth=Infinity,max=0
 for(let j=3500;j<=10700;j++){
  const t=j/10,s=update(t)
  actor.getWorldPosition(at)
  assert(at.distanceTo(s.p)<1e-6,'attachment '+t)
  max=Math.max(max,last.distanceTo(at))
  assert(max<.08,'possible jump '+t+' '+max)
  last=at.clone()
  if(j>=3900&&j<=4200)for(const obj of ferries){
   const u=obj.position.x/.08182+576,v=obj.position.z/.08312+540
   for(const a of [-1.4,-1,0,1,1.4])for(const b of [-.39,0,.39]){
    const water=-view.base(u+a,v+b)
    assert(water>0,'land at '+[t,u+a,v+b]);depth=Math.min(depth,water)
   }
  }
 }
 console.log('PASS 7201 route samples, attachment, continuity, return and both channels',max,depth)
 update(394,true);view.select(2);assert.equal(view.district.group.visible,false)
 view.select(0);assert(view.district.group.visible)
}
