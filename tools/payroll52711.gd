extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var errors=0
	var red=0
	var total=0
	for year in s.eras.YEARS:
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year)
			var b=s.recruits.balance(s,side)
			var n=0
			var gov=0
			for c in s.cities.values():
				if c.side==side:
					n+=c.pool.size()
					if s.economy.governed(s,c):gov+=1
			var soldiers=0
			for a in s.my_units():
				n+=a.names.size()
				soldiers+=a.men
				if a.men<=0:errors+=1
			if b.salary!=n*40+gov*160 or n!=b.count:errors+=1
			if b.net<0:red+=1
			print(year," ",s.side_name(side)," ",side," ",b.count," ",gov," salary ",b.salary," men ",soldiers," net ",b.net," funds ",s.economy.funds[side])
			total+=1
	print("PAYROLL total=",total," deficit=",red," failures=",errors)
	quit(int(errors>0))
