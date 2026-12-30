extends SceneTree
# Controlled end-game fixture. No alterations to live AI budgets or the game data.
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func totals(s,x):
	var r=[0,0,0,0,0,0,0,0,0]
	for c in s.cities.values():
		if c.side!=x:continue
		for k in 7:r[k]+=c.mix[k]
		r[7]+=c.grain
		r[8]+=c.pool.size()
	for a in s.armies.values():
		if a.side!=x:continue
		for k in 7:r[k]+=a.mix[k]
		r[7]+=a.grain
		r[8]+=a.names.size()
	return r

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var x="wei"
	for level in [0,1,2,3]:
		s.reset("liao","228")
		s.state.difficulty=level
		s.state.day=5
		s.economy.funds[x]=500000
		var d=s.cities.values().filter(func(c):return c.title=="夏口")[0]
		var towns=s.strategy.cities(s,x)
		towns.sort_custom(func(a,b):return s.point(a.p).distance_to(s.point(d.p))<s.point(b.p).distance_to(s.point(d.p)))
		var pool=[]
		for c in towns:
			pool.append_array(c.pool)
			c.pool=[]
			c.gov=""
			c.leaders=[]
		for c in towns:
			if pool.size()<3:break
			c.pool=[pool.pop_front(),pool.pop_front(),pool.pop_front()]
			c.pop=145000
			c.guard=12000
			c.mix=[7500,1200,900,1200,500,200,500]
			c.grain=110000
		towns.back().pool.append_array(pool)
		var q=s.strategy.rest(s,"战争准备",8)
		q.bases=[towns[0].p,towns[1].p,towns[2].p]
		q.enemy=d.side
		q.target=d.p
		q.quota=16000
		q.since=1
		q.strength=d.guard
		s.state.plans32={x:q}
		var before=totals(s,x)
		s.strategy.operations.order(s,x,q)
		var units=s.strategy.operations.columns(s,x,q)
		check(units.size()>=2 and units.size()<=[2,4,6,12][level],"difficulty band")
		check(totals(s,x)==before,"formation must conserve every troop, officer and ration")
		check(units.filter(func(a):return a.role32=="主攻").size()==1,"single siege leader")
		var men=0
		for a in units:
			men+=a.men
			check(s.cities[a.origin].guard>=s.strategy.keep(s,s.cities[a.origin]),"retained defenders")
			check(a.departure+s.travel_days(a.origin,a.path,a.mix)==q.ready,"rendezvous")
			check(a.names.size()==3 and a.men<=s.capacity(a.names),"officers")
		print("CONTROL ",level," columns=",units.size()," troops=",men," eta=",q.ready," roles=",units.map(func(a):return a.role32))
		if level==3:check(units.size()>=5 and men>=40000,"mass mobilization")
		s.strategy.operations.recall(s,units)
		check(not s.strategy.operations.columns(s,x,q),"cancel")
	print("MOBILIZE checks=",checks," failures=",failures)
	quit(int(failures>0))
