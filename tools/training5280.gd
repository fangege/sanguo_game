extends SceneTree
var checks=0
var failures=0
var g
var controls
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func press(key):
	await controls.draw(g)
	for btn in g.hud.buttons:
		if btn[1]==key:
			controls.click(g,btn[0].get_center())
			return
	check(false,"button "+key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	controls=load("res://game/controls_test.gd").new()
	var s=g.sim
	var lib=s.corps
	var d=lib.Drill
	var c=s.cities[s.home()]
	var e=s.economy
	for town in s.cities.values():
		check(town.mix[0]==town.guard and lib.total(town.mix)==town.guard,"initial militia")
	c.structures={"校场":1,"马厩":1,"器械坊":1}
	c.material=[2000,3000,4000]
	c.guard=3500
	lib.sync(c)
	c.grain=15000
	e.funds[s.player]=50000
	var pop=c.pop
	g.open_city(c.p)
	await press("预备兵")
	check(g.layout.mode=="预备兵","open stock")
	await press("训/1/100")
	await press("训/2/100")
	await press("训/3/100")
	await press("训/4/100")
	await press("训/5/100")
	await press("训/6/100")
	check(g.layout.pending==[0,100,100,100,100,100,100],"batch preview")
	check(c.mix==[3500,0,0,0,0,0,0] and c.material==[2000,3000,4000] and e.funds[s.player]==50000,"no deposit")
	var day=s.state.day
	await press("确认转兵")
	check(c.mix==[2900,100,100,100,100,100,100] and not lib.total(g.layout.pending),"instant conversion")
	check(e.funds[s.player]==49440 and c.material==[1800,2750,3530],"exact cost")
	check(c.pop==pop and c.guard==3500 and s.state.day==day,"conservation")
	await press("返回")
	check(s.save_game() and s.load_game(),"roundtrip")
	c=s.cities[s.home()]
	check(not lib.total(c.training.queue) and c.mix[6]==100,"no outstanding payments")
	d.tick(s)
	check(c.mix==[2900,100,100,100,100,100,100] and e.funds[s.player]==49440,"no auto conversion")
	var old=c.material.duplicate()
	var start=c.mix.duplicate()
	var name=c.pool[0]
	var uid=s.dispatch(c,[name],100,"普通步兵",[0,0,0,0,0,0,100])
	check(uid>=0,"all engines")
	if uid<0:quit(1);return
	var a=s.armies[uid]
	check(a.mix[6]==100 and c.mix[6]==0 and c.material==old and e.funds[s.player]==49440,"no second charge")
	a.station=a.p
	g.transfer.begin(g,uid)
	await press("分兵")
	check(g.layout.mode=="分兵","transfer")
	await controls.draw(g)
	controls.click(g,Vector2(977,264+49))
	check(g.layout.mix[1]==100,"slider")
	await press("分/6/-100")
	await press("应用")
	# Shield infantry have a smaller six-month baggage limit than engines.
	g.transfer.food=mini(g.transfer.food,g.transfer.bounds(s,[name],false)[1])
	check(g.transfer.commit(s,[name]),"commit")
	check(a.mix[1]==100 and c.mix[6]==100 and c.mix[1]==0,"swap")
	check(s.disband(uid) and c.mix==start and c.material==old,"disband")
	var id=s.freight.dispatch(s,s.player,c.p,-1,[0,0,0,500,0])
	var t=s.freight.find(s,id)
	check(id>=0 and lib.add(c.mix,t.troops)==start,"mixed freight")
	check(s.freight.transfer(s,id,[0,0,0,177,0]) and lib.add(c.mix,t.troops)==start,"partial unload")
	check(s.freight.transfer(s,id,[0,0,0,323,0]) and not s.freight.find(s,id) and c.mix==start,"full unload")
	check(s.freight.dispatch(s,s.player,c.p,-1,[0,0,0,500,0],true,-1,1)<0,"oversell")
	check(not d.convert(s,c,[0,100,0,0,0,0,0],true).reason and c.material[1]==old[1]+50 and c.mix[1]==0,"retire")
	c.material[1]=0
	var order=[0,1300,0,0,0,0,0]
	check(d.convert(s,c,order).reason!="" and not c.mix[1],"no iron")
	c.material[1]=5000
	check(d.convert(s,c,order).reason=="","full batch")
	check(c.mix[1]+c.mix[2]+c.mix[3]==1500,"shared ceiling")
	c.structures.erase("校场")
	var prev=c.mix.duplicate()
	d.tick(s)
	check(prev==c.mix,"demolition")
	id=s.freight.dispatch(s,s.player,c.p,-1,[0,0,0,500,0],true,-1,1)
	check(id>=0 and s.freight.find(s,id).troops==[0,500,0,0,0,0,0],"single branch freight")
	var b=load("res://game/hex/board.gd").new(s.encounter.build(s,3))
	var hero=b.units[17]
	check(hero.title=="诸葛亮","adviser")
	for k in [3,6,4,5]:
		var troop=b.units[k]
		hero.p=troop.p
		b.bind_at(hero)
		var direct=b.Lead.bonus(hero.lead,true,0)
		var bonus=Vector2(40,25) if k in [3,6] else Vector2.ZERO
		check(b.orders_bonus(troop).is_equal_approx(direct+bonus),"specialty "+str(k))
		hero.p=b.at(0,0)
		var neighbor=b.commander(troop)
		var nearby=b.Lead.bonus(neighbor.lead,false) if neighbor else Vector2.ZERO
		check(not b.bound_grade(troop) and b.orders_bonus(troop).is_equal_approx(nearby),"unbound")
	print("TRAINING checks=",checks," failed=",failures)
	g.queue_free()
	await create_timer(.5).timeout
	quit(1 if failures else 0)
