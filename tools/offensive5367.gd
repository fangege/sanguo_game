extends SceneTree
# Use a single strong Wei column against a real defended city. The same
# formation and planning state can be saved on the previous release.
var s
var c
var d
var q
var x="wei"
var checks=0
var failures=0
var path="user://preparation5366.dat"
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func setup():
	s.reset("liao","228")
	s.state.difficulty=1
	s.state.day=5
	s.recruits.refresh(s)
	s.economy.funds[x]=90000
	d=s.cities.values().filter(func(z):return z.title=="夏口").front()
	c=s.cities.values().filter(func(z):return z.title=="许昌").front()
	for z in s.strategy.cities(s,x):
		if z.p!=c.p:
			z.grain=0
			z.guard=0
			s.corps.sync(z)
	c.guard=15000
	c.grain=85000
	c.mix=[9000,2000,1200,1100,500,200,1000]
	d.guard=3000
	d.mix=[3000,0,0,0,0,0,0]
	q=s.strategy.rest(s,"战争准备",8)
	q.since=1
	q.enemy=d.side
	q.target=d.p
	q.quota=9000
	q.strength=s.strategy.defence(s,x,d)
	q.bases=[c.p]
	q.jobs[c.p]="集结"
	s.state.plans32={x:q}

func totals():
	var v=[c.guard,c.grain,c.pool.size()]
	for a in s.armies.values():
		if a.side==x:
			v[0]+=a.men
			v[1]+=a.grain
			v[2]+=a.names.size()
	return v
func verify_launch():
	var before=totals()
	var gold=s.economy.funds[x]
	s.strategy.operations.order(s,x,q)
	var units=s.strategy.operations.columns(s,x,q)
	check(q.phase=="进攻" and q.target==d.p and units.size()==1,"strong single column")
	check(before==totals() and s.economy.funds[x]==gold,"no free resources")
	check(c.guard>=s.strategy.keep(s,c) and c.grain>=400,"home garrison")
	if units:
		var a=units[0]
		check(a.men<=s.capacity(a.names) and a.men>=s.war.minimum(d),"legal capacity")
		check(a.path.back()==d.p and a.grain>0 and a.names.size()>=2,"real route and load")
		print("READY ",a.men," men from ",c.title," to ",d.title," defenders ",d.guard)
func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	setup()
	var args=OS.get_cmdline_user_args()
	if "write" in args:
		check(s.save_game(path),"write old save")
		s.strategy.operations.order(s,x,q)
		check(q.phase!="进攻","old build waits for support")
		print("BASELINE waves ",s.state.get("record32",{}).get("waves",0)," failures ",failures)
		quit(int(failures>0))
		return
	if "read" in args:
		check(s.load_game(path),"old save loads")
		c=s.cities[c.p]
		d=s.cities[d.p]
		q=s.strategy.plan(s,x)
		verify_launch()
		check(s.save_game("user://march5367.dat") and s.load_game("user://march5367.dat"),"save after orders")
		check(s.strategy.plan(s,x).phase=="进攻","march persists")
	setup()
	verify_launch()
	for reason in ["truce","food","cash","pressure","outmatched","injury","arrears"]:
		setup()
		match reason:
			"truce":s.state.truces={s.peace.key(x,d.side):s.state.day+10}
			"food":c.grain=0
			"cash":s.economy.funds[x]=1
			"pressure":s.strategy.pressure[c.p]=c.guard
			"outmatched":
				d.guard=21000
				s.corps.sync(d)
				q.strength=d.guard
				q.since=2
			"injury":
				for n in c.pool:s.heroes[n].injury=3
			"arrears":s.state.payroll={x:{days=1}}
		var before=totals()
		s.strategy.operations.order(s,x,q)
		check(q.phase!="进攻" and before==totals(),reason)
		s.strategy.pressure.clear()
	setup()
	var weak=d
	var hard=s.cities.values().filter(func(z):return z.title=="广陵").front()
	hard.guard=45000
	s.corps.sync(hard)
	q.target=hard.p
	q.enemy=hard.side
	q.strength=hard.guard
	for z in s.cities.values():
		if z.side not in [x,weak.side]:
			if not s.state.has("truces"):s.state.truces={}
			s.state.truces[s.peace.key(x,z.side)]=s.state.day+10
		if z.side==weak.side and z.p!=weak.p:
			z.guard=45000
			s.corps.sync(z)
	s.strategy.operations.order(s,x,q)
	check(q.phase=="进攻" and q.target==weak.p and s.state.get("record32",{}).get("redirects",0)==1,"switch to feasible target")
	print("OFFENSIVE checks=",checks," failures=",failures)
	quit(int(failures>0))
