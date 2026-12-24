extends RefCounted

# Only existing hostile movements and nearby forces count as threats.
func danger(s,side,level):
	var threats={}
	for a in s.armies.values():
		if a.side==side or a.port>=0 or a.retreat or s.at_peace(side,a.side):continue
		var goal=a.get("objective",a.path.back() if a.path else -1)
		if goal in s.cities and s.cities[goal].side==side and a.path.size()<=(12 if level==2 else 22):
			threats[goal]=threats.get(goal,0)+a.men
		elif level==3 and s.peace.fighting(s,side,a.side):
			for p in s.links[a.p]:
				if p in s.cities and s.cities[p].side==side:threats[p]=threats.get(p,0)+a.men
	return threats

func rank(s,side,choices,r,budget):
	var level=s.ai.level(s)
	if level==1 or not s.economy.modern:return choices
	if level==0:
		for v in choices:v.score=-s.point(v.origin).distance_to(s.point(v.goal))
		choices.sort_custom(func(a,b):return a.score>b.score)
		return choices
	var danger_map=danger(s,side,level)
	var counts={}
	var ranked=[]
	for c in s.cities.values():counts[c.side]=counts.get(c.side,0)+1
	for v in choices:
		if v.origin in danger_map:continue
		var d=s.cities[v.target]
		if d.p!=v.goal:
			v.score+=18.
		else:
			var reinforcements=0
			for a in s.armies.values():
				if a.side==d.side and a.port<0 and not (a.p==d.p and s.muster.posted(s,a)) and s.point(a.p).distance_to(s.point(d.p))<s.STEP*(3 if level==2 else 5):reinforcements+=a.men
			var expected=s.muster.strength_at(s,d)+reinforcements*.6
			v.score+=minf(4.,v.men/maxf(500.,expected))-s.war.bonus(d)
			if d.type=="gate" or d.type=="port":v.score+=1.2
			if counts.get(d.side,0)==1:v.score+=3.
			if level==3:
				var origin=s.cities[v.origin]
				var delay=s.war.days(d,origin.mix,origin.guard)
				v.score+=s.economy.limits(d).coin*.002-delay*.35
				if expected>v.men*1.5:v.score-=6.
		ranked.append(v)
	for p in danger_map:
		var town=s.cities[p]
		if town.guard>=danger_map[p]*1.3 or s.war.current(s,town):continue
		if s.armies.values().any(func(a):return a.side==side and a.get("objective",-1)==p):continue
		for c in s.cities.values():
			if c.side!=side or c.p in danger_map or c.pool.size()<2 or s.war.current(s,c):continue
			var distance=s.point(c.p).distance_to(s.point(p))/s.STEP
			if distance>14:continue
			var available=c.pool.filter(func(n):return n!=c.gov and not s.heroes[n].injury)
			if not available:continue
			var group=[available[0]]
			var men=mini(s.capacity(group),mini(c.guard-int(r.reserve),int(c.guard*.4)))
			men=mini(men,mini(s.economy.free_beds(town),int(budget*1000/s.economy.PAY.min())))
			if men<500:continue
			ranked.append({origin=c.p,target=p,goal=p,names=group,men=men,reinforce=true,score=30.-distance})
	ranked.sort_custom(func(a,b):return a.score>b.score)
	return ranked

func prepare_siege(s,c,group,mix):
	var desired=ceili(s.corps.total(mix)*.1)
	var swap=mini(desired-mix[6],c.mix[6]-mix[6])
	if swap<=0:return mix
	var proposed=mix.duplicate()
	for i in [0,1,2,4,5,3]:
		var n=mini(proposed[i],swap)
		proposed[i]-=n
		proposed[6]+=n
		swap-=n
		if not swap:break
	return mix if s.corps.issue(s,group,proposed,c.mix) else proposed

func coalition(s,x,y,stats):
	var level=s.ai.level(s)
	if level<2:return 0
	for z in stats:
		if z in [x,y] or z in s.state.defeated or s.at_peace(x,z) or s.at_peace(y,z):continue
		if stats[z].cities.size()<s.cities.size()*.30:continue
		if z in stats[x].near and z in stats[y].near and stats[z].men>maxi(stats[x].men,stats[y].men):
			return 15 if level==2 else 25
	return 0

# A city beside the approach can sortie while the column is moving or
# besieging its objective. Count each base once, even along a winding road.
func exposed_route(s,side,target,path,men):
	var closest={}
	for p in path:
		if p==target.p:continue
		for q in s.links[p]:
			if not s.legal(q) or s.edge(p,q) in s.crossings:continue
			if q in s.cities:
				closest[q]=1
				continue
			for t in s.links[q]:
				if t in s.cities and t not in closest and s.edge(q,t) not in s.crossings:closest[t]=2
	var first=0.
	var second=0.
	for key in closest:
		var c=s.cities[key]
		if key==target.p or c.side==side or s.at_peace(side,c.side):continue
		if c.side!=target.side and not s.peace.fighting(s,side,c.side):continue
		if s.war.current(s,c):continue
		# Posted armies can leave in full. Keep part of the garrison at home.
		var mobile=s.muster.strength_at(s,c)-c.guard
		if c.pool.any(func(n):return not s.heroes[n].injury):
			mobile+=int(c.guard*.65)
		var threat=mobile*(1. if closest[key]==1 else .7)
		second=maxf(second,minf(first,threat))
		first=maxf(first,threat)
	if first<=0.:return false
	var defense=s.muster.strength_at(s,target)
	return first+.5*second+.5*mini(men,defense)>=men
