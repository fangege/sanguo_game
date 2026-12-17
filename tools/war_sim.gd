extends SceneTree

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var args=OS.get_cmdline_user_args()
	for index in range(int(args[0]) if args else 0,60,int(args[1]) if args.size()>1 else 1):
		var year=s.eras.YEARS[index%3]
		var trial=17+int(index/3)*37
		seed(trial)
		s.reset(s.eras.campaigns[year].starts.keys()[0],year,true)
		s.rng.seed=trial
		s.player=""
		for rows in s.state.offers.values():rows.clear()
		s.recruits.refresh(s,true)
		var small=[]
		var alive=0
		var negative=0
		var unpaid=0
		var samples=0
		var peak=0
		var rich=0
		var normal=0
		var start=population(s)
		for x in s.cfg.starts:
			if s.total(x)<=4:small.append(x)
		for day in 150:
			if s.state.ends:break
			for i in 32:s.run(.25)
			assert(not s.event)
			if day==59 or (day<59 and s.state.ends):
				for x in small:alive+=int(s.total(x)>0)
			for x in s.cfg.starts:
				if not s.total(x):continue
				var b=s.recruits.balance(s,x)
				var cash=s.economy.funds[x]
				samples+=1
				negative+=int(b.net<0)
				unpaid+=int(s.economy.payroll(s,x).days>0)
				peak=maxi(peak,cash)
				if day>=60 and s.total(x)>=10:
					rich+=1
					var reserve=cash/float(maxi(1,b.salary+b.field))
					normal+=int(reserve>=10 and reserve<=25)
			var seen={}
			for c in s.cities.values():
				assert(c.pop>=0 and c.guard>=0 and c.wall>=0)
				for n in c.pool+c.captives:
					assert(n not in seen,n)
					seen[n]=true
			for a in s.armies.values():
				for n in a.names:
					assert(n not in seen,n)
					seen[n]=true
			for n in s.state.ready+s.state.fallen:
				assert(n not in seen,n)
				seen[n]=true
			assert(seen.size()==s.heroes.size())
		var end=population(s)
		var low=s.cities.values().filter(func(c):return c.type=="city" and c.level<=2).size()
		print("WAR ",year," ",trial," ",s.state.day," ",samples," ",negative," ",unpaid," ",alive," ",small.size()," ",start," ",end," ",low," ",s.state.get("sieges",0)," ",s.state.get("rushes",0)," ",s.state.ai_captures," ",s.state.get("relief",0)," ",peak," ",rich," ",normal," ",s.cfg.starts.size()-s.state.defeated.size()," ",s.state.get("assaults",0)," ",s.state.get("taken",0)," ",s.state.get("reduced",0)," ",s.state.get("aid_orders",0)," ",s.state.get("aid_fights",0)," ",s.state.get("dry",0)," ",s.state.get("breakouts",0))
	quit()

func population(s):
	var total=0
	for c in s.cities.values():total+=c.pop
	return total
