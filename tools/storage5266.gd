extends SceneTree
var checks=0
var failed=0
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	var sites=0
	for year in ["190","196","228"]:
		g.begin("wei" if year=="228" else "ma",year)
		s=g.sim
		for c in s.cities.values():
			sites+=1
			var cap=s.freight.limits(s,c)
			var guard=7000 if c.type=="gate" else floori(c.pop*.085)
			var d=s.corps.db.cities[c.id]
			var tag=year+c.title
			if c.type=="gate":
				check(cap==[3000,10000,15000,guard,40000],tag)
			elif c.type=="port":
				check(cap==[3000,7000,12000,guard,32000],tag)
			else:
				var tier=c.level
				var expected=[1200+600*tier,2500+1500*tier,4000+2500*tier,guard,8000+8000*tier]
				var scale=[d.horses,d.iron,d.wood,1,d.agri]
				for i in 5:expected[i]=roundi(expected[i]*(9+scale[i])*.1)
				check(cap==expected,tag+" stars")
				var built=c.duplicate(true)
				built.structures={"粮仓":3,"马厩":3}
				var levels=mini(tier,3)
				expected[0]=roundi(expected[0]*(1.+.2*levels))
				expected[4]=roundi(expected[4]*(1.+.25*levels))
				check(s.freight.limits(s,built)==expected,tag+" buildings")
				check(s.corps.output(built).slice(1)==s.corps.output(c).slice(1),tag+" no iron/wood production bonus")
	check(sites==231,"all scenarios")
	var town=s.cities[s.home()]
	var port=s.cities.values().filter(func(c):return c.type=="port" and c.side==s.player).front()
	var f=s.freight
	var e=s.economy
	var sample=town.duplicate(true)
	sample.level=5
	sample.pop=120000
	for star in range(1,6):
		sample.agri=star
		check(s.Works.storage(sample)==48000+4800*(star-1),"food band "+str(star))
		sample.structures={"粮仓":3}
		check(s.Works.storage(sample)==84000+8400*(star-1),"stack "+str(star))
		sample.structures={}
	var specialized=s.corps.depot(town)
	town.material=[specialized[0]-4,specialized[1]-4,specialized[2]-4]
	s.corps.produce(town,0.,[2,2,2])
	for i in 3:check(town.material[i]==specialized[i]-2,"reserve incoming "+str(i))
	s.corps.produce(town,0.)
	check(town.material==specialized,"production fills but never exceeds")
	town.structures={"马厩":3,"粮仓":3}
	town.material[0]=s.corps.depot(town)[0]
	town.grain=s.Works.storage(town)
	var before=f.assets(town)
	town.structures={}
	s.corps.produce(town,0.)
	check(f.assets(town)==before and f.free_space(s,town)[0]==0 and f.free_space(s,town)[4]==0 and e.ledger(s,town).food<=0,"demolition preserves surplus")
	check(s.save_game("user://storage5266.sav") and s.load_game("user://storage5266.sav"),"reload")
	town=s.cities[town.p]
	port=s.cities[port.p]
	check(f.assets(town)==before,"old overflow restored")
	s.economy.funds[s.player]=20000
	port.material=[3000,7000,12000]
	port.grain=32000
	var id=f.dispatch(s,s.player,port.p,-1,[100,500,500,0,1000])
	var t=f.find(s,id)
	check(t!=null,"mixed cargo")
	if t:
		port.material[0]+=60
		port.grain+=700
		var amount=f.handling_limit(s,t,false)
		check(amount==[40,500,500,0,300],"port partial")
		check(f.transfer(s,id,amount) and t.cargo==[60,0,0,0,700] and f.free_space(s,port)[4]==0,"no overflow")
		check(not f.transfer(s,id,t.cargo),"full port")
		port.grain-=700
		port.material[0]-=60
		check(f.transfer(s,id,t.cargo) and not f.find(s,id),"finish unloading")
	g.panel="城池"
	g.city_id=town.p
	g.mouse=Vector2(1039,548)
	await ui.draw(g)
	check("5 星 +40%" in g.hud.hint and "56000" in g.hud.hint,"city tooltip "+g.hud.hint)
	town.structures={"马厩":2,"粮仓":3}
	await ui.draw(g)
	check("98000" in g.hud.hint and "粮仓 +75%" in g.hud.hint,"granary tooltip "+g.hud.hint)
	g.mouse=Vector2(467,548)
	await ui.draw(g)
	check("马厩 +40%" in g.hud.hint,"stable tooltip "+g.hud.hint)
	g.city_id=port.p
	await ui.draw(g)
	check("港口中转仓" in g.hud.hint and "3000" in g.hud.hint,"port tooltip "+g.hud.hint)
	print("STORAGE checks=",checks," failed=",failed," sites=",sites)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
