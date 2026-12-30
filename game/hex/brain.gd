extends RefCounted
var orders=preload("res://game/hex/orders.gd").new()

# The strategic fourth level shares Hard. The same policy runs both sides in autoplay.
func level(b):
	var raw=b.spec.get("difficulty",1)
	return mini(raw,2) if raw is int and raw>=0 and raw<=3 else 1

func step(b):
	if b.winner>=0:return
	var tier=level(b)
	if b.urban():
		var climber=b.units.get(b.ladder.climber)
		if climber and b.active(climber) and b.hostile(b.ladder.top,climber.s) and b.attack(climber,b.ladder.top):return
		if b.ladder.rider>=0 and b.ladder.think(b):return
		if (tier>0 or b.ladder.raised) and orders.capture(b):return
		if b.ladder.rider<0 and b.ladder.think(b):return
		if tier==2 and b.breached() and orders.rotate(b):return
	if b.urban() and b.phase!=b.army.attacker:
		if orders.protect_keep(b):return
		if orders.counter_fire(b,tier):return
		if orders.recall(b,tier):return
	var candidates=attacks(b,tier)
	# A finishing strike that returns to safety need not wait for an escort.
	for option in candidates:
		if option.skill not in ["斩将","射将"]:continue
		var victim=b.units[b.occupant(option.p,true)]
		if option.hit<victim.hp:continue
		var attacker=b.units[option.id]
		var danger=exposure(b,attacker,attacker.p,b.escort_of(attacker),victim.id)
		if danger+option.back+reserve_hp(b,attacker)>=attacker.hp:continue
		attacker.skill=option.skill
		if b.attack(attacker,option.p):return
		attacker.skill=""
	if b.urban() and b.phase==b.army.attacker and not b.breached() and assign_fire_support(b):return
	# Seek protection before spending the officer's action. Moving the escort
	# later in the turn must also account for its passenger.
	for hero in b.units.values():
		if hero.k!=7 or not b.active(hero) or hero.moved or hero.mp<=0:continue
		if shelter(b,hero):return
	if candidates:
		var action=choose(b,candidates,tier)
		var unit=b.units[action.id]
		unit.skill=action.skill
		var deck=b.urban() and unit.k==6 and unit.s==b.army.attacker and b.on_wall(action.p) and b.occupant(action.p)>=0
		if not b.attack(unit,action.p):b.hold(unit,true)
		elif deck and b.wall_hp(action.p)>0:b.note="压制墙头 · 剩余耐久 %d"%b.wall_hp(action.p)
		return
	if b.urban() and b.phase!=b.army.attacker and orders.sortie(b,tier):return
	var u=null
	var priority=-1
	for v in b.units.values():
		if not b.active(v):continue
		var rank=orders.priority(b,v,tier)
		if rank>priority:
			u=v
			priority=rank
	if u==null:
		b.finish()
		return
	u.skill=""
	if b.ladder.aboard(u):
		b.hold(u,false)
		return
	advance(b,u,tier)

