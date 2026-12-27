import {academyRoad,riverWalk,northBank,southBank} from './bankways.js'
import {byways} from './byways.js'
import {footway} from './gorge.js'
import {ridgeways} from './ridgeways.js'
import {lanes} from './villages.js'
// The compass and the ground material use the identical survey polylines.
// Signed distances are rasterised once. Junctions use min distance, never
// stacked strips. Linear sampling and grain soften the verge at foot level.
const clear=new Set(),key=(x,z)=>Math.floor(x)*2048+Math.floor(z)
export const onTrail=(x,z)=>{trails();return clear.has(key(x,z))}
let cached
function trails(){
 if(cached)return cached
 const w=3456,h=3240,data=new Uint8Array(w*h)
 for(const [i,ps] of [...lanes,...ridgeways,footway,...byways,academyRoad,riverWalk].entries())for(let j=1;j<ps.length;j++){
  const [x,z]=ps[j-1],[u,v]=ps[j],a=x*3,b=z*3,c=(u-x)*3,d=(v-z)*3
  const side=byways.includes(ps),main=ps.length>4&&Math.hypot(u-x,v-z)>4
  const r=ps===riverWalk?.41:ps===academyRoad?.49:ps===northBank||ps===southBank?.64:
   side?.345:i>=lanes.length?.52:main?.69:.49
  const n=Math.ceil(Math.max(Math.abs(c),Math.abs(d)))||1
  for(let k=0;k<=n;k++){
   const X=Math.floor(a+c*k/n),Y=Math.floor(b+d*k/n)
   for(let m=X-8;m<=X+8;m++)for(let l=Y-8;l<=Y+8;l++){
    const f=Math.max(0,Math.min(1,((m+.5-a)*c+(l+.5-b)*d)/(c*c+d*d||1)))
    const dist=Math.hypot(m+.5-a-f*c,l+.5-b-f*d)/3
    if(dist<1.12)clear.add(key(m/3,l/3))
    data[l*w+m]=Math.max(data[l*w+m],128+127*(r-dist+.045*Math.sin(m*.44+l*.24)+.028*Math.cos(l*.56-m*.37)))
   }
  }
 }
 const tex=new T.DataTexture(data,w,h,T.RedFormat)
 tex.magFilter=tex.minFilter=T.LinearFilter;tex.needsUpdate=true
 return cached=tex
}
import * as T from 'three'

