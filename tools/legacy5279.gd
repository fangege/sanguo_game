extends SceneTree
# Run in a private test data directory with the previous EXE first, then this release.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228",false)
	var path="user://compatibility5279.save"
	var old=OS.get_cmdline_user_args().has("baseline")
	if old:
		if not s.save_game(path):
			quit(1)
			return
	elif not s.load_game(path):
		quit(1)
		return
	var errors=0
	for n in ["司马懿","关羽","祖茂"]:
		var wins=0
		var losses=0
		for i in 100:
			wins+=int(s.fate(n,i,false,false,true)=="阵亡")
			losses+=int(s.fate(n,i,true,true,true)=="阵亡")
		var expected=[2,14] if n=="祖茂" or (old and n=="司马懿") else [1,1] if old else [0,0]
		print(n," ",[wins,losses])
		if expected!=[wins,losses]:errors+=1
	print("compatibility errors=",errors)
	quit(1 if errors else 0)
