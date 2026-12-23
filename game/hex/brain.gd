extends RefCounted

# The strategic fourth level shares Hard. The same policy runs both sides in autoplay.
func level(b):
	var raw=b.spec.get("difficulty",1)
	return mini(raw,2) if raw is int and raw>=0 and raw<=3 else 1

func step(b):
	if b.winner>=0:return
	var tier=level(b)
	var candidates=attacks(b,tier)
	if candidates:
		var action=choose(b,candidates,tier)
		var unit=b.units[action.id]
		# Let a specialist join before their regiment attacks. Re-evaluate on the next tick.
		if tier>0 and unit.k<7 and b.occupant(unit.p,true)<0:
			for leader in b.units.values():
				if leader.k!=7 or not b.active(leader) or leader.moved or leader.bound>=0:continue
				if not b.leads(leader,unit) or unit.p not in b.reach(leader):continue
				leader.skill=""
				if b.move(leader,unit.p):return
		unit.skill=action.skill
		if not b.attack(unit,action.p):b.hold(unit,true)
		return
	var u=null
	var priority=-1
	for v in b.units.values():
		if not b.active(v):continue
		var rank=[4,6,5,7,3,3,8,2,9][v.k]
		if v.k==7 and not v.moved:rank=10
		if rank>priority:
			u=v
			priority=rank
	if u==null:
		b.finish()
		return
	u.skill=""
	advance(b,u,tier)

# Compare all currently legal strikes. Forecast never draws a random number.
func attacks(b,tier):
	var options=[]
	var goal=b.city if b.phase==b.army.attacker else b.VOID
	var targets={}
	for v in b.units.values():
		if v.s!=b.phase and v.k<8:targets[v.p]=true
	for p in b.structure_tiles():
		if b.protected_site(p,b.phase):targets[p]=true
	for u in b.units.values():
		if not b.active(u):continue
		var original=u.skill
		var skills=[""]
		for name in u.plans:
			if name not in u.used:skills.append(name)
		var area=null
		if u.k==7 and u.mp>0:
			area=b.movement(u,{},true)
			skills.append("斩将")
			if b.can_snipe(u):skills.append("射将")
		for skill in skills:
			u.skill=skill
			var points=targets.keys()
			if skill=="东风":points=[u.p]
			if skill=="救治":
				points=[]
				for v in b.units.values():
					if v.s==u.s and v.k<8 and v.p not in points:points.append(v.p)
			if skill=="水淹":
				for tile in b.arts.fires:
					if tile not in points:points.append(tile)
			var zone=area if b.officer_skill(u) else null
			for p in points:
				if zone==null and skill!="东风" and b.dist(u.p,p)>b.radius(u):continue
				var r={}
				var row=[]
				if skill in b.arts.RANGE:
					r=b.arts.forecast(b,u,p)
					if r:row=[skill,r.value*(1.-r.odds*.005),0]
				else:row=b.preview(u,p,zone)
				if not row:continue
				if u.k==6 and goal!=b.VOID and b.forts[goal]>0 and row[0]!="破墙" and b.objective_distance(u.p,goal)>3:continue
				var score=float(row[1])
				if row[0]=="斩将" and row[2]>=u.hp:continue
				if skill in b.arts.RANGE:
					if tier==0:
						score=(absf(r.loss)+absf(r.hp)*3.)*(1.-r.odds*.005)
						# Use a non-damaging order only if no direct damage is available.
						if score<=0:score=minf(.9,r.value*.005)
					else:
						score+=combo(b,u,r)
				elif tier>0:
					score-=row[2]*.45
					if row[0] in ["斩将","射将","伤将"]:
						var hero=b.units[b.occupant(p,true)]
						score=2.*(row[1]-row[2])
						if row[1]>=hero.hp:score+=150+10*(hero.spirit.x+hero.spirit.y)
					if row[0]=="攻击":
						var id=b.occupant(p)
						if row[1]>=b.army.count[id]:score+=200
						elif row[1]+follow(b,u,p)>=b.army.count[id]:score+=70
					if p==goal or (row[0]=="破墙" and b.wall_key(p)==goal):score+=900
				if score>0:options.append({id=u.id,p=p,skill=skill,score=score})
		u.skill=original
	return options

# Same-phase support: only count units still able to act and strike this target.
func follow(b,u,p):
	var damage=0
	for v in b.units.values():
		if v.k>=7 or not b.active(v) or v.id==u.id or b.dist(v.p,p)>b.radius(v):continue
		var row=b.preview(v,p)
		if row and row[0]=="攻击":damage+=row[1]
	return damage

func combo(b,u,r):
	var extra=0.
	if r.name=="东风":
		for v in b.units.values():
			if v.id==u.id or not b.active(v):continue
			if v.k<7:extra+=6.
			if "火攻" not in v.plans or "火攻" in v.used:continue
			var caster=v.duplicate()
			caster.skill="火攻"
			var best=0.
			for enemy in b.units.values():
				if enemy.s==u.s or enemy.k>=7:continue
				var fire=b.arts.forecast(b,caster,enemy.p)
				if fire:best=maxf(best,fire.loss*(1.-fire.odds*.005))
			extra+=best*(1.+.5*r.power)
		if extra==0. and r.duration==1:return -r.value
	elif r.name=="迷阵":
		# Prioritize a cluster allies can actually hit during the debuff.
		for row in r.rows:
			var victim=b.units[row.id]
			extra+=minf(b.army.count[row.id],follow(b,u,victim.p))*row.effect.penalty*(1.-r.odds*.005)
	elif r.name=="离间":
		extra=minf(follow(b,u,r.at),b.army.count[b.occupant(r.at)])*.5*r.power*(1.-r.odds*.005)
	elif r.name=="火攻":
		for p in r.burn:
			var id=b.occupant(p)
			if id>=0 and b.units[id].s!=u.s:extra+=b.army.count[id]*r.burn[p]*.04
	return extra

