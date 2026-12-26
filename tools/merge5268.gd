extends SceneTree
var g
var tests
var checks=0
var failed=0
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	check(false,"missing "+key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	tests=load("res://game/controls_test.gd").new()
	var s=g.sim
	var f=s.freight
	var h=s.home()
	s.armies.clear()
	g.panel="城池"
	g.city_id=h
	g.team_tab=true
	var town=s.cities[h]
	var names=s.heroes.keys().slice(0,5)
	for c in s.cities.values():
		for n in names:c.pool.erase(n)
	for n in names:
		s.corps.db.officers[n]=[100,100,100,100,100,100,100]
		s.heroes[n].command=5000
		s.heroes[n].lead=99
	var x=s.spawn(h,[names[0]],600,s.player,"普通步兵",800)
	var y=s.spawn(h,[names[1],names[2]],200,s.player,"普通步兵",1100)
	var u=s.armies[x]
	var v=s.armies[y]
	u.station=h
	v.station=h
	u.mix=[100,0,0,0,500,0,0]
	v.mix=[0,25,25,100,0,25,25]
	u.morale=70
	v.morale=90
	s.heroes[names[1]].march_day=s.state.day
	s.heroes[names[1]].mp=11
	var r=g.exchange.rules
	var stock=f.assets(town)
	var pop=town.pop
	var cash=s.economy.funds[s.player]
	var expected=[100,25,25,100,500,25,25]
	var d=r.merged(r.draft(s,x,y),y)
	check(d.peer==[names[1],names[2],names[0]] and d.team==[],"officers, keep right leader")
	check(r.right(d)==expected+[1900] and r.issue(s,d)=="","seven classes and grain")
	var bad=d.duplicate(true)
	bad.left[7]=1
	check(not r.commit(s,bad),"forged split")
	bad=d.duplicate(true)
	bad.peer.pop_back()
	check(not r.commit(s,bad),"lost officer")
	bad=d.duplicate(true)
	bad.merge_to=-1
	check(not r.commit(s,bad),"bad receiver")
	u.grain+=1
	check(not r.commit(s,d),"inventory changed")
	u.grain-=1
	u.names.append(names[3])
	check(not r.commit(s,d),"roster changed")
	var too_many=r.merged(r.draft(s,x,y),x)
	check(not r.commit(s,too_many) and "3 将" in r.issue(s,too_many),"4 officers")
	await press("互调/"+str(x))
	await press("互并左")
	await tests.draw(g)
	check(not g.hud.buttons.any(func(row):return row[1]=="互并确认"),"disabled confirmation")
	await press("互取消")
	u.names.pop_back()
	for n in names:s.heroes[n].command=220
	check(not r.commit(s,d),"command limit")
	for n in names:
		s.heroes[n].command=5000
		s.corps.db.officers[n][4]=0
	check(not r.commit(s,d),"no cavalry aptitude")
	for n in names:s.corps.db.officers[n][4]=100
	v.retreat=true
	check(not r.commit(s,d),"retreat")
	v.retreat=false
	v.path=[h]
	check(not r.commit(s,d),"marching")
	v.path=[]
	v.port=h
	check(not r.commit(s,d),"afloat")
	v.port=-1
	v.side="wu"
	check(not r.commit(s,d),"enemy")
	v.side=s.player
	v.block=h
	check(not r.commit(s,d),"besieging")
	v.erase("block")
	check(s.armies.size()==2 and u.men==600 and v.men==200 and v.grain==1100,"no state changes")
	g.selected=[x]
	await press("互调/"+str(x))
	await press("互兵/4/-1")
	await press("互并左")
	check(g.exchange.d.left==expected+[1900],"discard interim changes")
	await press("互并右")
	check(g.exchange.d==d,"switch sides")
	await press("互重置")
	check(not g.exchange.d.has("merge_to") and g.exchange.d.left==r.manifest(s,u),"reset")
	await press("互并右")
	await press("互取消")
	check(s.armies.size()==2 and u.names==[names[0]] and v.men==200,"preview cancellation")
	await press("互调/"+str(x))
	await press("互并右")
	await press("互并确认")
	check(g.panel=="城池" and g.selected==[y],"return to city and reselect")
	check(x not in s.armies and s.armies.size()==1 and s.stationed(v),"one occupied slot")
	check(v.mix==expected and v.men==800 and v.grain==1900 and v.names==d.peer,"intact")
	check(v.morale==75 and s.points(v)==11,"weighted morale, minimum movement")
	check(f.assets(town)==stock and s.economy.funds[s.player]==cash and town.pop==pop,"no city debit")
	check(not r.commit(s,d),"no double commit")
	print("CITY ",v.names," ",v.mix," grain ",v.grain," MP ",s.points(v))
	var save_path="user://merge5268.sav"
	check(s.save_game(save_path) and s.load_game(save_path),"save and load")
	v=s.armies[y]
	check(x not in s.armies and s.stationed(v) and v.names==d.peer and v.grain==1900 and v.men==800 and v.mix==expected,"persist merge")
	v.names.pop_back()
	v.erase("station")
	var z=s.spawn(h,[names[0]],0,s.player,"普通步兵",120)
	var w=s.armies[z]
	w.mix=[0,0,0,0,0,0,0]
	for p in s.graph.weights:
		if p in s.cities or s.hostile(p):continue
		for q in s.graph.weights[p]:
			if q in s.cities or s.hostile(q) or s.edge(p,q) in s.crossings:continue
			w.p=p
			v.p=q
			w.pos=s.point(p)
			v.pos=s.point(q)
			break
		if w.p!=h:break
	var before=w.p
	var follower=s.spawn(h,[names[3]],100,s.player,"普通步兵",200)
	var follow=s.armies[follower]
	follow.target=y
	follow.mode="跟随"
	follow.queue=[[v.p,"跟随",y]]
	check(r.nearby(s,w,v),"field pair")
	var edge=s.edge(w.p,v.p)
	s.crossings[edge]=true
	check(not r.nearby(s,w,v),"crossing")
	s.crossings.erase(edge)
	g.selected=[y]
	g.panel=""
	v.landed=s.state.day
	v.empty_days=2
	g.exchange.open(g,z,y)
	await press("互并左")
	await press("互并确认")
	check(g.panel=="" and g.selected==[z] and w.p==before and y not in s.armies,"field keep left")
	check(w.names[0]==names[0] and w.men==800 and w.grain==2020 and w.morale==75,"officer only")
	check(s.points(w)==0 and w.empty_days==2,"landed and hungry")
	check(follow.target==z and follow.queue==[[before,"跟随",z]],"follow orders")
	print("FIELD ",w.names," ",w.mix," grain ",w.grain," MP ",s.points(w))
	print("MERGE checks=",checks," failures=",failed)
	quit(1 if failed else 0)
