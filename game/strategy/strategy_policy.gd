extends RefCounted
# Read-only proposals. Only IDs, names and numbers leave the planner.
func candidate(score,origin,target,men,names,goal):
	return {score=score,origin=origin.p,target=target.p,men=men,names=names.duplicate(),goal=goal}

func propose(s,side,r,budget):
	var targets=[]
	for a in s.armies.values():
		if a.side==side and a.has("objective"):targets.append(a.objective)
	var limit=int(r.maxArmies) if s.eras.year_of(s.state)=="legacy" else maxi(2,ceili(s.total(side)*.65))
	if targets.size()>=limit:return {choices=[],status="在外部队已达上限"}
	var small=s.total(side)<=4
	var capital=s.by_id[s.cfg.starts[side].capital]
	var choices=[]
	var ready=0
	var needs=s.recruits.balance(s,side) if s.economy.modern else {}
	var ride=s.ai.entries[s.ai.profile(s,side)].style=="ride"
	var siege_stock=0
	for town in s.cities.values():
		if town.side==side:siege_stock+=town.mix[6]
	for c in s.cities.values():
		if c.side!=side or not c.pool or c.grain<700 or c.guard<r.reserve+950:continue
		var modern=s.eras.year_of(s.state)!="legacy"
		var men=mini(10000 if modern else int(r.forceLimit),mini(c.guard-int(r.reserve),int(c.guard*(.52 if small else .7))))
		if small and c.p==capital:
			# Keep a home guard rather than committing the last defenders.
			men=mini(men,c.guard-2800)
			if men<950:continue
		var threatened=s.armies.values().any(func(a):return a.side!=side and not s.at_peace(side,a.side) and (a.get("objective",-1)==c.p or a.p in s.links[c.p]))
		if threatened:continue
		var officers=c.pool.filter(func(n):return s.heroes[n].injury<=0)
		if not officers:continue
		if modern:
			officers.sort_custom(func(x,y):return s.growth.troop_limit(s.heroes[x])-(1600 if x==c.gov else 0)>s.growth.troop_limit(s.heroes[y])-(1600 if y==c.gov else 0))
			if officers.size()==1 and (c.guard<3000 or small):continue
		var group=[officers.front() if modern else officers.back()]
		var allowed=budget
		if modern and c.gov in group:allowed=maxi(0,budget-ceili(s.economy.limits(c).coin*s.heroes[c.gov].politics*.0011))
		if modern:men=mini(men,int(allowed*1000/s.economy.PAY.min()))
		else:men=mini(men,mini(int(allowed*1000/s.economy.scale.fieldPay),int(c.grain/8)*10))
		if modern:
			for n in officers:
				if n in group or n==c.gov or group.size()==3:continue
				if men-s.capacity(group)>=800:group.append(n)
		if modern and s.strategy.plan(s,side):group=s.strategy.operations.roster(s,c,"rough")
		men=mini(men,s.capacity(group))
		if men<500:continue
		ready+=1
		for d in s.cities.values():
			var relief=s.war.current(s,d) if modern else null
			if relief:
				if d.side!=side and (not s.alliance.linked(s,side,d.side) or not s.peace.fighting(s,side,relief.side)):continue
				if relief.p in targets or relief.p==c.p:continue
				choices.append(candidate(18.+men/float(relief.men)-s.point(c.p).distance_to(relief.pos)*.03,c,d,men,group,relief.p))
				continue
			if d.side==side or s.at_peace(side,d.side) or d.p in targets:continue
			var steps=s.point(c.p).distance_to(s.point(d.p))/18.
			var middle=s.nearest((s.point(c.p)+s.point(d.p))*.5)
			var land=s.terrain_at(middle)
			if land in [1,2,3]:steps*=60./s.Terrain.score(c.mix,land)
			if c.p in s.river.seaports and d.p in s.river.seaports:steps*=.65

			var ratio=men/float(maxi(s.muster.strength_at(s,d),350))
			if modern and men<s.war.minimum(d):continue
			if small and ratio<1.05:continue
			if modern and not small and ratio<.65 and not s.peace.fighting(s,side,d.side):continue
			var merit=minf(ratio,3.)*2.0-steps*.65+(.35 if d.side==s.player else 0)
			if modern and s.peace.fighting(s,side,d.side):merit+=2.5
			if s.alliance.partner(s,side) and s.peace.fighting(s,side,d.side):merit+=1.5
			if modern:
				if d.type=="city":
					var profile=s.corps.db.cities[d.id]
					if needs.food<needs.crop*.15 or c.grain<needs.crop*3:merit+=.55*(profile.agri-.5*profile.pasture)
					if needs.net<needs.gross*.15 or s.economy.funds[side]<needs.gross*3:merit+=.55*profile.commerce
					if ride:merit+=.45*profile.horses
					if siege_stock+needs.mix[6]<500:merit+=.24*profile.wood
				var risk=s.war.bonus(d)
				var turns=s.war.DAYS[s.war.tier(d)]
				var cost=men*(steps*.012+turns*.18)*s.economy.PAY.min()/60.
				if cost>s.economy.funds[side] or (small and ratio<1.+risk*.5):continue
				merit+=s.economy.limits(d).coin*.001-risk-turns*.18
				if small and s.state.get("fronts",{}) and not s.peace.fighting(s,side,d.side):merit-=1.5
			choices.append(candidate(merit,c,d,men,group,d.p))
	choices.sort_custom(func(x,y):return x.score>y.score)
	return {choices=choices,status="无可达目标" if ready else "休整中，暂无可调兵将或粮草"}
