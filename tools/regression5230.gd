extends SceneTree
const GalleryMount=preload("res://game/themes/medium_mount.gd")
const GalleryRank=preload("res://game/themes/medium.gd")
func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	for era in ["190","196","228"]:
		g.begin("wei" if era=="228" else "cao",era)
		var s=g.sim
		var a=s.armies[0]
		var before=a.names.duplicate()
		var path="user://gallery-regression-"+era+".test"
		var saved=s.save_game(path)
		if not saved:
			quit(1)
			return
		var state=s.read_campaign(path)
		if not state or state.day!=s.state.day or not s.load_game(path) or s.armies[0].names!=before:
			quit(1)
			return
		print("SAVE ",era," ",before," ",state.day)
	g.begin("shu")
	g.styles.apply("classic",false)
	load("res://game/art_test.gd").new().check(g)
	print("PASS campaign regression")
	g.panel="选国"
	preload("res://game/controls_test.gd").new().key(g,KEY_F4)
	var field=g.rts.field
	for id in field.model.officers:
		var mount=field.bodies[id][1]
		if not mount is GalleryMount or mount.rider.model_id!=preload("res://game/themes/gallery_assets.gd").lookup(field.model.label(id))[0]:
			quit(1)
			return
		field.play({"id":id,"target":7,"skill":"射箭","collapse":false,"hits":{}},.5)
		if mount.rider.clip_name not in ["号令","进击"]:
			quit(1)
			return
	for id in 14:
		if field.model.initial[id] and not field.bodies[id][1] is GalleryRank:
			quit(1)
			return
	print("PASS formation mounted commands and ranks")
	quit()