# Compare all currently legal strikes. Forecast never draws a random number.
func attacks(b,tier):
	var options=[]
	var goal=b.city if b.phase==b.army.attacker else b.VOID
	if b.urban() and goal!=b.VOID and not b.breached():goal=entry(b)
	var bombard=orders.gun_goal(b,tier) if b.urban() and goal!=b.VOID else b.VOID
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
		if u.k==7 and u.mp>0 and (b.charge_origin(u) or b.can_snipe(u)):
			area=b.movement(u,{},true)
			if b.charge_origin(u):skills.append("斩将")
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
				if b.urban() and row[0]=="破墙":
					if u.k==6:
						if p!=bombard:continue
					elif b.breached() or (p!=goal and u.k!=3):continue
				if u.k==6 and goal!=b.VOID and not b.breached() and row[0]!="破墙" and not b.close_combat(u,p) and b.objective_distance(u.p,goal)>b.radius(u):continue
				var score=float(row[1])
				if row[0]=="斩将":
					if row[2]>=u.hp:continue
					if row[2]>0 and (u.hp<=40 or u.hp-row[2]<=reserve_hp(b,u)):
						var victim=b.units[b.occupant(p,true)]
						if row[1]<victim.hp or not last_officer(b,victim):continue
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
						if row[1]>=hero.hp:score+=150+10*hero.spirit+(70 if hero.primary else 0)
					if row[0]=="攻击":
						var id=b.occupant(p)
						var morale=b.units[id].resolve
						if morale<50:score+=30 if morale>=30 else 65
						if row[1]*5>b.army.count[id] and morale<=6:score+=170
						if row[1]>=b.army.count[id]:score+=200
						elif row[1]+follow(b,u,p)>=b.army.count[id]:score+=70
					if p==goal or (row[0]=="破墙" and b.wall_key(p)==goal):score+=900
				if b.urban() and row[0]=="破墙":score+=500
				if b.urban() and tier>0 and u.s!=b.army.attacker and b.land[p] in ["缺口",b.bridge_name(),"城内","主城"]:score+=150
				score+=orders.attack_score(b,u,p,row[0],tier)
				if b.urban() and row[0]=="破墙" and u.k==6 and p==bombard:score+=900
				if score>0:options.append({id=u.id,p=p,skill=skill,score=score,hit=row[1],back=row[2]})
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
	# Local judgement: the first regiment with a target acts independently.
	if tier==0 and not options[0].get("move",false):
		var id=options[0].id
		var pos=b.units[id].p
		var first=options[0]
		for action in options:
			if action.id!=id:continue
			var d=b.dist(pos,action.p)-b.dist(pos,first.p)
			if b.urban() and b.phase!=b.army.attacker and b.units[id].k in [3,6] and not orders.invaded(b):
				if action.score>first.score:first=action
			elif d<0 or (d==0 and action.score>first.score):first=action
		return first
	options.sort_custom(func(a,c):return a.score>c.score)
	if tier<2 or options.size()==1:return options[0]
	# Do not search exchanges that cannot change the primary objective.
	if b.urban() and options[0].score-options[1].score>400.:return options[0]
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
	sim.ladder.copy_from(b.ladder)
	sim.routed=b.routed.duplicate()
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
	if sim.phase==sim.army.attacker:sim.turn+=1
	sim.begin()
	var worst=0.
	for action in attacks(sim,0):worst=maxf(worst,action.score)
	# Also test enemy advances into a legal firing position (siege engines cannot fire after moving).
	for v in sim.units.values():
		if not sim.active(v) or v.k>=7:continue
		var area=sim.reach(v)
		if sim.phase==sim.army.attacker and sim.city in area:return 100000.
		var original=v.p
		for target in sim.units.values():
			if target.s==v.s or target.k>=7 or (sim.protected_site(target.p,v.s) and v.k!=3):continue
			if sim.dist(original,target.p)>v.mp+sim.radius(v)+int(v.k==3 and sim.urban()):continue
			for p in area:
				if p==original or sim.dist(p,target.p)>(1 if v.k==6 else sim.radius(v,p)):continue
				v.p=p
				v.moved=true
				var row=sim.preview(v,target.p)
				v.p=original
				v.moved=false
				if row:
					worst=maxf(worst,row[1]-.45*row[2])
					break
	return worst

# Concentrate on one section. Once a passage exists, retarget the
# courtyard instead of grinding down the rest of the curtain.
func entry(b):
	var best=b.gate
	var cost=INF
	for p in b.forts:
		var value=(b.wall_hp(p)+abs(p.y-b.gate.y)*.08*b.spec.gate_hp) if b.wall_hp(p)>0 else -10+abs(p.y-b.gate.y)
		if value<cost:
			cost=value
			best=p
	return best

# Reverse flood ignores transient congestion but never treats a moat or
# adjacent intact wall as a route. The chosen move still requires real MP.
func distances(b,target):
	var field={target:0}
	var queue=[target]
	while queue:
		var p=queue.pop_front()
		for d in b.DIR:
			var t=p+d
			if t in field or b.land.get(t,"山峰") in ["山峰","护城河"] or b.wall_hp(t)>0:continue
			field[t]=field[p]+1
			queue.append(t)
	return field

