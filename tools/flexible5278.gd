extends SceneTree
var checks=0
var failed=0
func check(cond,label):
	checks+=1
	if not cond:
		failed+=1
		if failed<15:print("FAIL ",label)
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("ma","190")
	var s=g.sim
	var f=s.corps
	var ui=load("res://game/controls_test.gd").new()
	var c=s.cities[s.home()]
	var wallet=s.economy.funds
	wallet.ma=1000000
	c.guard=20000
	c.grain=50000
	c.material=[50000,50000,50000]
	var ma=["马腾"]
	var max_n=s.capacity(ma)
	var heavy=[0,0,0,0,0,max_n,0]
	var bow=[0,0,0,max_n,0,0,0]
	var rider=f.plan(s,c,null,ma,max_n)
	print("MA ",c.title," ",max_n," ",rider," cost ",f.cost(rider))
	check(rider[0]==0 and rider[4]+rider[5]>=max_n*.5,"cavalry preference")
	check(f.issue(s,ma,heavy,f.stock(s,c))=="","full heavy cavalry")
	check(f.plan(s,c,null,["刘备"],max_n)==bow,"single specialist")
	check(f.issue(s,["刘备"],heavy,f.stock(s,c))!="","ineligible")
	check(f.issue(s,ma,[0,0,0,0,1,max_n,0],f.stock(s,c))!="","no double command")
	check(f.issue(s,ma+["刘备"],[0,2000,2000,0,0,0,0],f.stock(s,c))!="","mixed leader capacity")
	check(f.conflict(c,[0,800,0,0,0,0,200])=="" and f.conflict(c,[0,799,0,0,0,0,201])!="","engine boundary")
	var saved={men=1000,mix=[1000,0,0,0,0,0,0]}
	check(f.plan(s,c,saved,ma,1000)==saved.mix,"no silent refit")
	check(f.plan(s,c,saved,ma,1000,"",true)[0]==0 and saved.mix[0]==1000,"voluntary upgrade")
	var siege=f.plan(s,c,null,ma,3000,"siege")
	var plain=f.plan(s,c,null,ma,3000,"ride")
	var hills=f.plan(s,c,null,ma,3000,"rough")
	print("MISSION ",siege," ",plain," ",hills)
	check(siege[6]>=300 and plain[4]+plain[5]>siege[4]+siege[5] and hills[4]+hills[5]==0,"mission profiles")
	var r=RandomNumberGenerator.new()
	r.seed=5278
	var tested=0
	var everyone=JSON.parse_string(FileAccess.get_file_as_string("res://data/gallery5230.json")).keys()
	for n in everyone:
		if not s.heroes.has(n):s.officer(n)
		var count=s.capacity([n])
		var rating=f.rating(s,n)
		var apt=f.aptitude(s,n)
		for k in range(1,6):check(rating[k]==(count if apt[k] else 0),n+" eligibility")
		var v=f.plan(s,c,null,[n],count)
		check(f.total(v)==count and v[0]==0 and not f.issue(s,[n],v,f.stock(s,c)) and not f.conflict(c,v),n+" fully equipped")
		tested+=1
	print("ALL ",tested)
	for trial in 400:
		var team=[everyone[trial]]
		var next=everyone[(trial+117)%400]
		if trial%2:team.append(next)
		var town=c.duplicate(true)
		var count=r.randi_range(1,s.capacity(team))
		town.material=[r.randi_range(0,count),r.randi_range(0,count),r.randi_range(0,count)]
		var v=f.plan(s,town,null,team,count,["","siege","rough","ride","thrifty"][trial%5])
		check(f.total(v)==count and not f.issue(s,team,v,f.stock(s,town)) and not f.conflict(town,v),str([team,count,town.material,v]))
		var old={men=count,mix=v}
		var again=f.plan(s,town,old,team,count,"",true)
		check(f.total(again)==count and not f.issue(s,team,again,f.stock(s,town,old)) and not f.conflict(town,again,v),"refit "+str(team))
	c.material=[0,0,0]
	check(f.plan(s,c,null,ma,1300)==[1300,0,0,0,0,0,0],"no stock")
	c.material=[1000,0,0]
	check(f.plan(s,c,null,ma,1300)==[300,0,0,0,1000,0,0],"light only")
	c.material=[0,300,700]
	check(f.plan(s,c,null,ma,1000)[0]==0,"balanced raw resources")
	c.material=[max_n,ceili(1.2*max_n),0]
	wallet.ma=200
	var poor=c.duplicate(true)
	poor.material=[1000,1000,1000]
	check(f.plan(s,poor,null,ma,1000)==[0,0,1000,0,0,0,0],"affordable spears")
	wallet.ma=100
	var mixed=f.plan(s,poor,{men=1000,mix=[1000,0,0,0,0,0,0]},ma,1000,"",true)
	check(mixed==[500,0,500,0,0,0,0],"partial funded refit")
	check(f.plan(s,c,null,ma,1000)==[1000,0,0,0,0,0,0],"cash floor")
	wallet.ma=100000
	g.open_city(c.p)
	g.action("出征")
	g.draft=ma
	g.troops=max_n
	g.layout.begin(g,"分兵")
	g.layout.action(g,"清空")
	g.layout.sliding=5
	g.layout.slide(979)
	check(g.layout.mix==heavy and g.layout.issue(g)=="","manual slider")
	await ui.draw(g)
	g.layout.action(g,"应用")
	check(g.layout.saved==heavy,"selection applied")
	if "马腾" not in c.pool:c.pool.append("马腾")
	var before=c.guard
	var uid=s.dispatch(c,ma,max_n,"普通步兵",heavy)
	check(uid>=0 and s.armies[uid].mix==heavy and c.guard==before-max_n and c.material==[0,0,0] and wallet.ma==100000-s.war.equipment(heavy),"paid once "+s.note)
	var board=load("res://game/hex/board.gd").new(s.encounter.build(s,true))
	var h=board.units.values().filter(func(a):return a.title=="赵云").front()
	var unit=board.units.values().filter(func(a):return a.s==h.s and a.k==4).front()
	h.bound=unit.id
	h.p=unit.p
	check(board.aura(unit)==h.aura+20,"S on cavalry")
	unit.effects["离间"]={penalty=.3}
	check(board.aura(unit)==0,"disabled")
	unit.effects.clear()
	h.bound=-1
	check(board.aura(unit)==0,"unbind")
	print("FLEX checks=",checks," failed=",failed)
	g.queue_free()
	await process_frame
	quit(1 if failed>0 else 0)
