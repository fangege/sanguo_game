import * as T from 'three'
import {loc,dist} from './walk.js'

// Lay worn steps in short flights on the steep portions of the new route.
// The walking height remains the continuous surface between the nosings.
export function pass(geo,stones,beam){
 const line=geo.ascent,stone=[0xb7aa8b,0xaba58e,0x9f9981,0x9c9785,0xc0ad89]
 let count=0,last
 for(let i=1;i<line.length;i++){
  const a=line[i-1],b=line[i],n=Math.ceil(dist(a,b)/.19)
  for(let j=0;j<n;j++){
   const x=T.MathUtils.lerp(a[0],b[0],(j+.5)/n),z=T.MathUtils.lerp(a[1],b[1],(j+.5)/n)
   const theta=Math.atan2(b[0]-a[0],b[1]-a[1]),p=loc([x,z,geo.base(x,z)])
   const step=dist(a,b)*.083/n
   count++
   if(count%62<39&&i>7&&i<line.length-6){
    const l=.068+.006*Math.sin(count*7)
    beam(stones,p.clone().add(new T.Vector3(0,-.005,0)),l,.014,step+.003,stone[count%5],theta+.024*Math.cos(count))
   }
   // Timber guard on the valley side. Break at turns and stone landings.
   const side=Math.sign(a[0]-b[0]),s=Math.cos(theta)*side,t=-Math.sin(theta)*side
   if(Math.abs(t)<.85||i<14||i>line.length-9){last=null;continue}
   const post=p.clone().add(new T.Vector3(.039*s,.029,.039*t))
   if(last&&post.distanceTo(last)<.07)continue
   const low=geo.base(x+.478*s,z+.47*t)
   const height=Math.max(.046,post.y-low+.015)
   beam(stones,post.clone().add(new T.Vector3(0,.006-height/2,0)),.0056,height,.0056,0x66432c,theta)
   beam(stones,post.clone().add(new T.Vector3(0,.007,0)),.0064,.003,.0064,0xad8750,theta)
   if(last&&post.distanceTo(last)<.112){
    const v=post.clone().sub(last),tilt=-Math.atan2(v.y,Math.hypot(v.x,v.z))
    for(const dy of [0,-.015]){
     const mid=post.clone().lerp(last,.5);mid.y+=dy
     beam(stones,mid,.004,.004,v.length()+.002,0x795237,Math.atan2(v.x,v.z),tilt)
    }
   }
   last=post
  }
 }
 if(stones.count>stones.instanceMatrix.count)throw Error('石阶批次容量不足')
}
