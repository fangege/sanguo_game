 const hand197=folk.person({i:15,job:'农民',id:'罗满仓'})
 group.add(hand197.root);hand197.root.scale.setScalar(.03)
 function crew197(s,dt,t){
  const h=s.hire197,now=s.t+Math.min(.999,fieldClock189())
  const on=W.hired197(s)&&s.day>=h.start&&now>=465&&now<495
  const j=on?(h.last===s.day?h.worked:h.plot)*12:0
  const [x,d]=W.place189(j)
  hand197.root.visible=!!on&&W.dist(s.pos,[x,d])<36
  if(!hand197.root.visible){hand197.motion186=null;carry197(hand197,null,t);return}
  // Three passes along the rows. The simulation owns the harvest even when off screen.
  const r=Math.floor((now-465)/10),q=(now-465)%10
  const fwd=Math.min(1,q/6),p=[x+1.31*(r%2?1-fwd:fwd),d+.32+.576*(r+(r<2?Math.max(0,q-8)/2:0))]
  const walk=q<6||q>=8&&r<2,water=W.skyDay(s.day)!==2&&s.farm.slice(j,j+12).some(b=>b.crop&&!b.dead&&!W.ready189(b))
  hand197.root.position.copy(v(...p));hand197.root.rotation.y=q<6?(r%2?-1:1)*Math.PI/2:q>=8?0:Math.PI
  folk186(hand197,0,t*2,walk,walk?'':'清点',dt,f,p)
  carry197(hand197,water?{p,pour:!walk,tilt:Math.sin(Math.PI*(q-6)*.5)}:null,t)
 }
