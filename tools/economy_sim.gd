extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	for year in s.eras.YEARS:
		for trial in [17,41,89]:
			seed(trial)
			s.reset(s.eras.campaigns[year].starts.keys()[0],year)
			s.rng.seed=trial
			# Reset the market after fixing the campaign RNG.
			for rows in s.state.offers.values():rows.clear()
			s.recruits.refresh(s,true)
			var negative=0
			var unpaid=0
			var broke=0
			var empty=0
			var samples=0
			var longest=0
			var peak=0
			var small=[]
			var surviving=0
			var idle=0
			var max_cash=0
			for x in s.cfg.starts:
				if x!=s.player and s.total(x)<=4:small.append(x)
			for day in 60:
				if s.state.ends:break
				for i in 32:
					if s.event:
						if s.event.kind=="提示":s.resolve()
						s.event={}
					if s.alliance.pending(s):s.alliance.answer(s,false)
					s.run(.25)
				for x in s.cfg.starts:
					if x==s.player or not s.total(x):continue
					var b=s.recruits.balance(s,x)
					var w=s.economy.payroll(s,x)
					samples+=1
					unpaid+=int(w.days>0)
					longest=maxi(longest,w.days)
					negative+=int(b.net<0)
					broke+=int(s.economy.funds[x]==0)
					empty+=int(s.economy.grain[x]==0)
					peak=maxi(peak,b.men)
					max_cash=maxi(max_cash,s.economy.funds[x])
					idle+=int(b.men==0)
				var seen={}
				for c in s.cities.values():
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
			for x in small:surviving+=int(s.total(x)>0)
			var hired=0
			for n in s.state.recruited.values():hired+=n
			print("SIM ",year," ",trial," turns=",s.state.day," samples=",samples," deficit=",negative," arrears=",unpaid," streak=",longest," zero=",broke," hungry=",empty," idle=",idle," hires=",hired," orders=",s.state.ai_orders," battles=",s.state.ai_battles," captures=",s.state.ai_captures," small=",surviving,"/",small.size()," peak=",peak," cash=",max_cash)
	quit()
