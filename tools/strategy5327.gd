extends SceneTree
var n=0
var failed=0
func expect(ok,label):
	n+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():go.call_deferred()
func go():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	for accept in [false,true]:
		g.begin("wei","228")
		var x="wu"
		var y=s.player
		s.peace.engage(s,x,y)
		s.economy.funds[x]=20000
		var money=s.economy.funds[y]
		var q=s.strategy.rest(s,"战争准备",8)
		q.enemy="shu"
		s.strategy.talk(s,x,q)
		var proposal=s.alliance.pending(s)
		expect(proposal.get("peace32",false) and proposal.side==x,"peace request")
		if not proposal:continue
		expect(s.save_game("user://offer.save") and s.load_game("user://offer.save"),"offer survives reload")
		expect(s.peace.fighting(s,x,y) and s.economy.funds[y]==money,"no automatic consent")
		g.diplomacy.open(g)
		await ui.draw(g)
		var key="接受盟约" if accept else "拒绝盟约"
		expect(g.hud.buttons.any(func(row):return row[1]==key),"visible choice")
		g.diplomacy.action(g,key)
		expect(not s.alliance.pending(s),"answered")
		expect(s.peace.remaining(s,x,y)==(10 if accept else 0),"term")
		expect(s.economy.funds[y]==money+(proposal.gift if accept else 0),"receipt")
		expect(s.economy.funds[x]+s.economy.funds[y]==20000+money,"gold conserved")
		expect(not s.strategy.ratify_peace(s,x,q.enemy,100),"cannot buy peace with neutral")
	g.begin("wu","228")
	var x="wei"
	var town=s.cities[s.by_id[s.cfg.starts[x].capital]]
	var q=s.strategy.rest(s,"战争准备",8)
	s.state.plans32={x:q}
	var z=s.economy.limits(town)
	town.guard=int(z.guard*.51)
	town.grain=10000
	q.jobs[town.p]="发展"
	expect(s.economy.city_focus(s,town)=="发展","rear development")
	q.jobs[town.p]="集结"
	expect(s.economy.city_focus(s,town)=="征兵","rally")
	town.pop=int(z.pop*.25)
	expect(s.economy.city_focus(s,town)=="发展","population protection")
	q.jobs[town.p]="急防"
	town.guard=0
	expect(s.economy.city_focus(s,town)=="征兵","emergency override")
	var owned=s.cities[s.home()]
	for mode in ["发展","均衡","征兵"]:
		owned.focus=mode
		expect(s.economy.city_focus(s,owned)==mode,"human control")
	var f=s.freight.supply.frontlines
	for v in [[3,2,3],[4,3,6],[8,5,10],[16,8,16],[26,12,24]]:
		s.strategy.sizes[x]=v[0]
		expect(f.limits32(s,x)==v.slice(1),"convoy caps")
	g.begin("liao","228")
	s.state.difficulty=3
	s.ai.configure(s,1,{},5327)
	var p=0
	for k in 6:
		s.daily()
		if s.state.get("record32",{}).get("waves",0)>0:break
	var seen={}
	for a in s.armies.values():
		if not a.has("op32"):continue
		expect(a.names.size() in [2,3] and s.capacity(a.names)>=a.men,"formation")
		expect(a.grain>0 and s.corps.total(a.mix)==a.men,"supply")
		expect(a.post32 not in seen.get(a.side,[]),"independent posts")
		if not seen.has(a.side):seen[a.side]=[]
		seen[a.side].append(a.post32)
		p=maxi(p,seen[a.side].size())
	expect(p>=3,"joint wave")
	var snap=s.state.plans32.duplicate(true)
	expect(s.save_game("user://op.save") and s.load_game("user://op.save") and s.state.plans32==snap,"persistent operations")
	var bad=s.state.duplicate(true)
	bad.plans32[x].target=-233
	expect(not s.strategy.valid(bad,s.cfg.starts),"invalid target")
	var convoy=s.state.convoys.size()
	s.freight.supply.plan(s)
	expect(convoy==s.state.convoys.size(),"no duplicate dispatch")
	s.reset("wei","228")
	s.economy.rules.ai.active=false
	s.daily()
	expect(not s.state.has("plans32") and not s.state.convoys,"disabled")
	s.economy.rules.ai.active=true
	g.queue_free()
	await process_frame
	print("STRATEGY checks=",n," failures=",failed," peak=",p)
	quit(int(failed>0))