// One texture for the built district only. R/G are signed distances inside the
// two street directions, B is for alleys, A for worn thresholds. A max union
// preserves every junction regardless of the order in which the routes arrive.
const x0=548,z0=502,scale=16,width=64*scale,height=128*scale
const clamp=(t,a,b)=>Math.max(a,Math.min(t,b))
function nearest(x,z,[a,b,c,d]){
 const u=c-a,v=d-b,t=clamp(((x-a)*u+(z-b)*v)/(u*u+v*v||1),0,1)
 return [a+t*u,b+t*v]
}
export function streetField(lines,plots){
 const data=new Uint8Array(width*height*4)
 const segments=lines.flatMap(({ps,w})=>ps.slice(1).map((b,i)=>[...ps[i],...b,w*.5]))
 const approaches=[]
 function segment(a,b,c,d,r,channel,cap0,cap1){
  const u=c-a,v=d-b,len=Math.hypot(u,v)
  if(len<.0001)return
  const dx=u/len,dz=v/len,pad=r+.86
  const l=Math.max(0,Math.floor((Math.min(a,c)-pad-x0)*scale)),h=Math.min(width,Math.ceil((Math.max(a,c)+pad-x0)*scale))
  const t=Math.max(0,Math.floor((Math.min(b,d)-pad-z0)*scale)),k=Math.min(height,Math.ceil((Math.max(b,d)+pad-z0)*scale))
  for(let j=t;j<k;j++){
   const z=z0+(j+.5)/scale-b
   for(let i=l;i<h;i++){
    const x=x0+(i+.5)/scale-a,along=x*dx+z*dz,lateral=x*dz-z*dx
    // Ends at a gate or doorstep are square. Use a round join only on bends.
    const over=Math.max(-along,along-len)
    const field=over<=0?r-Math.abs(lateral):
     (along<0?cap0:cap1)?Math.min(r-Math.abs(lateral),r*.16-over):r-Math.sqrt(lateral*lateral+over*over)
    const n=(j*width+i)*4+channel
    data[n]=Math.max(data[n],Math.min(255,Math.round(128+field*150)))
   }
  }
 }
 for(const {ps,w} of lines){
  for(let i=1;i<ps.length;i++){
   const [a,b]=ps[i-1],[c,d]=ps[i]
   segment(a,b,c,d,w*.5,w<1?2:Math.abs(c-a)>Math.abs(d-b)?0:1,i===1,i===ps.length-1)
  }
 }
 // A footway can cross the verge but never another plot. Only paths in
 // front of a facade lead to a street. Leave enclosed courtyards alone.
 for(const lot of plots){
  const [x,z,w,d,yaw]=lot,dx=Math.sin(yaw),dz=Math.cos(yaw)
  const a=x+dx*d*.43,b=z+dz*d*.43
  let best=2.38,target
  for(const s of segments){
   const [u,v]=nearest(a,b,s),dist=Math.hypot(u-a,v-b)
   if(dist-s[4]>=best||dist<.02||(u-a)*dx+(v-b)*dz<dist*.24)continue
   if(plots.some(other=>{
    if(other===lot)return false
    const [ox,oz,ow,od,rot]=other,[px,pz]=nearest(ox,oz,[a,b,u,v])
    const tx=px-ox,tz=pz-oz
    return Math.abs(tx*Math.cos(rot)-tz*Math.sin(rot))<ow*.48+.06&&Math.abs(tx*Math.sin(rot)+tz*Math.cos(rot))<od*.48+.06
   }))continue
   best=dist-s[4];target=[u,v]
  }
  if(target){
   const r=clamp(.081*w,.145,.254)
   segment(a,b,...target,r,3,true,true)
   approaches.push([a,b,...target])
  }
 }
 function clearance(x,z){
  const u=Math.floor((x-x0)*scale),v=Math.floor((z-z0)*scale)
  if(u<0||u>=width||v<0||v>=height)return Infinity
  const i=(u+v*width)*4
  return (128-Math.max(data[i],data[i+1],data[i+2],data[i+3]))/150
 }
 const map=new T.DataTexture(data,width,height,T.RGBAFormat)
 map.generateMipmaps=true;map.minFilter=T.LinearMipmapLinearFilter;map.magFilter=T.LinearFilter
 map.anisotropy=4;map.needsUpdate=true
 return {map,trails:trails(),clearance,approaches}
}

