import {doors,floorPlan} from './thresholds.js'
import {sites} from './life.js'
import {stepX,stepZ,limit,line} from './walk.js'
import {world} from './changsha.js'
// Local metres and survey-grid units meet here. Both collision and rendering
// use these exact transforms. The player always stays in the survey grid.
export const unit=.032,front=15,sideDoor=6.48*.0304/unit
export function grounds(geo){
 const places=doors.map(title=>{
  const [x0,z0]=sites[title.site][1],plan=floorPlan(title.id)
  const portal=title.id==='school'||title.id==='temple'
  const east=title.id==='school',angle=east?Math.PI/2:0
  const toe=geo.track(x0,z0)??geo.base(x0,z0)+.002
  const lift=east?.028:plan.tomb?0:.012
  const rise=plan.tomb?2.84:0
  const y=toe+lift-rise*unit
  function map(x,z){
   return [x0+(east?z-front:x)*unit/stepX,z0+(east?-x:z-front)*unit/stepZ]
  }
  function local(u,v){
   const a=(u-x0)*stepX/unit,b=(v-z0)*stepZ/unit
   return {x:east?-b:a,z:front+(east?a:b)}
  }
  const origin=world(map(0,0));origin.y=y
  function height(z){
   if(plan.tomb)return y+unit*limit((z-4.45)*.34,0,rise)
   return y+plan.height(z)*unit-lift*limit((z-12)/3,0,1)
  }
  function locate(u,v){
   if(Math.abs(x0-u)>11||Math.abs(z0-v)>11)return
   const {x,z}=local(u,v)
   if(z>front+.00001||z<(plan.tomb?-8.45:-10.21))return
   if(portal&&z>=11.4&&z<=12.73&&Math.abs(x)<(east?11:9.3))return {x,z,clear:false,place}
   const a=Math.abs(x),side=title.id==='temple'?Math.abs(a-sideDoor):Infinity
   if(title.id==='temple'&&z>=12.5&&z<14.32&&(Math.abs(a-4.16)<.71||Math.abs(a-7.98)<.71))return {x,z,clear:false,place}
   if(east&&z>=12.54&&z<13.69&&a<3.99&&a>1.95)return {x,z,clear:false,place}
   if(z>12.54&&a>1.95&&side>1.16)return
   if(Math.abs(x)>(plan.tomb?6.62:8.45))return
   let clear
   if(z>=(plan.tomb?4.4:11.42))clear=a<(plan.tomb?1.44:1.55)||side<.88
   else clear=plan.clear(x,Math.min(z,9.6))
   return {x,z,clear,place,inside:z<12.54,y:height(z)}
  }
  // Bare graded terrain in local metres. The walkable floor already includes
  // the raised courtyard and cannot serve as a foundation datum.
  const groundAt=(x,z)=>(geo.base(...map(x,z))-y)/unit
  const place={title,portal,origin,angle,map,local,locate,plan,height,x0,z0,lift,groundAt}
  return place
 })
 function at(p){
  for(const place of places){const a=place.locate(...p);if(a)return a}
 }
 return {places,at}
}

// Extend the existing stay events. No second NPC, extra boat or change of
// attendance time is needed when a student or pilgrim crosses the threshold.
export function visitorRoutes(people,courts){
 const pupils=people.filter(o=>o.job==='书院学子')
 const pilgrims=people.filter(o=>o.job==='开福香客')
 for(const group of [pupils,pilgrims]){
  const school=group===pupils
  const site=courts.places.find(o=>o.title.id===(school?'school':'temple'))
  for(const [i,o] of group.entries()){
   const events=o.events.filter(e=>school?['晨读','听讲','用斋','习字'].includes(e.activity):e.activity==='开福寺上香')
   const begin=events[0].begin,end=events.at(-1).end
   const target=(school?[[-1.24,-6.47],[1.24,-6.47],[-1.2,-4.53],[1.2,-4.53],[.08,-5.61]]:[[-1.3,-5.8],[1.3,-5.8],[-1.55,1.3],[1.55,1.3],[.64,4.59]])[i]
   const side=target[0]<0?-1:1,way=[[0,15],[side*.75,12.05],[side*1.35,6.6]]
   if(!school&&i<2)way.push([side*1.35,.2])
   way.push(target)
   const route=line(way)
   for(const event of events)event.at=t=>{
    const inbound=t-begin<end-t
    const f=limit((inbound?t-begin:end-t)/(7+i),0,1)
    const {p:[x,z],yaw}=route.at(f)
    return {activity:event.activity,inside:z<13.05&&z>10.92,p:[...site.map(x,z),site.height(z)],yaw:site.angle+(f===1?Math.PI:yaw+(inbound?0:Math.PI)),walk:f<1}
   }
  }
 }
}
