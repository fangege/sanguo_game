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
	var dp=-1
	for d in s.cities.values():
		if d.title=="广陵":dp=d.p
	var a=s.cities[h]
	var b=s.cities[dp]
	for c in [a,b]:
		c.pop=60000
		s.war.update(c)
		c.guard=0
		c.grain=0
		c.material=[0,0,0]
	a.material=[1000,1500,1000]
	a.guard=2000
	a.grain=20000
	s.economy.funds[s.player]=20000
	var cap=f.limits(s,b)
	b.material=[cap[0]-320,0,cap[2]]
	b.guard=cap[3]-217
	var batch=[500,500,500,500,1000]
	var id=f.dispatch(s,s.player,h,dp,batch)
	var t=f.find(s,id)
	if not t:
		print("FAIL dispatch ",s.note)
		quit(1)
		return
	var days=f.estimate(t.node,t.path,t.cargo).days
	for i in days:f.advance(s)
	print("ARRIVAL ",days," left ",t.cargo," stock ",f.assets(b))
	check(f.stationed(s,dp)==[t] and t.status=="待腾仓","docked")
	check(t.cargo==[180,0,500,283,0] and f.assets(b)==[cap[0],500,cap[2],cap[3],1000],"exact mixed remainder")
	check(f.fee(t.cargo,false)==23,"round up remaining batches")
	check(s.save_game("user://dock.sav") and s.load_game("user://dock.sav"),"reload cargo")
	a=s.cities[h]
	b=s.cities[dp]
	t=f.find(s,id)
	check(t and t.retry and t.cargo==[180,0,500,283,0],"preserve odd numbers")
	check(cap==f.limits(s,b),"save preserves valid level and limits")
	var cost=t.paid
	b.material[0]-=80
	f.advance(s)
	print("RETRY ",cost," ",t.paid," ",t.cargo," ",f.assets(b)," cap ",cap," now ",f.limits(s,b)," ",t.status)
	check(t.paid==cost+23 and t.cargo[0]==100 and b.material[0]==cap[0],"retry and billing")
	check(not f.destroy(s,id) and not f.transfer(s,id,[101,0,0,0,0]),"deny overdraw and scuttle")
	b.material[0]-=100
	b.material[2]-=500
	b.guard-=283
	f.advance(s)
	check(not f.find(s,id) and not f.unload(s,t),"retire once")
	var cash=s.economy.funds[s.player]
	f.advance(s)
	check(cash==s.economy.funds[s.player],"no more fees")
	b.grain=0
	g.city_id=h
	g.panel="城池"
	await press("物资运输")
	await press("运自动")
	await press("运货/4/1")
	await press("运终")
	g.action("运选/"+str(dp))
	await press("运发")
	id=g.freight_panel.current
	t=f.find(s,id)
	if not t:
		print("FAIL manual start ",s.note)
		quit(1)
		return
	check(not t.auto_store and f.incoming(s,dp)==f.EMPTY,"manual no booking")
	g.action("关闭")
	for i in days:f.advance(s)
	check(f.parked(s,t) and b.grain==0 and t.cargo[4]==1000,"arrive loaded")
	b.grain=2000
	g.city_id=dp
	g.team_tab=true
	await press("运队/"+str(id))
	await press("运部分")
	await press("运步/100")
	await press("运量/4/1")
	await press("运执行")
	check(t.cargo[4]==900 and b.grain==2100,"partial by button")
	await press("运追加")
	await press("运量/4/1")
	await press("运执行")
	check(t.cargo[4]==1900 and b.grain==1100,"reload by button")
	check(not f.transfer(s,id,[0,0,0,0,1],true),"reject reload fragment")
	f.advance(s)
	check(t.cargo[4]==1900 and b.grain==1100,"remain parked")
	g.action("关闭")
	await press("本城运输")
	await press("运看/"+str(id))
	await press("运全卸")
	check(not f.find(s,id) and b.grain==3000,"retire from city panel")
	g.action("关闭")
	id=f.dispatch(s,s.player,dp,-1,[0,0,0,0,2000],false)
	t=f.find(s,id)
	check(f.transfer(s,id,[0,0,0,0,443]) and t.cargo[4]==1557,"non-lot unloading")
	var original=a.grain
	check(f.redirect(s,id,h) and not f.stationed(s,dp).has(t),"release dock")
	for i in 12:
		if f.parked(s,t):break
		f.advance(s)
	check(f.parked(s,t) and t.p==h and t.cargo[4]==1557 and a.grain==original,"manual onward arrival")
	check(f.transfer(s,id,[0,0,0,0,1557]) and a.grain==original+1557 and not f.find(s,id),"finish onward")
	var nslots=s.economy.team_limit(b)
	b.grain=10000
	for i in nslots:check(f.dispatch(s,s.player,dp,-1,[0,0,0,0,1000])>0,"park limited")
	check(f.dispatch(s,s.player,dp,-1,[0,0,0,0,1000])<0,"reject extra staging")
	id=f.dispatch(s,s.player,h,dp,[0,0,0,0,1000],false)
	for i in days:f.advance(s)
	t=f.find(s,id)
	check(t.status=="等候驻位" and f.stationed(s,dp).size()==nslots,"arrive at full dock")
	f.transfer(s,f.stationed(s,dp)[0].id,[0,0,0,0,1000])
	f.advance(s)
	check(f.parked(s,t) and f.stationed(s,dp).size()==nslots,"claim freed slot")
	var old=b.side
	b.side="wu"
	b.grain=0
	f.capture_city(s,b,old)
	check(not f.find(s,id) and b.grain==nslots*1000,"garrison seized")
	b.side=old
	s.armies.clear()
	g.city_id=h
	g.team_tab=true
	var names=s.heroes.keys().slice(0,4)
	for name in names:
		s.corps.db.officers[name]=[100,100,100,100,100,100,100]
		s.heroes[name].command=5000
		s.heroes[name].lead=99
		a.pool.erase(name)
	var x=s.spawn(h,[names[0]],600,s.player,"普通步兵",800)
	var y=s.spawn(h,[names[1]],200,s.player,"普通步兵",1100)
	var u=s.armies[x]
	var v=s.armies[y]
	u.station=h
	v.station=h
	u.mix=[100,0,0,0,500,0,0]
	v.mix=[0,0,0,200,0,0,0]
	var r=g.exchange.rules
	s.heroes[names[1]].march_day=s.state.day
	s.heroes[names[1]].mp=11
	var stock=f.assets(a)
	cash=s.economy.funds[s.player]
	check(r.nearby(s,u,v),"same station")
	await press("互调/"+str(x))
	await press("互兵/4/-1")
	await press("互兵/7/1")
	await press("互确认")
	print("TRANSFER ",u.mix," / ",v.mix," grain ",u.grain," ",v.grain," MP ",s.points(u)," ",s.points(v))
	check(u.men==500 and v.men==300 and u.mix[4]==400 and v.mix[4]==100,"transfer cavalry")
	check(u.grain==900 and v.grain==1000 and f.assets(a)==stock and s.economy.funds[s.player]==cash,"no warehouse / money")
	check(s.points(u)==11 and s.points(v)==11,"no MP refresh")
	var d=r.draft(s,x,y)
	d.left[4]-=50
	s.corps.db.officers[names[1]][4]=0
	check(not r.commit(s,d) and v.mix[4]==100,"invalid cavalry")
	s.corps.db.officers[names[1]][4]=100
	s.heroes[names[1]].command=301
	check(not r.commit(s,d) and u.mix[4]==400,"capacity")
	s.heroes[names[1]].command=5000
	d.left[4]=-1
	check(not r.commit(s,d),"negative")
	d.left[4]=300
	u.grain+=1
	check(not r.commit(s,d),"stale draft")
	d=r.draft(s,x,y)
	d.team=[]
	check(not r.commit(s,d),"must retain officer")
	u.names.append(names[2])
	await press("互调/"+str(x))
	await press("互将/"+names[2])
	await press("互确认")
	check(v.names==[names[1],names[2]] and u.names==[names[0]],"hero switch")
	var z=s.spawn(h,[names[3]],100,s.player,"普通步兵",200)
	s.armies[z].station=h
	await press("互调/"+str(x))
	await press("互选/"+str(z))
	await press("互量/0")
	await press("互兵/4/-1")
	await press("互取消")
	check(u.mix[4]==400 and s.armies[z].men==100,"cancel three-party picker")
	s.armies.erase(z)
	u.erase("station")
	v.erase("station")
	for p in s.graph.weights:
		if p in s.cities or s.hostile(p):continue
		for q in s.graph.weights[p]:
			if q in s.cities or s.hostile(q) or s.edge(p,q) in s.crossings:continue
			u.p=p
			v.p=q
			u.pos=s.point(p)
			v.pos=s.point(q)
			break
		if u.p!=h:break
	check(r.nearby(s,u,v),"adjacent")
	g.selected=[x]
	g.panel=""
	var grid=load("res://game/ui/command_grid.gd").new()
	check(grid.commands(g.hud,-1).any(func(item):return item[1]=="互调/"+str(x)),"field button")
	var before=v.p
	v.p=dp
	v.pos=s.point(dp)
	check(not r.nearby(s,u,v),"no remote transfer")
	v.p=before
	v.pos=s.point(before)
	d=r.draft(s,x,y)
	d.left[0]-=25
	check(r.commit(s,d) and v.mix[0]==25,"field exchange")
	v.retreat=true
	check(not r.nearby(s,u,v),"no retreat")
	v.retreat=false
	v.path=[u.p]
	check(not r.nearby(s,u,v),"no moving")
	v.path=[]
	v.port=dp
	check(not r.nearby(s,u,v),"no water")
	v.port=-1
	v.side="wu"
	check(not r.nearby(s,u,v),"no cross-side")
	print("QUARTERMASTER checks=",checks," failures=",failed)
	quit(1 if failed else 0)
