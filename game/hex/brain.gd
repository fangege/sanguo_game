extends RefCounted
# Produce one legal order per tick. A moving unit can be selected again.
func step(b):
	if b.winner>=0:return
	var u=null
	var priority=-1
	for v in b.units.values():
		if not b.active(v):continue
		var rank=[4,6,5,7,3,3,8,2,9][v.k]
		if rank>priority:
			u=v
			priority=rank
	if u==null:
		b.finish()
		return
	var goal=b.city if b.city!=b.VOID and b.phase==b.army.attacker else b.VOID
	var best=-1
	var aim=b.VOID
	var nearest=99
	var choice=""
	for skill in ([u.tactic,""] if u.tactic else [""]):
		u.skill=skill
		for p in b.land:
			if b.dist(u.p,p)>b.radius(u):continue
			var row=b.preview(u,p)
			if not row:continue
			var score=row[1]-row[2]*.4
			if p==goal:score+=900
			if row[0]=="攻击" and row[1]==b.army.count[b.occupant(p)]:score+=200
			if score>best:
				best=score
				aim=p
				choice=skill
	u.skill=choice
	if best>=0:
		b.attack(u,aim)
		return
	if u.moved or u.k==8:
		b.hold(u,true)
		return
	var home=b.city!=b.VOID and b.phase!=b.army.attacker
	if home and b.forts.get(u.p,0)>0:
		b.hold(u,true)
		return
	var chase=goal==b.VOID or u.k in [3,4,5,7] and b.forts.get(goal,0)>0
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
	var yield_front=not home and b.city!=b.VOID and b.forts[b.city]>0 and u.k in [3,4,5] and nearest==99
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
