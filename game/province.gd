extends "res://game/city_rules.gd"
func init(s):
	s.state.convoys=[]
	s.state.ai_orders=0
	s.state.ai_battles=0
	s.state.ai_captures=0
	var base=rules.treasury
	for c in s.cities.values():
		c.gold=int(base.baseGold+base.goldPerLevel*c.level)
		c.food=int(base.baseFood+base.foodPerLevel*c.level)
		if c.id==s.cfg.starts[c.side].capital:
			c.gold=int(s.cfg.initial.gold)
			c.food=int(s.cfg.initial.food)
		setup(c)
		c.pop=mini(c.pop,limits(c).pop)
		c.tax=1
		c.policy=0 if c.side==s.player else 1
		c.work=""
func treasury(s):
	var g=0
	var f=0
	for c in s.cities.values():
		if c.side==s.player:
			g+=c.gold
			f+=c.food
	return [g,f]
func nearest(s,p):
	var best=null
	var d=INF
	for c in s.cities.values():
		if c.side!=s.player:continue
		var r=s.point(p).distance_squared_to(s.point(c.p))
		if r<d:
			best=c
			d=r
	return best
func develop(s,c,kind):
	if kind not in ["农业","商业","修城"] or c.gold<devcost(c,kind):return false
	var gain=8+s.growth.civic(s,c)
	if kind=="农业" and c.farm<180:c.farm=mini(180,c.farm+gain)
	elif kind=="商业" and c.trade<180:c.trade=mini(180,c.trade+gain)
	elif kind=="修城" and c.wall<limits(c).wall:c.wall=mini(limits(c).wall,c.wall+gain)
	else:return false
	c.gold-=devcost(c,kind)
	if c.gov in c.pool and not s.heroes[c.gov].injury:s.growth.award(s,c.gov,10)
	c.work=kind
	return true
func settle(s,c):
	collect(s,c)
	c.work=""
	if c.policy==0:return
	if c.side==s.player:
		govern(s,c)
		return
	if not governed(s,c):return
	if c.order<58 and c.food>=800:
		c.food-=400
		c.order+=18
		c.work="赈济"
		return
	var threat=false
	for a in s.armies.values():
		if a.side!=c.side and (a.get("objective",-1)==c.p or s.point(a.p).distance_to(s.point(c.p))<41):
			threat=true
			break
	if c.gold<550:return
	var limit=int(rules.ai.recruitLimit if c.side!=s.player else 4000)
	if (c.policy==3 or (threat and c.policy==1) or (c.side!=s.player and s.state.day%3==0)) and c.guard<limit and c.food>850 and c.pop>=2200 and c.order>=55:
		train(c,"普通步兵")
	elif threat and c.policy!=2 and c.wall<96:develop(s,c,"修城")
	elif s.state.day%2==0:develop(s,c,"农业" if c.policy==2 or c.food<2000 or c.trade>c.farm else "商业")
func send(s,c,dest,cargo):
	if dest not in s.cities or dest==c.p or c.side!=s.player or s.cities[dest].side!=s.player:return false
	var route=s.path(c.p,dest)
	if not route:
		s.msg("没有安全的陆路，请先打通沿途据点")
		return false
	for p in route:
		if p in s.state.fords and s.hostile(p):
			s.msg("运输路线经过敌方渡口，请先占领"+s.river.docks[p])
			return false
	var amount=rules.transport.amounts[cargo]
	if s.cities[dest].gold+amount[0]>limits(s.cities[dest]).vault or s.cities[dest].food+amount[1]>limits(s.cities[dest]).store:
		s.msg("目的地仓储不足")
		return false
	if siege(s,c)==2 or siege(s,s.cities[dest])==2:s.msg("全面围城，运输暂停");return false
	if not s.pay(c,int(amount[0]),int(amount[1])):return false
	s.state.convoys.append({src=c.p,p=c.p,dest=dest,route=route,boost=perk(c,"运输"),gold=int(amount[0]),food=int(amount[1])})
	s.msg(c.title+"发往"+s.cities[dest].title+"的车队已出发")
	return true
func transit(s):
	for v in s.state.convoys.duplicate():
		if siege(s,s.cities[v.dest])==2 and s.cities[v.dest].side==s.player:continue
		for j in roundi(rules.transport.stepsPerDay*(1.+.01*v.get("boost",0))):
			var crossing=s.edge(v.p,v.route.front()) in s.crossings
			if crossing and j>0:break
			var p=v.route.pop_front()
			if s.hostile(p) or (crossing and s.hostile(v.p)):
				s.msg("运往"+s.cities[v.dest].title+"的物资被截获")
				s.state.convoys.erase(v)
				break
			v.p=p
			if v.route.is_empty():
				var city=s.cities[v.dest]
				v.gold=mini(v.gold,maxi(0,limits(city).vault-city.gold))
				v.food=mini(v.food,maxi(0,limits(city).store-city.food))
				deposit(city,v.gold,v.food)
				s.msg(city.title+"收到 %d 金、%d 粮"%[v.gold,v.food])
				s.state.convoys.erase(v)
				break
			if crossing:break

func best_officer(s,c):
	var best=""
	for n in c.pool:
		if s.heroes[n].injury>0:continue
		if not best or s.heroes[n].politics>s.heroes[best].politics:best=n
	return best

func delegate(s,c,mode):
	if c.side!=s.player:return
	c.policy=mode
	if mode and not c.gov:c.gov=best_officer(s,c)

func govern(s,c):
	if not c.gov or c.gov not in c.pool:
		c.gov=best_officer(s,c)
		if not c.gov:
			c.work="缺太守"
			return
	if c.order<58:
		if c.food>=1200:
			c.food-=400
			c.order+=18
			c.work="赈济"
		else:c.work="留粮"
		return
	var risk=s.armies.values().any(func(a):return a.side!=c.side and (a.get("objective",-1)==c.p or s.point(a.p).distance_to(s.point(c.p))<41))
	var goal=c.get("quota",4000)
	if c.gold<550:
		c.work="留金"
		return
	if c.policy!=2 and c.guard<goal and c.food>=1100 and c.pop>=2500 and (risk or c.policy==3 or c.guard<goal*.75 or s.state.day%2==0):
		if train(c,"普通步兵"):return
	if c.policy!=2 and (risk or c.policy==3) and c.wall<100 and develop(s,c,"修城"):return
	var farm=c.food<2000 or c.policy==2 or c.trade>=c.farm
	if not develop(s,c,"农业" if farm else "商业"):
		if not develop(s,c,"商业" if farm else "农业"):c.work="储备"
