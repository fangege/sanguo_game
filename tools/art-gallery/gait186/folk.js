// A resident owns exactly one gait state. A change of mesh, boat or activity
// can retire its IK state without resetting anyone else's footsteps.
function folk186(actor,lod,time,walk,task,dt,terrain,point,aboard=false){
  const root=actor.root
  const idle=()=>actor.pose(lod,time,0,false,task)
  if(aboard||!root.visible){
    actor.motion186=null
    return idle()
  }
  let m=actor.motion186
  if(!m){
    if(!walk)return idle()
    m=actor.motion186={root,resident:true,pos:root.position.clone(),cycle:0,
      pose(phase,go,clock,params){
        const skin=actor.pose(this.lod,clock,phase,go,this.task)
        this.skin=skin
        this.bones=skin.bones
        this.shape=skin.mesh.scale
        if(go){
          // Keep both grip and prop pose. Add a small counter-swing at the shoulders.
          skin.bones.Chest.rotation.x+=.055*params.pace*params.move
        }
      }}
  }
  const distance=m.pos.distanceTo(root.position)/root.scale.x
  const jumped=distance>Math.max(.82,dt*21)||(!dt&&distance>.001)
  m.pos.copy(root.position)
  m.lod=lod;m.task=task
  if(jumped)m.stride=null
  if(!walk&&(!m.stride||task&&task!==m.previousTask)){
    actor.motion186=null
    return idle()
  }
  m.previousTask=task
  // The distant mesh has simplified legs. Keep distance timing, skip ground probes.
  if(lod>=2){
    m.stride=null
    if(!jumped&&dt>0&&distance>1e-5){
      const speed=Math.min(20,distance/dt)
      m.cycle=(m.cycle+distance/(1.02+.405*speed))%1
    }
    return actor.pose(lod,time,m.cycle*2*Math.PI+Math.PI,walk&&!jumped,task)
  }
  const at=point||[root.position.x/k2+576,root.position.z/L2+540]
  stride185(m,{player:at,moving:walk,follow:-1},{clock:time},terrain,dt)
  if(m.stride)m.cycle=m.stride.cycle
  if(!walk&&m.stride?.rest>.29)actor.motion186=null
  return m.skin
}

// Smooth only the walking section of a route. The simulation's clock, event
// boundaries, boat boarding times, schedules and save data stay on whole minutes.
function sample186(person,minute,state){
  const start=Lp(person,minute,state),fraction=state.sub186
  if(!start.walk||start.boat!=null||!(fraction>0&&fraction<1))return start
  const next=Lp(person,minute+fraction,state)
  return next.walk&&next.activity===start.activity&&next.boat==null&&
    q1(start.p,next.p)<3?next:start
}
