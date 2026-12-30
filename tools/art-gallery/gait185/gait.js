// Distances are in unscaled skeleton units. The actor faces local +Z.
// Compute from the final rendered transform after path, collision and game logic.
function stride185(rig,sim,action,ground,dt=0,skip=false){
  const {root,bones:b}=rig, pos=root.position, yaw=root.rotation.y, scale=root.scale.x
  const clamp=(v,a=0,c=1)=>Math.min(c,Math.max(a,v))
  const smooth=v=>{v=clamp(v);return v*v*(3-2*v)}
  const vec=(x=0,y=0,z=0)=>pos.clone().set(x,y,z)
  const sin=Math.sin, cos=Math.cos, tau=2*Math.PI
  const cs=cos(yaw),sn=sin(yaw)
  const local=v=>vec(v.x*cs-v.z*sn,v.y,v.z*cs+v.x*sn)
  const world=v=>vec(v.x*cs+v.z*sn,v.y,v.z*cs-v.x*sn)
  const running=sim.moving&&!skip&&!sim.ride
  if(skip||sim.ride||sim.follow>=0||action.jump||action.cut||!root.visible){
    rig.stride=null
    b.Hip.rotation.z=0
    rig.pose(action.phase,running,action.clock,action)
    return
  }
  let g=rig.stride
  const delta=g?pos.clone().sub(g.pos).divideScalar(scale):vec()
  const dist=Math.hypot(delta.x,delta.z)
  let turn=g?Math.atan2(sin(yaw-g.yaw),cos(yaw-g.yaw)):0
  if(!g||dist>Math.max(.82,dt*21)||Math.abs(delta.y)>.85||(!dt&&dist>.001)){
    g=rig.stride={pos:pos.clone(),yaw,cycle:0,speed:0,amount:0,lean:0,
      legs:[{side:1},{side:-1}],rest:1}
    turn=0;dt=0
  }
  // A redraw of the same frame must not advance or clear a contact.
  if(dt>0){
    const moving=dist>1e-5
    if(moving){
      const v=clamp(dist/dt,0,20)
      if(g.rest>.24){
        g.cycle=0
        for(const leg of g.legs){leg.last=null;leg.lock=null}
      }
      g.speed=g.rest>.12?v:g.speed+(v-g.speed)*(1-Math.exp(-dt*18))
      // Longer aerial phase on fast overland routes. Avoid spinning the legs.
      const stride=1.02+g.speed*(.443-.134*smooth((g.speed-4)/14))
      g.cycle=(g.cycle+dist/stride)%1
      g.stride=stride
      g.rest=0
      g.amount+=(1-g.amount)*(1-Math.exp(-dt*25))
    }else{
      g.rest+=dt
      g.amount*=Math.exp(-dt*19)
    }
    g.lean+=(clamp(-turn/dt*.038,-.16,.16)-g.lean)*(1-Math.exp(-dt*11))
    g.pos.copy(pos)
  }
  if(Math.abs(turn)>.55)for(const leg of g.legs){leg.lock=null;if(!sim.moving)leg.last=null}
  g.yaw=yaw
  if(g.rest>.29){
    // Leave the stock idle and tool poses intact. Avoid probing terrain at rest.
    b.Hip.rotation.z=0
    for(const leg of g.legs)leg.lock=null
    rig.pose(0,false,action.clock,{...action,move:0,pace:0})
    return
  }
  const run=smooth((g.speed-5)/11)
  // A forward thigh coincides with the opposite arm reaching forward.
  const phase=tau*g.cycle+Math.PI
  rig.pose(phase,running,action.clock,{...action,move:g.amount,pace:run})
  const hip=b.Hip
  hip.rotation.z=g.lean*g.amount
  b.Spine.rotation.z+=g.lean*g.amount*.35
  b.Spine.rotation.x+=.062*run*g.amount
  b.Chest.rotation.y+=.075*run*g.amount*sin(phase)
  const reach=.30+.091*run, stride=g.stride||2
  const feet=g.legs
  // Probe only walkable heights close to the active floor, never another storey.
  function height(v){
    const offset=world(v)
    const h=ground.floor(sim.player[0]+offset.x*scale/k2,sim.player[1]+offset.z*scale/L2)
    const d=(h-pos.y)/scale
    return Number.isFinite(d)&&Math.abs(d)<.27?d:0
  }
  hip.position.set(.031*cos(g.cycle*tau)*g.amount,.837-(.039+.041*run)*g.amount*(.5+.5*cos(g.cycle*2*tau)),0)
  for(const leg of feet){
    const side=leg.side, p=(g.cycle+(side===1?0:.5))%1
    const across=(p>.5?p-1:p)*stride
    const stance=Math.abs(across)<=reach
    const t=clamp((p*stride-reach)/(stride-2*reach))
    let x=side*(.116-.035*run*g.amount),z=-across,lift=0,roll=0
    const stopped=g.rest>0
    if(stopped){
      // Bring the free foot in first, then release the supporting foot.
      const u=leg.last?smooth((g.rest-(leg.last.planted ? .105 : 0))/.16):1
      const a=leg.last
      x=a?a.x+(.116*side-a.x)*u:.116*side
      z=a?a.z*(1-u):0
      lift=a?a.lift*(1-u)+.064*sin(Math.PI*u):0
      roll=a?a.roll*(1-u):0
      if(u>0)leg.lock=null
    }else if(stance){
      const v=across/reach
      roll=(.29+.15*run)*smooth((v-.45)/.55)-.13*(1-run)*smooth((-v-.54)/.46)
    }else{
      leg.lock=null
      const swing=sin(Math.PI*t)
      z=reach*(2*smooth(t)-1)-(.068+.04*run)*sin(tau*t)
      lift=(.105+.19*run)*swing*(1+.51*cos(Math.PI*t))
      roll=(.29+.15*run)*(1-t)-.13*(1-run)*t+(.28+.48*run)*swing*(1-.75*t)
    }
    if(!stopped&&!stance){
      // At startup lift the swing leg progressively out of the neutral pose.
      const takeoff=smooth(g.amount)
      lift*=takeoff;roll*=takeoff;z*=takeoff
    }
    let base=vec(x,0,z)
    if(leg.lock){
      const held=local(leg.lock.clone().sub(pos).divideScalar(scale))
      if(Math.abs(held.z-z)<.155&&Math.abs(held.x-x)<.16&&Math.abs(held.y)<.24)base=held
      else leg.lock=null
    }
    if(!leg.lock){
      base.y=height(base)
      if(stance&&!stopped){
        leg.lock=world(base).multiplyScalar(scale).add(pos)
        leg.heading=yaw
      }
    }
    if(!stopped)leg.last={x:base.x,z:base.z,roll,lift,planted:stance}
    // Tilt the sole to the surface, then roll about the heel or ball of the foot.
    const heading=leg.lock?leg.heading-yaw:0
    leg.twist=heading
    const front=height(vec(base.x+.16*sin(heading),0,base.z+.16*cos(heading)))
    const slope=clamp(Math.atan2(base.y-front,.16),-.32,.32)
    const pitch=slope+roll, pivot=roll>0?.188:-.064
    const ankle=base.clone()
    ankle.y+=lift+pivot*sin(pitch)+.1*cos(pitch)-pivot*sin(slope)
    const along=pivot*(cos(slope)-cos(pitch))+.1*sin(pitch)
    ankle.z+=along*cos(heading)
    ankle.x+=along*sin(heading)
    leg.goal=ankle
    leg.pitch=pitch
    const thigh=b['Thigh'+side],calf=b['Calf'+side],foot=b['Foot'+side]
    leg.socket=thigh.position.clone().applyQuaternion(hip.quaternion)
    const dz=ankle.z-leg.socket.z,dx=ankle.x-leg.socket.x-hip.position.x
    const length=calf.position.length()+foot.position.length()-.003
    hip.position.y=Math.min(hip.position.y,ankle.y-leg.socket.y+Math.sqrt(Math.max(.16,length*length-dz*dz-dx*dx)))
  }
  // Analytic two-link IK. Use the actual rest offsets, including lateral knee offsets.
  for(const leg of feet){
    const side=leg.side,thigh=b['Thigh'+side],calf=b['Calf'+side],foot=b['Foot'+side]
    const a=calf.position.length(),c=foot.position.length()
    const dir=leg.goal.clone().sub(leg.socket).sub(hip.position)
    const d=clamp(dir.length(),Math.abs(a-c)+.001,a+c-.001)
    dir.normalize()
    const pole=vec(side*.065,0,1)
    pole.addScaledVector(dir,-pole.dot(dir)).normalize()
    const u=(a*a+d*d-c*c)/(2*d)
    const upper=dir.clone().multiplyScalar(u).addScaledVector(pole,Math.sqrt(Math.max(0,a*a-u*u)))
    const lower=dir.multiplyScalar(d).sub(upper)
    const q=hip.quaternion.clone().invert()
    thigh.quaternion.setFromUnitVectors(calf.position.clone().normalize(),upper.normalize().applyQuaternion(q))
    q.premultiply(thigh.quaternion.clone().invert())
    calf.quaternion.setFromUnitVectors(foot.position.clone().normalize(),lower.normalize().applyQuaternion(q))
    q.premultiply(calf.quaternion.clone().invert())
    foot.quaternion.setFromAxisAngle(vec(1,0,0),leg.pitch)
      .premultiply(q.clone().setFromAxisAngle(vec(0,1,0),leg.twist)).premultiply(q)
    b['Toe'+side].rotation.x=0
    const hem=b['Hem'+side]
    hem.quaternion.copy(thigh.quaternion).slerp(q.identity(),.16)
  }
}