// All paving follows the surveyed ground. Derivative filtering removes slab
// joints at large camera distances instead of drawing a second road outline.
export const pavingFunctions=`
uniform sampler2D streetMap,countyTrails;
float stoneHash(vec2 p){
 vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
vec3 flagstone(vec2 p,vec2 size,float pixel,vec3 fleck,vec3 grit){
 // Each course has its own pitch, stagger, and slightly chipped bevel.
 float row=floor(p.y/size.y);
 float shift=stoneHash(vec2(row,7.));
 vec2 st=vec2(p.x/(size.x*(.81+.38*shift))+shift*3.,p.y/size.y);
 vec2 id=floor(st),q=fract(st);
 float f=stoneHash(id),g=stoneHash(id+19.);
 vec2 side=(min(q,1.-q)*size);
 float chip=(grit.b-.47)*.014+(fleck.g-.5)*.009;
 float edge=min(min(side.x,side.y),.72*(side.x+side.y)-.008)+chip;
 float fade=1.-smoothstep(.017,.106,pixel);
 float seam=1.-smoothstep(.001,.009+min(.035,pixel*.64),edge);
 float bevel=(1.-smoothstep(.004,.023,edge))*(1.-seam);
 float lit=side.x<side.y?step(q.x,.5):step(.5,q.y);
 float grainTone=(grit.r-.5)*.32+(grit.g-.5)*.26+(fleck.b-.5)*.17;
 float level=1.+(.35*(f-.5)+.12*(g-.5))*(1.-smoothstep(.07,.20,pixel))+grainTone;
 level*=1.+fade*(bevel*(lit*.38-.18)-seam*.54);
 return vec3(level,level*(.98+.034*g),level*(.94+.10*g));
}
float dirtLine(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a;
 return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
vec3 streetFinish(vec3 land,vec3 site,vec3 coarse){
 vec2 p=site.xz/vec2(.08182,.08312)+vec2(576.,540.);
 // Paths are surface colour. Irregular shoulders blend into the ground even
 // at junctions. No stacked road strips or painted outlines.
 float path=50.;
 if(p.x>606.&&p.x<657.&&abs(p.y-582.)<13.){
  path=abs(p.y-581.03-max(0.,632.-p.x)*.342-.155*sin(p.x*1.22))-.386+max(0.,p.x-648.);
  path=min(path,max(abs(p.x-639.59)-.26,abs(p.y-580.5)-.65));
 }else if(abs(p.x-502.)<17.&&abs(p.y-535.)<13.){
  path=min(abs(p.y-534.04)-.749,abs(p.y-537.62-.21*sin(p.x))-.632);
  path=min(path,abs(p.x-503.48+.38*sin(p.y*.912))-.614);
  path+=max(0.,length((p-vec2(502.,535.))*vec2(.72,1.))-6.84);
 }else if(abs(p.x-589.)<13.&&abs(p.y-416.)<15.){
  path=min(abs(p.y-416.145+.246*sin(p.x*.868))-.529,abs(p.x-586.95+.633*sin(p.y*.56))-.417);
  path+=max(0.,length(p-vec2(588.,416.))-9.91);
 }else if(abs(p.x-752.)<14.&&abs(p.y-503.)<10.){
  path=abs(p.y-506.47-.702*sin(p.x*.537))-.253+max(0.,abs(p.x-752.)-10.);
 }else if(abs(p.x-919.)<17.&&abs(p.y-696.)<14.){
  path=min(abs(p.y-693.865+.216*sin(p.x*.812))-.57,abs(p.x-922.46+.33*sin(p.y*.98))-.292);
  path=min(path,abs(p.y-700.881+.19*sin(p.x))-.225);
  path+=max(0.,length((p-vec2(919.,696.))*vec2(.69,1.))-8.61);
 }
 path=min(path,1.-2.*texture2D(countyTrails,p/vec2(1152.,1080.)).r);
 if(path<1.){
  vec3 dust=texture2D(grain,p*.394).rgb-.5;
  float speck=texture2D(grain,p*1.98).g-.5;
  vec3 clay=mix(vec3(.512,.359,.182),vec3(.601,.429,.227),smoothstep(.6,1.75,site.y));
  float chips=smoothstep(.68,.77,texture2D(grain,p*1.41).r);
  float rim=smoothstep(-.26,.12,path)*(1.-smoothstep(.15,.55,path));
  land=mix(land,land*vec3(.69,.75,.53),rim*(.36+dust.g*.4));
  clay=mix(clay,vec3(.515,.434,.308),smoothstep(.54,.84,texture2D(grain,p*.103).b));
  clay*=1.+.135*cos(16.*path)*smoothstep(.06,.38,-path);
  land=mix(land,clay*(.996+dust.g*.498+speck*.36+chips*.26),
   .918*(1.-smoothstep(-.19,.345,path+dust.x*.41+speck*.19)));
 }
 vec2 coord=(p-vec2(400.,432.))/224.;
 if(any(lessThanEqual(coord,vec2(0.)))||any(greaterThanEqual(coord,vec2(1.))))return land;
 vec4 bed=texture2D(town,coord);
 vec3 lo=texture2D(grain,p*.043).rgb;
 vec3 fleck=texture2D(grain,p*.254).rgb;
 vec3 grit=texture2D(grain,p*1.216).rgb;
 float pixel=max(length(dFdx(p)),length(dFdy(p)));
 float soil=.92+.38*(lo.x-.5)+.32*(fleck.r-.5)+.22*(grit.g-.5);
 float green=smoothstep(.43,.69,lo.g*.62+fleck.g*.27+grit.r*.11);
 vec3 garden=mix(bed.rgb,bed.rgb*vec3(.60,.95,.46),green*.79)*soil;
 vec3 ground=mix(land,garden,bed.a);
 vec2 uv=(p-vec2(548.,502.))/vec2(64.,128.);
 if(any(lessThanEqual(uv,vec2(0.)))||any(greaterThanEqual(uv,vec2(1.))))return ground;
 vec4 dist=(texture2D(streetMap,uv)*255.-128.)/150.;
 float trunk=max(dist.r,dist.g);
 float edge=max(trunk,dist.b);
 float wear=(fleck.b-.5)*.20+(grit.r-.5)*.11+(lo.r-.5)*.11;
 float aa=min(.14,pixel*.67);
 float front=dist.a+wear*.8;
 // Mix packed earth with irregular grass at thresholds and along unpaved edges.
 float strip=max(edge+.16,front)+wear;
 vec3 ochre=vec3(.395,.303,.199)*soil;
 vec3 herbs=vec3(.16,.196,.067)*(.61+lo.r*.5+grit.g*.34);
 float verge=(1.-smoothstep(.01,.19,abs(edge+.245+wear)))*smoothstep(.30,.60,lo.y+.16*(grit.x-.5));
 ground=mix(ground,herbs,verge*.64);
 ground=mix(ground,ochre,smoothstep(-.16-aa,.07+aa,strip)*.91);
 // Road surfaces share one continuous layer at a crossing. Secondary paving
 // continues into the street until the main stone courses take precedence.
 float junction=max(dist.b,front);
 float lead=smoothstep(-.085,.06,trunk+wear*.26);
 float apron=smoothstep(-.045,.055,front+wear);
 vec2 q=p+vec2(fleck.r-.5,grit.g-.5)*.009;
 vec2 across=dist.r>dist.g?q.yx:q;
 vec3 granite=flagstone(across,vec2(.405,.205),pixel,fleck,grit);
 vec3 small=flagstone(q,vec2(.254,.149),pixel,fleck,grit);
 vec3 warm=vec3(.458,.395,.313)*small;
 vec3 grey=mix(vec3(.414,.399,.36),vec3(.52,.469,.38),lo.b)*granite;
 vec3 stone=mix(warm,grey,lead)*(.95+.22*(lo.r-.48)+.17*(coarse.r-.46));
 float fade=smoothstep(-.065-aa,.048+aa,max(edge+wear*.48,front-.05));
 float moss=1.-smoothstep(.00,.155,max(edge,front)+wear);
 stone=mix(stone,ochre,moss*.35);
 // Shallow, segmented edging stones. A junction or a doorway interrupts them.
 float vergeBand=1.-smoothstep(.030,.064+aa,abs(trunk-.037+wear*.14));
 vergeBand*=1.-smoothstep(-.14,.005,max(junction,min(dist.x,dist.y)));
 vec3 curb=vec3(.37,.33,.273)*flagstone(across,vec2(.38,.47),pixel,fleck,grit);
 stone=mix(stone,curb,vergeBand*.68);
 return mix(ground,stone,fade*(.88+.12*lead-.17*apron*(1.-lead)));
}
`
