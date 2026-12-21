extends "res://tools/siege5413.gd"

const SAVE="user://siege5912.test"

func run():
	for home in [false,true]:
		for both in [false,true]:
			var f=fixture(home)
			var s=f[0]
			var a=f[1]
			var c=f[2]
			var w=s.war
			assert(a.need>=2)
			a.elapsed=a.need-2
			var ration=s.economy.ration(a,s)
			var cost=w.consumption(s,c)
			if both:c.siege_food=cost
			var remain=c.siege_food-cost
			var funds=s.economy.grain[c.side]
			var pop=c.pop
			var p=a.p
			a.grain=ration
			assert(w.supply_rule(a).contains("撤围"))
			s.feed_armies()
			w.tick(s)
			assert(not s.event and not w.current(s,c) and not c.has("besieger") and not c.has("siege_food"))
			assert(not c.has("sortie_day") and not a.has("block") and not a.has("need") and not a.has("elapsed"))
			assert(c.pop==pop and not w.notices(s) and s.economy.grain[c.side]==funds+remain)
			assert(s.state.bulletins.any(func(x):return x.category=="围城" and x.p==c.p and x.body.contains("撤围")))
			if home:assert(a.id not in s.armies)
			else:
				assert(s.armies[a.id]==a and a.p==p and a.mode=="待命" and a.empty_days==1)
				assert(s.save_game(SAVE) and s.load_game(SAVE))
				a=s.armies[a.id]
				c=s.cities[c.p]
				assert(not w.current(s,c) and not a.has("block") and not w.notices(s))
				if not both:
					a.grain=50000
					w.start(s,a,c)
					assert(a.elapsed==0 and c.siege_food==remain)
			print("PASS early withdrawal home=",home," both=",both)
	for mode in ["launch","pending","sortie","landing","other_event","boundary","late","supplied"]:
		var f=fixture()
		var s=f[0]
		var a=f[1]
		var c=f[2]
		var w=s.war
		a.grain=0
		match mode:
			"launch":w.launch(s,a)
			"pending":
				c.siege_food=0
				a.counter=true
				w.process_ready(s)
			"sortie":w.sortie(s,c)
			"landing":
				a.landing_siege=true
				a.port=s.cities.values().filter(func(site):return site.type=="port")[0].p
				w.tick(s)
				assert(a.voyage==[a.port] and a.mode=="返航")
			"other_event":
				s.event={kind="战报"}
				w.tick(s)
				assert(s.event.kind=="战报")
				s.event={}
			"boundary","late","supplied":
				a.elapsed=a.need-1 if mode!="late" else a.need
				assert(w.supply_rule(a).contains("攻城"))
				a.grain=s.economy.ration(a,s)+int(mode=="supplied")
				s.feed_armies()
				w.tick(s)
				if mode=="supplied":assert(a.grain==1 and not s.event and w.notices(s)==[a.id])
				else:assert(s.event.forced_assault and s.encounter.build(s).siege and not w.notices(s))
				print("PASS ",mode)
				continue
		assert(not s.event and not a.has("block") and not w.current(s,c) and not w.notices(s))
		print("PASS ",mode)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit()
