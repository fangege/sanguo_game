extends SceneTree
func _initialize():run.call_deferred()
func run():
	var s=load("res://game/strategy/campaign.gd").new()
	var ec=s.economy
	var rounds=40
	for year in ["190","196","228"]:
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year)
			var troops=0
			for a in s.my_units():
				assert(a.p in s.cities and s.cities[a.p].side==side and s.room_for(s.cities[a.p],a))
				a.station=a.p
				a.camp=true
				assert(s.stationed(a))
				troops+=a.men
			var towns=s.cities.values().filter(func(c):return c.side==side)
			var label=year+side
			var hist={}
			for c in towns:
				hist[c.p]={"town":c.title,"type":c.type,"level":c.level,"force":label,"first":0,"full":0,"initial":c.grain,"over":c.grain>s.Works.storage(c),"muster":troops}
			for turn in range(1,rounds+1):
				s.state.day+=1
				var books=ec.close_books(s)
				for c in towns:
					var b=books[c.p]
					var a=hist[c.p]
					assert(b.crop-b.mouths-b.army-b.spoilage==b.food)
					if turn==1:assert(c.grain==a.initial+b.food)
					if turn==1:a.merge({"pop":c.pop,"res":c.guard,"food":b.crop,"popcost":b.mouths,"rescost":b.army-b.posted_food,"active":b.posted_food,"net":b.food,"loss":b.spoilage,"capacity":b.capacity})
					ec.collect(s,c,b)
					if not a.first and c.grain<=0:a.first=turn
					if not a.full and c.grain>=s.Works.storage(c):a.full=turn
					if turn in [4,8,12,16,20,24,40]:
						a[str(turn)]=[c.grain,s.Works.storage(c)]
				s.feed_armies()
			for a in hist.values():print(JSON.stringify(a))
	quit()
