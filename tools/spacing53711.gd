extends SceneTree
# Run with -- write against the old embedded pack, then -- read against the new one.
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:push_error(str(label))

func fixture(s,kind):
	var a=s.armies.values()[0]
	var p=s.by_id.n8
	if kind=="siege":
		var c=s.cities[s.by_id.nz]
		a.p=s.links[c.p].filter(func(q):return s.war.land_edge(s,q,c.p) and q not in s.cities and q not in s.river.docks and s.point(q).x<s.point(c.p).x)[0]
		a.pos=s.point(a.p)
		c.guard=mini(c.guard,a.men)
		a.grain=9000
		s.war.start(s,a,c)
		check(is_same(s.war.current(s,c),a),"fixture siege")
		return
	var q=s.by_id.n10
	s.cities[p].side=s.player
	s.cities[q].side=s.player
	a.p=p
	a.pos=s.point(p)
	a.station=p
	a.origin=p
	s.bulletin(p,"内政","迁移")
	var plan=s.strategy.rest(s,"休养生息",3)
	plan.target=p
	plan.bases=[p]
	plan.jobs[p]="发展"
	s.state.plans32={s.player:plan}
	s.cities[p].grain=10000
	s.economy.funds[s.player]=40000
	for dst in [-1,q]:
		check(s.freight.dispatch(s,s.player,p,dst,[0,0,0,0,1000])>=0,"fixture convoy")

func verify(s,kind):
	var a=s.armies.values()[0]
	var p=s.by_id.n8
	if kind=="siege":
		var c=s.cities[s.by_id.nz]
		check(a.get("block")==c.p and s.war.land_edge(s,a.p,c.p) and is_same(s.war.current(s,c),a),"siege migrated")
		return
	check(a.p==p and a.station==p and a.origin==p and a.pos==s.point(p),"station")
	check(s.state.bulletins.any(func(b):return b.p==p and b.body=="迁移"),"bulletin")
	var plan=s.state.plans32[s.player]
	check(plan.target==p and plan.bases==[p] and plan.jobs.get(p)=="发展","strategy")
	check(s.state.convoys.size()==2,"convoys")
	for t in s.state.convoys:
		check(t.node==p and t.origin==p and t.p==p and t.cargo[4]==1000,"cargo")
		if t.dest<0:check(t.path.is_empty(),"idle")
		else:check(t.dest==s.by_id.n10 and t.path and t.path.back()==t.dest and t.path[0] in s.freight.graph.weights[p],"route")

func _initialize():
	var write="write" in OS.get_cmdline_user_args()
	var s=load("res://game/strategy/campaign.gd").new()
	for kind in ["legacy","190","196","228","supply","siege"]:
		var custom=kind in ["supply","siege"]
		var year="190" if custom else kind
		s.reset("wei" if year in ["legacy","228"] else "cao",year,not custom,false)
		var path="user://spacing-"+kind
		if write:
			if custom:fixture(s,kind)
			check(s.save_game(path),kind)
			FileAccess.open(path+".land",FileAccess.WRITE).store_var(s.graph.weights.keys())
			continue
		var old=FileAccess.open(path,FileAccess.READ).get_var(false)
		for p in FileAccess.open(path+".land",FileAccess.READ).get_var(false):
			check(p in s.graph.weights,"lost land "+str(p))
		if not s.load_game(path):
			check(false,"load "+kind)
			continue
		check(s.cities.size()==81,kind)
		for c in old.cities.values():
			var p=s.by_id[c.id]
			var now=s.cities[p]
			for key in ["side","guard","pool","grain","pop"]:
				if now.get(key)!=c.get(key):print(kind,c.title,key,c.get(key)," -> ",now.get(key))
			check(now.p==p and now.id==c.id and now.side==c.side and now.guard==c.guard and now.pop==c.pop and now.pool==c.pool and now.get("grain")==c.get("grain"),kind+":"+c.title)
			check(s.graph.get_id_path(s.by_id.n7,p).size()>0,"route "+c.title)
		if custom:verify(s,kind)
		check(s.save_game(path+".new") and s.load_game(path+".new"),"roundtrip "+kind)
		if custom:verify(s,kind)
		print("loaded ",kind)
	print("SPACING checks=",checks," failures=",failures)
	quit(int(failures>0))