# Approach a firing position on the threatened flank. This runs only after
# legal attacks have been considered. Never use a broken section as a ladder.
func redeploy(b,u,passenger):
	var threats=[]
	for v in b.units.values():
		if v.s==u.s or v.k>=7:continue
		if b.column(v.p)>b.WALL_X:return false
		if b.column(v.p)>=b.WALL_X-5:threats.append(v)
	if threats.is_empty():return false
	var paths={}
	var area=b.movement(u,paths)
	var steps={u.p:0}
	var prev={}
	var queue=[u.p]
	var best=u.p
	var best_score=-INF
	while queue:
		var p=queue.pop_front()
		if b.on_wall(p):
			var score=-steps[p]*5.
			var coverage=0.
			for v in threats:
				var d=b.dist(p,v.p)
				var priority=1.5 if v.k==6 or b.column(v.p)>=b.WALL_X-1 else 1.
				if d<=b.radius(u,p):
					coverage+=priority*(45. if d==1 else 100.)
				else:
					score-=minf(4.,d-b.radius(u,p))
			score+=coverage
			if coverage>0 and score>best_score:
				best_score=score
				best=p
		for delta in b.DIR:
			var q=p+delta
			if q in steps or (b.column(q)<=b.WALL_X and not b.on_wall(q)):continue
			if not b.can_enter(u,q,p) or b.occupant(q)>=0:continue
			if (passenger or b.on_wall(q)) and b.occupant(q,true)>=0:continue
			steps[q]=steps[p]+1
			prev[q]=p
			queue.append(q)
	if best_score==-INF:return false
	while not area.has(best):best=prev[best]
	if best==u.p:
		b.hold(u,true)
		return true
	if passenger and last_officer(b,passenger) and exposure(b,passenger,best,u)+reserve_hp(b,passenger)>=passenger.hp:return false
	return b.move(u,best)

