extends SceneTree
func _initialize():
	var s=preload("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	s.declare("shu",s.home(),false)
	s.economy.rules.ai.active=false
	for i in 4:s.daily()
	print("war:",s.save_game("user://5186_old_war.test"))
	s.daily()
	s.peace.expire(s)
	print("expired:",s.save_game("user://5186_old_expired.test"))
	s.reset("wei","228")
	var c=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var a=s.armies[0]
	c.guard=500
	s.corps.sync(c)
	a.men=3000
	s.contact(a,c.p)
	print("siege:",a.has("block")," ",s.save_game("user://5186_old_siege.test"))
	quit()
