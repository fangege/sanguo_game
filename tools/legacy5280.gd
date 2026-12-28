extends SceneTree
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var c=s.cities[s.home()]
	var path="user://legacy5280.save"
	if not c.has("training"):
		assert(c.guard>=500)
		assert(s.freight.dispatch(s,s.player,c.p,-1,[0,0,0,500,0])>=0)
		assert(s.save_game(path))
		print("OLD ",s.cities.size()," towns, ",s.armies.size()," teams, ",s.state.convoys.size()," carts")
	else:
		var old=s.read_campaign(path)
		assert(old and s.load_game(path))
		for p in s.cities:
			var town=s.cities[p]
			var prev=old.cities[p]
			assert(town.mix==[prev.guard,0,0,0,0,0,0])
			assert(town.material==prev.material and town.grain==prev.grain and town.pop==prev.pop)
		for id in old.armies:
			assert(s.armies[id].mix==old.armies[id].mix and s.armies[id].men==old.armies[id].men)
		assert(s.economy.funds==old.funds)
		assert(s.state.convoys[0].troops==[500,0,0,0,0,0,0])
		assert(s.save_game("user://migrated.save") and s.load_game("user://migrated.save"))
		print("MIGRATED ",s.cities.size()," towns, ",s.armies.size()," teams, ",s.state.convoys.size()," carts")
	quit()