func siege_move(b,u,home,passenger,tier):
	if home and u.k in orders.LINE and u.p==b.city and b.breached() and b.units.values().any(func(v):return v.s!=u.s and v.k in orders.LINE and b.dist(v.p,b.city)<=b.MOVE[v.k]+b.arts.move_bonus(v)):
		b.hold(u,true)
		return
	if home and u.k in [3,6] and redeploy(b,u,passenger):return
	if home and u.k in orders.LINE and orders.take_cover(b,u,passenger):return
	var broken=b.breached() or (b.ladder.raised and (home or b.column(u.p)>=b.WALL_X))
	var gap=entry(b)
	var aim=gap if home or not broken else b.city
	if home:
		# The reserve holds behind the sortie and intercepts intruders.
		var nearest=99
		for enemy in b.units.values():
			if enemy.s==u.s or b.column(enemy.p)<b.WALL_X-int(tier==0 and broken):continue
			var distance=b.dist(enemy.p,b.city)
			if distance<nearest:
				nearest=distance
				aim=enemy.p
	var ranged=u.k in [3,6]
	var keep_clear=false
	if ranged and not home:
		for v in b.units.values():
			if v.s==u.s and v.k in [0,1,2,4,5] and b.column(v.p)<b.WALL_X:
				keep_clear=true
				break
		if broken:
			var nearest=INF
			for v in b.units.values():
				if v.s==u.s or b.wall_hp(v.p)>0:continue
				var priority=b.dist(v.p,gap)+b.dist(u.p,v.p)
				if priority<nearest:
					nearest=priority
					aim=v.p
	if tier==0 and broken and not ranged and (home or b.column(u.p)>=b.WALL_X) and b.turn+6<b.limit:
		aim=orders.nearest(b,u,aim)
	var siege_gun=not home and u.k==6
	var fire_at=orders.gun_goal(b,tier) if siege_gun else b.VOID
	if fire_at!=b.VOID:aim=fire_at
	var field=distances(b,aim)
	var area=b.reach(u)
	var best=u.p
	var cost=INF
	var reserve=not home and tier>0 and u.id==orders.reserve(b,tier)
	var post=orders.post(b,u,tier,gap) if home and not ranged else b.VOID
	# Give a nearby shield or spear unit the bridge. A distant or stranded
	# infantryman must not keep the cavalry waiting indefinitely.
	var yield_bridge=false
	if not home and tier>0 and not broken and b.moat and u.k in [4,5] and b.turn+3<b.limit and b.column(u.p)<b.BRIDGE_X:
		var bridge=b.at(b.BRIDGE_X,b.gate.y)
		for v in b.units.values():
			if v.s==u.s and v.k in [1,2] and b.column(v.p)<b.WALL_X and b.dist(v.p,bridge)<=2:
				yield_bridge=true
				break
	var inside=false
	if home:
		for foe in b.units.values():
			if foe.s!=u.s and b.column(foe.p)>b.WALL_X:inside=true
	for p in area:
		if home and b.column(p)<(b.BRIDGE_X if tier==0 and broken else b.WALL_X):continue
		var value=field.get(p,99)*12.+area[p]*.25
		if ranged:
			var distance=b.dist(p,aim)
			if distance<=b.radius(u,p) and not b.screened(p,aim) and (u.k!=3 or b.clear_shot(p,aim)):value=6.-distance
			if u.k==3 and not home and not broken:
				# Seek a clear shot from beside the crossing, leaving the bridge to melee.
				if b.dist(p,b.gate)<=b.radius(u) and b.clear_shot(p,b.gate):
					value-=38.
					if b.fire_support(u):value-=70.
				for top in b.forts:
					if b.wall_hp(top)>0 and b.occupant(top)>=0 and b.dist(p,top)<=b.radius(u) and b.clear_shot(p,top):
						value-=26.
			if home and b.on_wall(p) and not inside:value=-80.
			if keep_clear and b.land[p] in [b.bridge_name(),"缺口"]:value+=45. if tier else 14.
			if not home and not broken and u.k==6 and distance<=b.radius(u):value-=45.
			if fire_at!=b.VOID and distance<=b.radius(u):
				value-=90.
				if b.dist(p,b.gate)<=b.radius(u):value-=15.
				if tier==0:
					if b.column(p)==5:value-=8.
				else:
					# Use maximum range and leave the crossing to melee troops.
					value+=orders.danger(b,u,p)*15.+(b.radius(u)-distance)*12.
					if b.tower_ready() and b.dist(p,b.tower)<=b.tower_range():
						value+=8.*(b.tower_range()-b.dist(p,b.tower))
					if tier==2 and b.tower_ready() and b.dist(p,b.tower)<=b.radius(u):value-=5.
		elif home:
			if not inside and (tier>0 or not broken):
				value=b.dist(p,post)*10.+area[p]*.25
			elif tier==0 and not inside:
				if p==gap:value-=2.
				elif p==post:value-=1.
				if b.column(p)==b.WALL_X and p!=gap:value+=8.
			if inside and tier==2 and b.dist(aim,b.city)<=2 and p==b.city:value-=80.
		elif reserve:
			value=b.dist(p,b.at(4,6))*10.+area[p]*.25
		elif tier>0:
			if b.land[p]==b.bridge_name():value+=5.
			if yield_bridge:
				if b.column(p)>=b.BRIDGE_X:value+=80.
				elif p==b.at(b.BRIDGE_X-1,b.gate.y):value+=25.
			if p in b.forts and b.wall_hp(p)==0:value-=4.
			if tier==2 and b.column(p)>=b.WALL_X:
				value+=orders.danger(b,u,p)*5.
				if b.column(p)>b.WALL_X:value-=12.
		if not home and not broken and u.k!=6 and b.units.has(7*u.s+6) and p==b.at(5,4) and tier==0:value+=24.
		if p in b.arts.fires and tier>0:value+=10.
		if passenger and p!=u.p:
			var danger=exposure(b,passenger,p,u)
			if danger+reserve_hp(b,passenger)>=passenger.hp and last_officer(b,passenger):continue
			value+=danger*.08
		if not home and p==b.city and (tier>0 or aim==b.city):value=-1000.
		if value<cost:
			best=p
			cost=value
	if best==u.p or not b.move(u,best):
		b.hold(u,true)
		if reserve and not u.moved:b.note=u.title+" 留作预备队"
	elif home and not ranged and not inside and best==post:
		b.note=u.title+[" 迎击敌军"," 镇守缺口" if broken else " 驻守城门"," 拱卫主城"][tier]

