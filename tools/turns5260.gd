extends SceneTree
func _initialize():go.call_deferred()
func go():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var f=s.freight
	var h=s.home()
	var dest
	for d in s.cities.values():
		if d.title=="广陵":dest=d
	var start=s.cities[h]
	var v=[100,0,0,0,0]
	var normal=f.estimate(h,f.route(s,s.player,h,dest.p),v)
	var id=f.dispatch(s,s.player,h,dest.p,v)
	print("NORMAL ",start.title,"→",dest.title," #",id," ",normal)
	if id<1:
		print("FAIL ",s.note)
		quit(1)
		return
	for day in normal.days:
		s.daily()
		var t=f.find(s,id)
		if s.state.convoys.any(func(cart):return cart.side==s.player and cart.id!=id) or (not t)!=(day+1==normal.days):
			print("FAIL unexpected creation or ETA ",t)
			quit(1)
			return
		if t:print("turn ",day+1," ",t.status," tile ",t.p," paid ",t.paid)
	print("PASS daily ETA, no extra player dispatch")
	quit()
