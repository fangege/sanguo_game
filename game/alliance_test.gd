extends "res://game/controls_test.gd"

func check(g):
	var s=g.sim
	var al=s.alliance
	g.begin("wei","228")
	s.state.renewal_seed=3
	for i in 3:s.daily()
	assert(al.linked(s,"shu","wu") and al.linked(s,"wu","shu"))
	assert(al.remaining(s,"shu")==10)
	s.state.day+=10
	al.daily(s)
	assert(al.remaining(s,"shu")==10)
	al.eliminate(s,"wu")
	assert(not al.partner(s,"shu"))
	g.begin("dong","190")
	for i in 3:s.daily()
	assert(al.pending(s) and not al.pending(s).renew)
	g.diplomacy.open(g)
	await draw(g)
	g.action("拒绝盟约")
	assert(not al.partner(s,"dong"))
	g.begin("shu","228")
	s.state.renewal_seed=3
	var ai=s.economy.rules.ai
	var active=ai.active
	ai.active=false
	s.peace.record(s,"shu","wei",{win=true,lost=400,kill=800})
	s.peace.record(s,"wu","wei",{win=false,lost=200,kill=100})
	var before=s.economy.funds.shu
	var other=s.economy.funds.wu
	g.action("外交")
	g.action("议和/wu")
	g.action("赠金/500")
	await draw(g)
	click(g,Vector2(810,565))
	assert(al.linked(s,"shu","wu") and al.remaining(s,"shu")==10)
	assert(s.economy.funds.shu==before-500 and s.economy.funds.wu==other+500)
	g.action("提出结盟")
	assert(s.economy.funds.shu==before-500)
	g.action("关闭")
	assert(al.blocked(s,"shu","wei"))
	var p=s.by_id[s.cfg.starts.wu.capital]
	var a=s.armies[0]
	assert(not s.command(a,p) and not s.hostile(p))
	a.path=[p,s.home()]
	assert(not s.barred(a,p))
	s.stop(a)
	s.state.fronts.erase(s.peace.key("shu","wei"))
	assert(s.peace.fighting(s,"shu","wei"))
	assert(s.peace.restriction(s,"wei",-100)=="盟友战果不能用于索款")
	var c=s.cities[p]
	var enemy=s.by_id[s.cfg.starts.wei.capital]
	a.p=s.links[enemy].filter(func(i):return s.legal(i) and i not in s.cities)[0]
	a.pos=s.point(a.p)
	var uid=s.spawn(a.p,[c.pool.pop_back()],700,"wu","普通步兵",200)
	s.cities[enemy].guard=2000
	s.contact(a,enemy)
	assert(a.has("block") and not s.event)
	a.elapsed=a.need
	s.war.launch(s,a)
	assert(s.event.kind=="提示")
	s.muster.scan(s,s.event)
	assert(s.event.aids.any(func(r):return r.allied and r.on and r.key==uid))
	s.event={}
	# A real siege created a direct war. Simulate a signed bilateral truce.
	assert(s.state.fronts.erase(s.peace.key("shu","wei")))
	s.state.truces={s.peace.key("shu","wei"):s.state.day+1}
	assert(not s.peace.fighting(s,"shu","wei") and s.peace.fighting(s,"wu","wei"))
	s.daily()
	assert(s.peace.fighting(s,"shu","wei"))
	var file="user://alliance19.test"
	assert(s.save_game(file) and s.load_game(file) and al.remaining(s,"shu")==9)
	for i in 9:s.daily()
	assert(al.pending(s).renew)
	assert(s.save_game(file) and s.load_game(file) and al.pending(s).renew)
	DirAccess.remove_absolute(file)
	g.diplomacy.open(g)
	await draw(g)
	g.action("接受盟约")
	assert(al.remaining(s,"shu")==10 and not al.pending(s))
	for i in 10:s.daily()
	g.diplomacy.open(g)
	g.action("拒绝盟约")
	assert(not al.partner(s,"shu") and not s.peace.fighting(s,"shu","wu"))
	ai.active=active
	g.begin("wei")
	print("PASS alliances AI pairing, offers, payment, shared fronts, truce priority, aid, save and renewal")