func choose(b,options,tier):
	options.sort_custom(func(a,c):return a.score>c.score)
	if tier<2 or options.size()==1:return options[0]
	var best=options[0]
	var value=-INF
	for order in options.slice(0,4):
		var danger=reply(b,order,false)
		if order.skill in b.arts.RANGE:
			var caster=b.units[order.id].duplicate()
			caster.skill=order.skill
			var odds=b.arts.chance(caster,b.arts.counter(b,caster))*.01
			if odds>0.:danger=lerpf(danger,reply(b,order,true),odds)
		var score=order.score-.72*danger
		if score>value:
			value=score
			best=order
	return best

# Independent tactical state. Resolve both possible counter outcomes explicitly.
# No live RNG, end-of-turn contagion rolls or settlement callbacks during search.
func reply(b,order,blocked):
	var sim=b.get_script().new(b.spec)
	sim.units=b.units.duplicate(true)
	sim.land=b.land.duplicate()
	sim.forts=b.forts.duplicate()
	sim.phase=b.phase
	sim.turn=b.turn
	sim.army.count=b.army.count.duplicate()
	sim.army.wall=b.army.wall
	sim.arts.wind=b.arts.wind.duplicate()
	sim.arts.wind_bonus=b.arts.wind_bonus.duplicate()
	sim.arts.fires=b.arts.fires.duplicate(true)
	var unit=sim.units[order.id]
	unit.skill=order.skill
	if order.get("move",false):
		if order.p==unit.p:sim.hold(unit,true)
		elif not sim.move(unit,order.p):return INF
	elif order.skill in sim.arts.RANGE:
		var r=sim.arts.forecast(sim,unit,order.p,blocked)
		sim.arts.resolve(sim,unit,r)
	else:sim.attack(unit,order.p)
	if sim.winner>=0:return -100000. if sim.winner==b.phase else 100000.
	sim.phase=1-b.phase
	sim.begin()
	var worst=0.
	for action in attacks(sim,0):worst=maxf(worst,action.score)
	# Also test enemy advances into a legal firing position (siege engines cannot fire after moving).
	for v in sim.units.values():
		if not sim.active(v) or v.k>=6:continue
		var area=sim.reach(v)
		if sim.phase==sim.army.attacker and sim.city in area:return 100000.
		var original=v.p
		for target in sim.units.values():
			if target.s==v.s or target.k>=7 or sim.protected_site(target.p,v.s):continue
			if sim.dist(original,target.p)>v.mp+sim.radius(v):continue
			for p in area:
				if p==original or sim.dist(p,target.p)>sim.radius(v):continue
				v.p=p
				v.moved=true
				var row=sim.preview(v,target.p)
				v.p=original
				v.moved=false
				if row:
					worst=maxf(worst,row[1]-.45*row[2])
					break
	return worst

func advance(b,u,tier):
	var goal=b.city if b.city!=b.VOID and b.phase==b.army.attacker else b.VOID
	var nearest=99
	# Move an officer onto a compatible formation before it strikes.
	if u.k==7 and not u.moved and u.bound<0:
		var join=u.p
		var value=0.
		var cells=b.reach(u)
		for ally in b.units.values():
			if not b.leads(u,ally) or ally.p not in cells:continue
			var weight=b.army.count[ally.id]*(3. if ally.k==6 and b.spec.siege else 1.)
			var ready=false
			for enemy in b.units.values():
				if enemy.s!=u.s and enemy.k<7 and b.dist(ally.p,enemy.p)<=b.radius(ally):
					ready=true
					break
			if ally.k in [0,1,2,4,5,6]:
				for p in b.structure_tiles():
					if b.protected_site(p,ally.s) and b.dist(ally.p,p)<=b.radius(ally):ready=true
			if not ready:continue
			if ally.p==u.p:weight*=1.25
			if weight>value:
				value=weight
				join=ally.p
		if join!=u.p and b.move(u,join):return
	var troop=b.occupant(u.p) if u.k==7 else -1
	if u.moved or u.k==8 or (troop>=0 and u.bound==troop):
		b.hold(u,true)
		return
	var home=b.city!=b.VOID and b.phase!=b.army.attacker
	if home and b.wall_hp(u.p)>0:
		b.hold(u,true)
		return
	var chase=goal==b.VOID or u.k in [3,7] and b.forts.get(goal,0)>0
	if chase:
		for v in b.units.values():
			if v.s==u.s or v.k>=7 or b.protected_site(v.p,u.s):continue
			var d=b.dist(v.p,u.p)
			if d<nearest:
				nearest=d
				goal=v.p
	if goal==b.VOID or (home and nearest>4 and b.forts[b.city]>0):
		b.hold(u,true)
		return
	# Keep the approach clear for infantry when only a fortified garrison remains.
	var yield_front=not home and b.city!=b.VOID and b.forts[b.city]>0 and u.k==3 and nearest==99
	if yield_front and b.objective_distance(u.p,b.city)>1:
		b.hold(u,true)
		return
	var area=b.reach(u)
	var options=[]
	for p in area:
		if home and b.dist(p,b.city)>4:continue
		var score=b.objective_distance(p,goal)*10.+area[p]*.3
		if yield_front and b.objective_distance(p,b.city)<=1:score+=100
		if b.land[p]=="浅河":score+=2
		if p==b.city and not home:score-=500
		if tier>0 and u.k<6 and p!=u.p and b.objective_distance(p,goal)<=b.radius(u):score-=3.
		options.append({id=u.id,p=p,move=true,skill="",score=-score*12.})
	if not options or not b.move(u,choose(b,options,tier).p):b.hold(u,true)
