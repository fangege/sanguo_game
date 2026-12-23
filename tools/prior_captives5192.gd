# Run against M5.19.1. Simulate an old save made just after retaking a city.
extends SceneTree
func _initialize():
	var s=preload("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var c=s.cities[s.home()]
	var a=s.armies[0]
	var n=a.names.pop_back() if a.names.size()>1 else c.pool.pop_back()
	s.heroes[n].status="被俘"
	s.heroes[n].captured_from=c.side
	s.heroes[n].appeal_day=0
	c.captives.append(n)
	if c.gov==n:c.gov=""
	print("prior ",n," ",s.save_game("user://prior_captives5192.test"))
	quit()
