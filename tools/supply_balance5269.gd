extends SceneTree
# Paired economy runs, with no warfare, manual supplies or new construction.
# The same script runs against the prior build without the planner.
func _initialize():go.call_deferred()
func go():
	var s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		s.reset("nan" if year=="228" else "ma",year)
		var f=s.freight
		var results={}
		for c in s.cities.values():
			if c.type!="gate" or c.side==s.player:continue
			results[c.p]={era=year,gate=c.title,owner=c.side,first_shortage=0,short_days=0,min_grain=c.grain,initial=c.guard,carts=0,food=0,men=0}
		for day in range(1,161):
			s.state.day=day
			f.advance(s)
			var books=s.economy.close_books(s)
			for c in s.cities.values():
				s.economy.collect(s,c,books[c.p])
				if c.p not in results:continue
				var r=results[c.p]
				if books[c.p].shortage:
					r.short_days+=1
					if not r.first_shortage:r.first_shortage=day
				r.min_grain=mini(r.min_grain,c.grain)
				r.end_grain=c.grain
				r.end_men=c.guard
			var before=s.state.next_cart
			if f.get("supply"):f.supply.plan(s)
			for t in s.state.convoys:
				if t.id>=before:
					var r=results[t.dest]
					r.carts+=1
					r.food+=t.cargo[4]
					r.men+=t.cargo[3]
		for row in results.values():print(JSON.stringify(row))
	quit()
