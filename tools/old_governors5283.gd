extends SceneTree
# Run with M5.28.2, then use the same isolated user directory for governors5283.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var c=s.cities[s.home()]
	var n=c.gov
	assert(n and n in c.pool)
	s.state.governor_fixture=n
	var other=s.cities.values().filter(func(t):return t.side==s.player and t.p!=c.p and t.pool)[0]
	other.gov=""
	s.state.vacant_fixture=other.p
	assert(s.save_game("user://governors5283.dat"))
	print("PASS previous version save ",n," ",other.title)
	quit()
