extends SceneTree
# Run with M5.27.5 then M5.27.6 in the same isolated XDG_DATA_HOME.
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("ma","190")
	var file="user://neutral-bank-test.sav"
	var f=s.freight
	var p=1382
	var q=1384
	var w=s.crossings[s.edge(p,q)]
	var old=OS.get_cmdline_user_args()[0]=="old"
	var cargo=[0,0,0,0,1000]
	if old:
		s.state.fords[p].side="ma"
		s.state.fords[q].side="ma"
		s.economy.funds["ma"]=50000
		var c=s.cities[s.home()]
		c.grain=12000
		f.build(s)
		var id=f.dispatch(s,"ma",c.p,-1,cargo)
		var t=f.find(s,id)
		t.p=p
		t.node=p
		t.path=[f.SEA+w,q]
		t.dest=q
		t.direct=true
		t.status="行军"
		if not s.save_game(file):quit(1);return
		print("OLD ",s.state.fords.size()," ",t.path)
	else:
		if not s.load_game(file):quit(1);return
		var t=s.state.convoys.front()
		print("NEW ",s.state.fords.size()," ",t.path," ",t.cargo)
		if p in s.state.fords or q in s.state.fords or s.state.fords.size()!=13 or t.path!=[2*f.SEA+w,q] or t.cargo!=cargo:quit(1);return
		for i in 45:
			f.tick(s)
			if t.node>=f.SEA:break
		if t.node!=2*f.SEA+w or not s.save_game(file) or not s.load_game(file):quit(1);return
		t=s.state.convoys.front()
		for i in 45:f.tick(s)
		if t.node!=q or t.cargo!=cargo or t.path or t.paid<=0:quit(1);return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		print("PASS legacy bank cleanup, local crossing reroute, midstream save and intact arrival")
	quit()
