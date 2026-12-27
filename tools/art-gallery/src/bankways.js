import {rounded,southFork} from './ridgeways.js'

// Control points are (survey x, survey z, elevation in scene units). Follow
// the low saddle on each side of the academy. Keep junctions out of the
// rounding pass so navigation, cartography and actors share exact endpoints.
const village=[479,604,.344],bend=[479,627.05,.316],cross=[484,628,.271]
const south=[...southFork,.238],gate=[461,625.31,.65]
const northRoad=rounded([[503,537.3,.176],[499,542,.19],[492,546,.27],[487,553,.356],
 [486,561,.421],[483.7,569,.451],[484.3,578,.436],[481.7,588,.437],
 [483,594,.378],[487.6,599,.319],[487.4,603.6,.328],[484.9,604.8,.344],village])
const southRoad=[...rounded([cross,[481,631,.31],[475,634,.329],[472,639,.329],
 [469.4,647,.322],[470.2,654,.294],south]),
 ...rounded([south,[468.5,667,.227],[474,672,.184],[480,673,.168],[483,678,.16],[491,678,.159]]).slice(1)]
const lane=[village,[479.2,606.59,.344],[479.25,608.2,.346],[480.81,613.5,.394],
 [479.4,619.2,.426],[477.58,623.5,.365],bend]
const west=[...rounded([[498.45,631.23,.024],[497.65,631.23,.033],[495.6,630.62,.075],
 [493.55,630.85,.108],[490,630.2,.176],[487,628.9,.237],cross]),
 ...rounded([cross,[479,628.1,.316],[474,627.6,.345],[470,626.1,.425],
 [467,626.46,.498],[464.7,628.22,.565],[462,627.35,.625],gate]).slice(1),[459.93,625,.663]]
const east=rounded([[557.72,591.52,.134],[555.52,591.38,.084],[554.91,594,.061],
 [555.11,598.8,.067],[554.85,602.13,.067],[553.38,607.71,.053],[553.73,611.4,.061],
 [552.72,616,.056],[552.77,621.3,.061],[551.63,625.9,.056],[551.28,629.97,.052],[550.47,631.23,.037]])
const plans=[northRoad,southRoad,lane,[bend,cross],west,east]
export const [northBank,southBank,villageLane,connector,academyRoad,riverWalk]=plans.map(ps=>ps.map(([x,z])=>[x,z]))

// Bin the graded centrelines once. Sample a level tread on the actual
// terrain and fade back into the hillside beyond the grass margin.
const bins=new Map(),key=(x,z)=>Math.floor(x/4)*1024+Math.floor(z/4)
for(const ps of plans)for(let i=1;i<ps.length;i++){
 const [x,z,y]=ps[i-1],[u,v,h]=ps[i],dx=u-x,dz=v-z
 const edge={x,z,y,dx,dz,dy:h-y,inv:1/(dx*dx+dz*dz),quiet:ps===east}
 for(let a=Math.min(x,u)-3;a<=Math.max(x,u)+7;a+=4)
  for(let b=Math.min(z,v)-3;b<=Math.max(z,v)+7;b+=4){
   const k=key(a,b)
   if(!bins.has(k))bins.set(k,[])
   bins.get(k).push(edge)
  }
}
export function bankBed(x,z){
 const near=bins.get(key(x,z))
 if(!near)return
 let best=9,y,quiet
 for(const e of near){
  const u=x-e.x,v=z-e.z,f=Math.max(0,Math.min(1,(u*e.dx+v*e.dz)*e.inv))
  const r=(u-f*e.dx)**2+(v-f*e.dz)**2
  if(r<best){best=r;y=e.y+e.dy*f;quiet=e.quiet}
 }
 if(y===undefined)return
 // Match the existing stone threshold behind the eastern landing.
 if(quiet&&x>557.72)return
 const d=Math.sqrt(best),core=quiet?.62:.87
 const t=Math.max(0,Math.min(1,(d-core)/(quiet?.66:1.98)))
 return {y,weight:1-t*t*(3-2*t),width:.32+Math.max(0,d-core)*.76}
}