func advance(b,u,tier):
	var goal=b.city if b.city!=b.VOID and b.phase==b.army.attacker else b.VOID
	var nearest=99
	# An officer without a safe escort stays behind the line, never chases.
	if u.k==7 or u.moved or u.k==8:
		b.hold(u,true)
		return
	var passenger=b.units.get(b.companion(u))
	var home=b.city!=b.VOID and b.phase!=b.army.attacker
	if home and b.wall_hp(u.p)>0 and not b.high_bow(u):
		b.hold(u,true)
		return
	if b.urban():
		siege_move(b,u,home,passenger,tier)
		return
	var chase=goal==b.VOID or u.k==3 and b.forts.get(goal,0)>0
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
	if b.city==b.VOID and tier==2 and u.k in [4,5]:
		goal=orders.flank(b,u,area,goal)
	var options=[]
	var risk=exposure(b,passenger,u.p,u) if passenger else 0.
	for p in area:
		if home and b.dist(p,b.city)>4:continue
		var score=b.objective_distance(p,goal)*10.+area[p]*.3
		if yield_front and b.objective_distance(p,b.city)<=1:score+=100
		if b.land[p]=="浅河":score+=2
		if p==b.city and not home:score-=500
		elif passenger:
			var danger=exposure(b,passenger,p,u)
			if danger>risk and danger+reserve_hp(b,passenger)>=passenger.hp:continue
			score+=danger*(.55 if b.turn<=3 or passenger.hp<=40 else .20)
		if tier>0 and u.k<6 and p!=u.p and b.objective_distance(p,goal)<=b.radius(u):score-=3.
		options.append({id=u.id,p=p,move=true,skill="",score=-score*12.})
	if not options or not b.move(u,choose(b,options,tier).p):b.hold(u,true)

func last_officer(b,hero):
	for v in b.units.values():
		if v.k==7 and v.s==hero.s and v.id!=hero.id:return false
	return true

func reserve_hp(b,hero):
	return 35 if last_officer(b,hero) else 29 if hero.primary or hero.lead>=90 else 18

# Conservative next-turn pressure in HP units. Count multiple attackers,
# even if they have already spent this turn. This is a positional estimate,
# not an attack permission or a change to actual combat damage.
func exposure(b,hero,p,troop,removed=-1):
	if hero.s!=b.army.attacker and b.wall_hp(p)>0:return 0.
	var strength=0.
	if troop:
		var n=b.army.count[troop.id]
		strength=minf(.8,n/(n+700.*b.Army.ARMOR[troop.k]))
	var pressure=0.
	for v in b.units.values():
		if v.s==hero.s or v.id==removed:continue
		if v.k==8 and b.wall_hp(v.p)<=0:continue
		var d=b.dist(v.p,p)
		var reach=b.radius(v) if v.k!=7 else 2
		var pace=0 if v.k>=6 else maxi(0,b.MOVE[v.k]+b.arts.move_bonus(v))
		var strike=0.
		if d<=reach: strike=20.
		elif d<=reach+pace: strike=10.
		strike*=1.-strength
		if v.k==7:
			var ride=maxi(0,b.MOVE[4]+b.arts.move_bonus(v)+v.get("gear",{}).get("move",0))
			if d<=ride and not b.stronghold(p) and (b.charge_origin(v) or b.can_snipe(v)):
				strike=maxf(strike,(20.+.8*v.war+25.*b.martial(v))*(1.-strength)*100./(100.+b.duel_defense(hero)))
			for spell in v.plans:
				if spell in ["火攻","雷击","水淹"] and spell not in v.used and d<=b.arts.RANGE[spell]+1:
					strike=maxf(strike,18.)
		pressure+=strike
	if p in b.arts.fires:pressure+=25.
	return pressure

