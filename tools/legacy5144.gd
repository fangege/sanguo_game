extends SceneTree
# Run against M5.14.4 with a fresh directory and file prefix after --.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var prefix=OS.get_cmdline_user_args()[0]
	s.reset("jian","190")
	if s.map.has("summits"):
		quit(1)
		return
	var a=s.armies[0]
	a.erase("station")
	for peak in [1256,2444]:
		if not s.legal(peak):
			quit(1)
			return
		a.p=peak
		a.pos=s.point(peak)
		a.path=[]
		a.queue=[[peak,"行军",-1],[peak+1,"行军",-1]]
		if not s.save_game(prefix+str(peak)+".sav"):
			quit(1)
			return
		a.p=peak-1
		a.pos=s.point(a.p).lerp(s.point(peak),.35)
		a.path=[peak,peak+1]
		a.queue=[]
		if not s.save_game(prefix+"route"+str(peak)+".sav"):
			quit(1)
			return
		a.path=[peak]
		if not s.save_game(prefix+"goal"+str(peak)+".sav"):
			quit(1)
			return
	print("PASS six M5.14.4 migration cases")
	quit()
