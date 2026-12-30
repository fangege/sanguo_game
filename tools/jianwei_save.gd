extends SceneTree
# Run with "write" on the old build and "read" on the new build in the same user directory.
var s
var n=0
var failed=0
func check(ok,msg):
	n+=1
	if not ok:
		failed+=1
		print("FAIL ",msg)
func sample(ai,reverse,sailed):
	var x="ma"
	s.reset("zhang" if ai else x,"196",true,false)
	var src=s.by_id.ja if reverse else s.by_id.cd
	var dst=s.by_id.cd if reverse else s.by_id.ja
	for p in [src,dst]:
		s.cities[p].side=x
		s.cities[p].grain=4000
	s.economy.funds[x]=100000
	var uid=s.spawn(src,[s.cities[src].pool.pop_back()],3000,x,"普通步兵",20000)
	var a=s.armies[uid]
	a.mix=[3000,0,0,0,0,0,0]
	if ai:
		a.objective=dst
		a.path=s.path(src,dst,x,a.mix)
		a.reinforce=true
	else:check(s.command(a,dst,false,"入城"),"old order")
	if sailed:
		for i in 200:
			if ai:s.regent.move(s,a,.125)
			else:s.play_step(.125,"player")
			if a.voyage.size()==1:break
		check(a.port>=0 and a.voyage.size()==1,"old boat")
	var id=s.freight.dispatch(s,x,src,dst,[0,0,0,0,1000])
	check(id>=0,"old dispatch")
	if id>=0 and sailed:
		var t=s.state.convoys.back()
		while t.path and t.node<20000:s.freight.step(s,t)
		check(t.node>=20000,"old shuttle")
	return uid

func verify(ai,reverse):
	var src=s.by_id.ja if reverse else s.by_id.cd
	var dst=s.by_id.cd if reverse else s.by_id.ja
	var a=s.armies.values()[0]
	var t=s.state.convoys[0]
	check(t.cargo==[0,0,0,0,1000] and a.men==3000,"cargo and men")
	check(a.path.back()==dst and s.idx([28,28]) in a.path,"reroute")
	check(s.freight.graph.has_point(t.node) and t.dest==dst,"freight node")
	for k in 20:
		if not t.path:break
		t.left=60
		s.freight.step(s,t)
	check(s.cities[dst].grain==5000,"cargo received")
	for tick in 550:
		if a.p==dst:break
		if ai:s.regent.move(s,a,.125)
		else:s.play_step(.125,"player")
		if s.points(a)==0:s.state.day+=1
	check(a.port<0 and a.p==dst and a.men==3000,"friendly destination")
	check(s.save_game("user://after_ja.save") and s.load_game("user://after_ja.save"),"round-trip")

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	var old="write" in OS.get_cmdline_user_args()
	for ai in [false,true]:
		for reverse in [false,true]:
			for sailed in [false,true]:
				var key="user://jianwei_%d%d%d.save"%[int(ai),int(reverse),int(sailed)]
				if old:
					sample(ai,reverse,sailed)
					check(s.save_game(key),"old save "+key)
				else:
					var loaded=s.load_game(key)
					check(loaded,"load "+key)
					if loaded:verify(ai,reverse)
	print("LEGACY ",old," checks=",n," failed=",failed)
	quit(int(failed>0))