# Once the siege closes, keep an assault unit free to advance. Otherwise
# every surviving melee unit can be tied to a cautious officer indefinitely.
func assault_unit(b):
	if b.city==b.VOID or b.phase!=b.army.attacker or b.turn<3:return -1
	var best=-1
	var value=-INF
	for u in b.units.values():
		if u.s!=b.phase or u.k not in [0,1,2,4,5]:continue
		var score=b.army.count[u.id]-100*b.dist(u.p,b.city)
		if b.companion(u)<0:score+=100000
		if score>value:
			best=u.id
			value=score
	return best

# Move only an unassigned officer, using a legal path. No forced displacement
# of another commander or risk to a vulnerable last officer.
func assign_fire_support(b):
	var best=0.
	var leader=null
	var dest=b.VOID
	for hero in b.units.values():
		if not b.fire_adviser(hero) or not b.active(hero) or hero.moved or hero.mp<=0 or hero.bound>=0:continue
		var routes=null
		for kind in [6,3]:
			var troop=b.units.get(hero.s*7+kind)
			if troop==null or b.companion(troop)>=0 or b.dist(hero.p,troop.p)>hero.mp:continue
			if b.land[troop.p] in [b.bridge_name(),"缺口"]:continue
			if routes==null:routes=b.reach(hero)
			if troop.p not in routes:continue
			var danger=exposure(b,hero,troop.p,troop)
			if danger>=40. or danger+reserve_hp(b,hero)>=hero.hp:continue
			var score=55. if kind==6 else 45.
			if b.dist(troop.p,b.gate)<=b.radius(troop) and not troop.done:score+=24.
			score+=7.*b.grade(hero,troop)
			score-=routes[troop.p]+danger
			if score>best:
				best=score
				leader=hero
				dest=troop.p
	if leader==null:return false
	leader.skill=""
	return b.move(leader,dest)

func shelter(b,hero):
	if b.urban() and hero.s!=b.army.attacker and hero.p==b.city:return false
	if hero.s!=b.army.attacker and b.wall_hp(hero.p)>0:return false
	var escort=b.escort_of(hero)
	var screen=b.urban() and hero.s!=b.army.attacker and not orders.invaded(b) and not orders.threats(b).is_empty()
	var point=assault_unit(b)
	var release=escort!=null and escort.id==point
	var risk=exposure(b,hero,hero.p,escort)
	var margin=reserve_hp(b,hero)
	if escort and not release and (risk==0. or (risk+margin<hero.hp and risk<40.)):return false
	var best=hero.p
	var value=risk+(9. if release else 0.)
	for p in b.reach(hero):
		if p==hero.p:continue
		if b.urban():
			if hero.s!=b.army.attacker and b.column(p)<=b.WALL_X:continue
			if b.land[p] in [b.bridge_name(),"缺口"]:continue
		var troop=b.units.get(b.occupant(p))
		if troop and troop.id==point:continue
		if screen and troop and troop.k in [4,5]:continue
		var fort=hero.s!=b.army.attacker and b.wall_hp(p)>0
		# Leave a regiment only if a retreat is necessary. Never use a
		# free move just to get an unescorted officer into casting range.
		if not troop and not fort and not release and (risk==0. or (escort and risk+margin<hero.hp)):continue
		var danger=exposure(b,hero,p,troop)
		if danger>0. and danger+margin>=hero.hp and danger>=risk:continue
		var score=danger+b.dist(hero.p,p)*1.5
		if release and not troop and not fort:
			if danger>risk or b.dist(p,b.city)<=b.dist(hero.p,b.city):continue
		if fort:score-=50.
		if troop:
			score-=12.+minf(12.,b.army.count[troop.id]*.008)
			score-=4.*b.grade(hero,troop)
			if hero.lead>40 and "离间" not in troop.effects:
				if troop.resolve<50:score-=6.
				for friend in b.units.values():
					if friend.s==hero.s and friend.k<7 and b.dist(friend.p,p)==1 and b.companion(friend)<0:
						score-=minf(3.,(hero.lead-40)*.05)
			if troop.k in [1,2,3,6]:score-=4.
		if score<value:
			value=score
			best=p
	if best==hero.p:return false
	hero.skill=""
	return b.move(hero,best)
