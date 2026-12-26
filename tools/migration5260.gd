extends SceneTree
# Run with both packs, in order, and with the same isolated user directory.
func _initialize():go.call_deferred()
func go():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var path="user://convoy-migration-test.sav"
	if not s.state.has("supply_version"):
		s.state.grain.wei=123457
		if not s.save_game(path):
			print("FAIL writing fixture")
			quit(1)
			return
		print("Saved M5.25.6")
		quit()
		return
	if not s.load_game(path):
		print("FAIL loading fixture")
		quit(1)
		return
	var before={}
	for c in s.cities.values():before[c.p]=s.freight.assets(c)
	if not s.save_game(path) or not s.load_game(path) or s.economy.total_food(s,"wei")!=123457:
		print("FAIL resave")
		quit(1)
		return
	for p in before:
		if before[p]!=s.freight.assets(s.cities[p]):
			print("FAIL repeat upgrade")
			quit(1)
			return
	print("PASS migration ",before.size()," sites; Wei food ",s.economy.total_food(s,"wei"))
	quit()
