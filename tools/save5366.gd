extends SceneTree
# Run with M5.36.5 -- fixture, then M5.36.6 in the same isolated user directory.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var path="user://posted5365.test"
	if "fixture" in OS.get_cmdline_user_args():
		var a=s.armies[0]
		var c=s.cities.values().filter(func(x):return x.title=="江陵港").front()
		c.side=s.player
		c.grain=0
		s.regent.stand(s,a,c)
		assert(s.capacity(a.names)>=10000)
		a.men=10000
		a.mix=[3000,1500,1000,2000,1000,1300,200]
		a.grain=47550
		a.empty_days=2
		assert(s.save_game(path))
		print("PASS old save written ",a.grain)
	else:
		assert(s.load_game(path))
		var a=s.armies[0]
		var c=s.cities[a.p]
		assert(s.stationed(a) and c.title=="江陵港" and a.grain==47550 and a.empty_days==2)
		var row=s.economy.ledger(s,c)
		var draw=clampi(-row.food,0,row.posted_food)
		s.economy.funds[s.player]=500000
		var books=s.economy.close_books(s)
		s.feed_armies(books)
		assert(a.id in s.armies and a.men==10000 and a.empty_days==0 and a.grain==47550-draw)
		print("PASS restored ",c.title," carry=",a.grain," dry=",a.empty_days)
		assert(s.load_game(path))
		s.economy.funds[s.player]=500000
		s.daily()
		a=s.armies[0]
		assert(a.men==10000 and a.grain==47550-draw and a.empty_days==0)
		print("PASS complete turn ",a.grain)
	quit()
