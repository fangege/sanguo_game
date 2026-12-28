extends SceneTree
# Run with M5.28.3 in an isolated user directory shared with court5284.gd.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var n=s.cities[s.home()].pool[0]
	var m=s.armies[0].names[0]
	assert(s.economy.court.appoint(s,s.player,"丞相",n))
	assert(s.economy.court.appoint(s,s.player,"大将军",m))
	s.state.fixture=[n,m]
	assert(s.save_game("user://old5284.sav"))
	print("PASS M5.28.3 legacy cabinet ",s.state.fixture)
	quit()
