extends SceneTree

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var e=s.economy
	var r=s.recruits
	for y in s.eras.YEARS:
		var minimum=999999
		var maximum=-999999
		var tested=0
		for x in s.eras.campaigns[y].starts:
			s.reset(x,y)
			var opening=r.balance(s,x)
			minimum=mini(minimum,opening.net)
			maximum=maxi(maximum,opening.net)
			assert(opening.net>=0)
			var sides=s.cfg.starts.keys()
			var other=sides[(sides.find(x)+1)%sides.size()]
			var towns=s.cities.values().filter(func(t):return t.side==other)
			var prior=r.balance(s,other)
			for c in towns:e.sites[c.id].trade=0
			e.funds[other]=0
			var before=s.state.recruited[other]
			for i in 3:
				e.close_books(s)
				assert(e.payroll(s,other).days==i+1)
				assert(r.plan(s,other)==0 and s.state.recruited[other]==before)
			for c in towns:e.sites[c.id].trade=100
			e.close_books(s)
			assert(e.payroll(s,other).days==0 and r.balance(s,other).count<=prior.count)
			tested+=1
		print("STRESS ",y," starts=",tested," net=",minimum,"..",maximum," 3 turns with no gold then recovery")
	s.reset("wei","228")
	var x="liao"
	var y="shu"
	var a=s.cities[s.by_id[s.cfg.starts[x].capital]]
	var p=s.links[a.p].filter(func(i):return s.legal(i) and i not in s.cities).front()
	var row=s.cities[s.by_id[s.cfg.starts[y].capital]]
	s.spawn(p,[row.pool.pop_back()],1000,y,"普通步兵",1000)
	for c in s.cities.values():
		if c.side in [x,y]:e.sites[c.id].trade=0
	e.funds[x]=0
	e.funds[y]=0
	s.peace.record(s,x,y,{lost=100,kill=50})
	s.peace.seek_relief(s,x)
	assert(s.peace.remaining(s,x,y)==10)
	print("STRESS mutual AI truce ",s.peace.remaining(s,x,y))
	quit()
