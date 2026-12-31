extends SceneTree
var count=0
var failed=0
func check(ok,msg):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",msg)

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var ex=load("res://game/strategy/expedition.gd").new()
	s.reset("wei","228")
	var e=s.economy
	for i in 7:
		var mix=[0,0,0,0,0,0,0]
		mix[i]=1000
		var price=[100,120,120,120,180,240,150][i]
		for rate in [60,90,120,180]:
			check(e.field_food(1000,mix,rate)==int(price*mini(120,rate)/60),"food "+str(i)+" @"+str(rate))
			check(e.wage(1000,mix,rate)==int(e.PAY[i]*rate/60),"salary "+str(i)+" @"+str(rate))
		check(e.provisions(1000,mix)==price*9,"starting grain")
	check(e.field_food(7,[1,1,1,1,1,1,1],180)==3,"sum before ceiling")
	var mixed=[0,3000,3000,2000,1000,0,1000]
	check(e.provisions(10000,mixed)==11610,"mixed provisions")
	check(e.field_food(10000,mixed,180)==2580,"mixed siege")
	check(e.field_food(10000,mixed,180,.1)==2322,"court discount")
	for human in [true,false]:
		s.reset("wei","228")
		var sh=s.by_id[s.cfg.starts.shu.capital]
		var c=s.cities[sh if human else s.home()]
		var p=s.links[c.p].filter(func(q):return s.war.land_edge(s,q,c.p) and q not in s.cities)[0]
		var a=s.armies[0] if human else s.armies[s.spawn(p,[s.cities[sh].pool.pop_back()],4100,"shu","普通步兵",3690)]
		a.p=p
		a.pos=s.point(p)
		a.men=4100
		a.grain=3690
		a.mix=[4100,0,0,0,0,0,0]
		c.guard=1500
		s.corps.sync(c)
		s.war.start(s,a,c)
		check(s.war.current(s,c)==a,"started")
		check(e.ration(a,s)==820,"4100 militia")
		check(e.wage(a.men,a.mix,e.rate(s,a))==492,"unchanged salary")
		check("每轮耗 820" in s.supply_hint(a),"hint")
		check("攻粮 5 轮" in s.war.supply(s,a,c),"forecast")
		var reserve=c.siege_food
		var cost=s.war.consumption(s,c)
		var hp=c.wall
		s.feed_armies()
		s.war.tick(s)
		check(a.grain==2870 and a.elapsed==0 and c.wall==hp,"arrival")
		check(c.siege_food==reserve-cost-s.Works.decay(c,reserve-cost),"independent defender ration")
		s.feed_armies()
		s.war.tick(s)
		check(a.grain==2050 and a.elapsed==1 and c.wall==hp-2,"second turn")
		if human:
			var path="user://siege5364.test"
			check(s.save_game(path) and s.load_game(path),"save/load")
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			check(s.armies[0].grain==2050 and s.economy.ration(s.armies[0],s)==820,"restored")
	s.reset("wei","228")
	var plans=0
	for c in s.cities.values():
		if c.type!="city" or c.side!=s.player or c.guard<1000:continue
		for d in s.cities.values():
			if d.side==c.side or d.type!="city":continue
			var row=ex.march(s,c,d,"siege",mini(1500,c.guard),true)
			if not row:continue
			var rate=e.court.rate(s,c.side).rations
			check(row.food==e.field_food(row.n,row.mix,90,rate)*6,"AI food budget")
			plans+=1
			break
		if plans>=3:break
	check(plans>0,"AI plans")
	print("RATIONS ",count," checks, ",plans," AI plans, ",failed," failed")
	quit(1 if failed else 0)
