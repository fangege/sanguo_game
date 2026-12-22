extends RefCounted
# Produce one legal order per tick. A moving unit can be selected again.
func step(b):
	if b.winner>=0:return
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
				for p in b.forts:
					if b.protected_site(p,ally.s) and b.dist(ally.p,p)<=b.radius(ally):ready=true
			if not ready:continue
			if ally.p==u.p:weight*=1.25
			if weight>value:
				value=weight
				join=ally.p
		if join!=u.p and b.move(u,join):return
	var goal=b.city if b.city!=b.VOID and b.phase==b.army.attacker else b.VOID
	var best=-1
	var aim=b.VOID
	var nearest=99
	var choice=""
	var skills=[""]
	for name in u.plans:
		if name not in u.used:skills.append(name)
	var zone_for_officers=null
	if u.k==7 and u.mp>0:
		skills.append("斩将")
		if b.can_snipe(u):skills.append("射将")
		zone_for_officers=b.movement(u,{},true)
	for skill in skills:
		u.skill=skill
		var zone=zone_for_officers if b.officer_skill(u) else null
		for p in (zone if zone!=null else b.land):
			if skill=="东风" and p!=u.p:continue
			if zone==null and b.dist(u.p,p)>b.radius(u):continue
			var row=b.preview(u,p,zone)
			if not row:continue
			# Do not spend the whole siege shooting at lone officers outside the walls.
			if u.k==6 and goal!=b.VOID and b.forts[goal]>0 and row[0]!="破墙" and b.dist(u.p,goal)>3:continue
			var score=row[1]-row[2]*.4
			if row[0]=="斩将":
				if row[2]>=u.hp:continue
				score=row[1]-row[2]*(1.5 if u.hp<=40 else 1.)
			if row[0] in ["斩将","射将","伤将"]:
				var hero=b.units[b.occupant(p,true)]
				score*=2.
				if row[1]>=hero.hp:score+=150+10*(hero.spirit.x+hero.spirit.y)
			if skill in b.arts.RANGE:
				if score<30:continue
			elif p==goal:score+=900
			if row[0]=="攻击" and row[1]==b.army.count[b.occupant(p)]:score+=200
			if score>best:
				best=score
				aim=p
				choice=skill
	u.skill=choice
	if best>=0:
		b.attack(u,aim)
		return
	var troop=b.occupant(u.p) if u.k==7 else -1
	if u.moved or u.k==8 or (troop>=0 and u.bound==troop):
		b.hold(u,true)
		return
	var home=b.city!=b.VOID and b.phase!=b.army.attacker
	if home and b.forts.get(u.p,0)>0:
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
	if yield_front and b.dist(u.p,b.city)>1:
		b.hold(u,true)
		return
	var area=b.reach(u)
	var dest=u.p
	var low=999.
	for p in area:
		if home and b.dist(p,b.city)>4:continue
		var score=b.dist(p,goal)*10.+area[p]*.3
		if yield_front and b.dist(p,b.city)<=1:score+=100
		if b.land[p]=="浅河":score+=2
		if p==b.city and not home:score-=500
		if score<low:
			low=score
			dest=p
	if not b.move(u,dest):b.hold(u,true)
