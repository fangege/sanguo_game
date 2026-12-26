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
	var board=load("res://game/rankings.gd").new()
	var tasks=load("res://game/turns.gd").new()
	var s=g.sim
	var sites=0
	for year in ["190","196","228"]:
		g.begin("wei" if year=="228" else "ma",year)
		s=g.sim
		var e=s.economy
		var sums=board.totals(s)
		var civ={}
		var gates=[]
		for c in s.cities.values():
			var z=e.limits(c)
			if c.type!="gate":
				check(c.pop>0 and z.pop>0 and z.guard==floori(c.pop*.085),year+c.title+" civilian site")
				civ[c.side]=civ.get(c.side,0)+c.pop
				continue
			sites+=1
			gates.append(c)
			var tag=year+c.title
			var expected=int(s.cfg.garrison[c.id])
			if c.side!=s.player:
				var start=s.cfg.starts[c.side]
				for group in start.troops:
					if group.get("base",start.capital)==c.id:expected+=int(group.men*.24)
			check(c.pop==0 and z.pop==0 and z.guard==7000 and c.guard==expected,tag+" garrison")
			var b=e.ledger(s,c)
			check(b.mouths==0 and b.crop==0 and b.coin==0 and b.food==-ceili(c.guard*.05)-b.posted_food,tag+" ledger")
			check(s.freight.limits(s,c)==[3000,10000,15000,7000,40000] and c.grain==16000,tag+" depot")
			var before=c.wall
			var report=s.war.damage(s,c,{},true,5000)
			check(c.pop==0 and c.wall<before and not "人口" in report,tag+" battle")
			c.wall=before
			print("SITE ",tag," guard=",c.guard," cost=",-b.food," turns=",e.gate_turns(c,b))
		for k in sums:
			check(sums[k].pop==civ.get(k,0),year+k+" ranking")
		for day in 40:
			s.state.day+=1
			var books=e.close_books(s)
			for c in gates:
				var count=c.guard
				var food=c.grain
				e.collect(s,c,books[c.p])
				check(c.pop==0 and c.guard==count and c.grain==food and c.grain>0,year+c.title+" turn "+str(day+1))
	check(sites==18,"all gates")
	g.begin("wei","228")
	s=g.sim
	s.armies.clear()
	var gate=s.cities[s.by_id.hl]
	var e=s.economy
	check(gate.side==s.player,"friendly")
	gate.guard=0
	gate.grain=0
	s.corps.refresh(gate)
	check(e.ledger(s,gate).food==0 and not tasks.tasks(s).any(func(t):return t.p==gate.p and "粮" in t.body),"empty pass")
	gate.guard=1000
	gate.grain=10000
	s.corps.refresh(gate)
	var officer=gate.pool.pop_back()
	var id=s.spawn(gate.p,[officer],500,s.player,"普通步兵",200)
	var a=s.armies[id]
	a.station=a.p
	a.camp=true
	a.mix=[500,0,0,0,0,0,0]
	var b=e.ledger(s,gate)
	check(b.posted_food==50 and b.food==-100 and b.mouths==0 and s.war.consumption(s,gate)==100,"posted unit")
	var books=e.close_books(s)
	e.collect(s,gate,books[gate.p])
	s.feed_armies()
	check(gate.grain==9900 and a.grain==200 and gate.pop==0,"single debit")
	gate.guard=6800
	s.corps.refresh(gate)
	g.transfer.uid=id
	g.transfer.city=gate.p
	var plan=g.transfer.returns(s,0)
	check(plan.gain==0 and plan.retired==300 and "遣散" in g.transfer.summary(plan),"allocation preview")
	check(s.disband(id) and gate.pop==0 and gate.guard==7000 and "遣散 300" in s.note,"dismiss excess")
	gate.guard=6500
	s.corps.refresh(gate)
	var f=s.freight
	var t=f.dispatch(s,s.player,gate.p,-1,[0,0,0,500,0])
	check(t>0 and f.transfer(s,t,[0,0,0,500,0]) and gate.guard==6500 and gate.pop==0,"convoy")
	g.panel="城池"
	g.city_id=gate.p
	g.mouse=Vector2(896,547)
	await ui.draw(g)
	check("关隘固定" in g.hud.hint and "7000" in g.hud.hint,"capacity tooltip "+g.hud.hint)
	g.mouse=Vector2(270,222)
	await ui.draw(g)
	check("驻军" in g.hud.hint and not "人口" in g.hud.hint,"food tooltip "+g.hud.hint)
	print("GATE checks=",checks," failed=",failed," sites=",sites)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
