// Adapted to the survey grid and to the two existing courtyard entrances.
import {rounded} from './ridgeways.js'
export const creek=[455.25,618.2],aiwan=[450.65,618.2],rest=[449.45,633.6]
export const outings=[['清风峡',creek],['爱晚亭',aiwan],['半山观景台',rest]]
const anchors=[
 [[461,625.31],[461.35,623.25],[460.68,620.25],[459.4,618.55],[457.45,618.2],creek],
 [creek,[453.3,618.2],aiwan],
 [aiwan,[448.3,618.2],[446.35,619.4],[445.2,622.7],[445.94,625.2],[445,628.15],[446.12,630.5],[449.25,632.25],rest],
 [rest,[449.35,635.1],[446.68,635.73],[443.6,634.2],[441.35,635.4],[438.6,637.65],[436.2,637.15],[435.65,635.3],[437.3,633.4],[440.34,632.05],[442.2,629.3],[441.1,627.2],[439.28,625.85],[439.51,624.05],[438.45,623]]
]
export const footway=anchors.flatMap((line,i)=>rounded(line).slice(i?1:0))
const {hypot,min,max,abs,sin}=Math
const clip=t=>min(1,max(0,t))
function ease(t){t=clip(t);return t*t*(3-2*t)}
export const streamX=z=>455.25+.41*sin((z-618.2)*1.32)
export const water=z=>.755-.011*(z-618.2)+.032*max(0,616.4-z)**2
export const channel=z=>.56+.19*sin(z*2.35)+.38*ease((z-618.5)/1.4)
export function inGorge(x,z){return x>431&&x<466&&z>612&&z<642}
export function approach(base){
 const nodes=[],stops=[],bins=new Map()
 let s=0
 for(let j=1;j<footway.length;j++){
  const [x,z]=footway[j-1],[u,v]=footway[j],l=hypot(u-x,v-z),n=Math.ceil(l/.16)
  for(let k=j===1?0:1;k<=n;k++){
   const a=k===n?u:x+(u-x)*k/n,b=k===n?v:z+(v-z)*k/n
   if(outings.some(([,p])=>a===p[0]&&b===p[1]))stops.push(s+l*k/n)
   nodes.push([a,b,0,s+l*k/n])
  }
  s+=l
 }
 const [bridge,hall,look]=stops,gate=base(459.93,625)-.013,end=base(...footway.at(-1))
 const breaks=[[0,gate],[bridge-1.6,.81],[bridge+1.47,.81],[hall-1.7,.851],[hall+1.8,.851],[look-1.05,1.34],[look+1.05,1.34],[s-1.05,end],[s,end]]
 for(const p of nodes){
  const t=p[3],i=breaks.findIndex((b,k)=>k&&b[0]>=t-1e-6)
  const [a,y]=breaks[i-1],[b,h]=breaks[i]
  p[2]=y+(h-y)*(t-a)/(b-a)
  p[4]=abs(t-bridge)<=1.44?'bridge':abs(t-hall)<1.74?'court':abs(t-look)<1.05?'look':
   t<bridge-1.5?'paving':t>s-1.04?'gate':
   (t>hall+3&&t<hall+6||t>look-5.8&&t<look-2||t>look+2&&t<look+6||t>look+10&&t<look+14||t>s-9.5&&t<s-1.3)?'stairs':'earth'
 }
 for(let i=1;i<nodes.length;i++){
  const a=nodes[i-1],b=nodes[i],dx=b[0]-a[0],dz=b[1]-a[1]
  const edge={a,b,dx,dz,inv:1/(dx*dx+dz*dz)}
  for(let u=Math.floor(a[0])-4;u<=Math.floor(a[0])+4;u++)
   for(let v=Math.floor(a[1])-4;v<=Math.floor(a[1])+4;v++){
    const k=u*2048+v
    if(!bins.has(k))bins.set(k,[])
    bins.get(k).push(edge)
   }
 }
 function scan(x,z){
  const near=bins.get(Math.floor(x)*2048+Math.floor(z))
  if(!near)return
  let d=15,y,sum=0,w=0
  for(const {a,b,dx,dz,inv} of near){
   const u=x-a[0],v=z-a[1],t=clip((dx*u+dz*v)*inv)
   const r=(u-t*dx)**2+(v-t*dz)**2
   if(r<d){y=a[2]+(b[2]-a[2])*t;d=r}
   const weight=max(0,1-(u*u+v*v)/15)**2
   sum+=weight*a[2];w+=weight
  }
  if(y!=null)return {d:Math.sqrt(d),y,mean:w?sum/w:y}
 }
 function width(x,z){
  if(!inGorge(x,z))return Infinity
  if(x>453.3&&x<457.1&&z>613.4&&z<621.4)return .16
  if(x>448.5&&x<452.75&&z>614.9&&z<619.3)return .24
  const p=scan(x,z)
  return p?.d<3?.265+max(0,p.d-.76)*.52:Infinity
 }
 function shape(x,z,h){
  if(!inGorge(x,z))return h
  const p=scan(x,z)
  let y=h
  if(p){
   y+=(p.mean-y)*.77*(1-ease((p.d-1)/2.8))
   y+=(p.y-y)*(1-ease((p.d-.68)/1.35))
  }
  const pad=max(abs(x-aiwan[0])-1.54,abs(z-617.32)-1.08)
  y+=(.851-y)*(1-ease(pad/.32))
  const ledge=hypot(x-rest[0],z-rest[1])
  y+=(1.34-y)*(1-ease((ledge-.93)/.44))
  if(z>613.1&&z<621.5){
   const bed=abs(x-streamX(z)),w=channel(z)
   const blend=ease((z-613.1)/.9)*ease((621.5-z)/1.12)
   y+=(water(z)-.016-y)*blend*(1-ease((bed-w*.69)/.58))
  }
  // Fade back into the existing walls and the upper path.
  const protect=max(ease((x-446.65)/.55)*ease((z-620.1)/.78)*ease((630.5-z)/1.02)*ease((460.55-x)/.7),
   ease((438.45-x)/.65)*ease((628.1-z)/1.4),ease((618.35-z)/1.5)*ease((446-x)/2))
  return y+(h-y)*protect
 }
 return {nodes,shape,width}
}
