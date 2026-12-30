extends RefCounted

func retreat_at(style):
	return .40 if style=="guard" else .13 if style=="rush" else .24

func skill_order(style):
	return [1,3,0] if style=="ally" else [0,3,1] if style=="rush" else [3,0,1]

func target_cost(m,u,v,d):
	if m.siege and m.breached and u.p.distance_to(m.post)>6. and d>maxf(64.,u.reach*u.reach):return INF
	var difficulty=m.spec.get("difficulty",1)
	if difficulty==0:return d
	var score=d
	if u.role==2 and v.role==1:score*=.38
	if v.hp<v.cap*.3:score*=.65
	if not v.hero and v.resolve<50:score*=.7
	if difficulty>=2 and v.hero and v.primary:score*=.8
	if u.role==2 and v.branch==2:score*=1.7
	if d<=u.reach*u.reach:score*=.2
	if u.style=="balanced" and v.hp<v.cap*.5:score*=.8
	if u.style=="ride" and v.role==1:score*=.5
	if u.style=="guard" and v.role==2:score*=.6
	if u.style=="rush" and v.hero:score*=.5
	if difficulty>=2:
		if v.hp<=u.power:score*=.4
		if v.role==1 and u.role==2:score*=.72
		if difficulty==3:
			if v.target>=0 and v.target<m.units.size() and m.units[v.target].role==1:score*=.65
			if v.hp<v.cap*.55:score*=.78
	return score

func tactics(m,u):
	if u.mode in ["hold","bombard"] or u.rooted>0 or (u.branch==6 and not u.ammo):return
	var dir=1.-2.*u.side
	if u.fallback_until>m.elapsed:return
	if u.fallback_until>0:
		u.fallback_until=0.
		m.assign(u,["attack",m.post if m.siege and m.breached else Vector2(dir*42,u.p.y*.4),-1])
	if not u.recovered and u.hp<u.cap*maxf(retreat_at(u.style),.38 if u.hero and (u.primary or u.lead>=90) else 0.) and not (m.siege and m.breached):
		u.recovered=true
		u.fallback_until=m.elapsed+3.5
		u.orders.clear()
		var retreat=u.p-Vector2(dir*11.,0)
		if m.divided(u.p,retreat):retreat.x=m.barrier+signf(u.p.x-m.barrier)*(m.width+1.)
		m.assign(u,["move",m.constrain(retreat),-1])
		return
	if m.siege:
		if m.breached and u.mode!="focus" and u.goal!=m.post:
			u.orders.clear()
			m.assign(u,["attack",m.post,-1])
		elif not m.breached and u.side==m.wall_team and u.p.distance_squared_to(m.post)<400. and u.mode=="hunt":
			m.assign(u,["guard",u.p,-1])
		return
	if u.flank and u.p.x*dir>(5. if m.spec.get("difficulty",1)>=2 else 8.):
		u.flank=false
		var best=INF
		var prey=null
		for v in m.forces_live[1-u.side]:
			if v.hp<=0 or v.role!=1:continue
			var d=u.p.distance_squared_to(v.p)
			if d<best:
				best=d
				prey=v
		if prey:
			u.orders.clear()
			m.assign(u,["focus",prey.p,prey.id])
