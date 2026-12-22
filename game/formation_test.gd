extends "res://game/controls_test.gd"
const EngineRules=preload("res://game/battle/formation.gd")
const Contract=preload("res://game/shared/contract.gd")
func check(g):
	var s=g.sim
	for skin in ["ink","dark","pixel","hero","classic"]:
		g.styles.apply(skin,false)
		g.panel="选国"
		key(g,KEY_F4)
		await draw(g)
		assert(g.rts and g.hud.buttons.any(func(b):return b[1]=="演/2"))
		g.rts.command("退出")
	g.panel="选国"
	g.era_pick=""
	await draw(g)
	click(g,Vector2(350,753))
	await draw(g)
	click(g,Vector2(350,466))
	assert(g.rts and g.rts.trial)
	var ui=g.rts
	for i in 4:
		await draw(g)
		click(g,Vector2(69+i*111,766))
		await draw(g)
		assert(ui.model.spec.siege==(i>=2) and ui.model.attacker==int(i==3))
		var m=ui.model
		var moves=0
		while not ui.ready() and moves<20:
			ui.advance(1.,Vector2.ZERO)
			moves+=1
		assert(ui.ready())
		if not m.targets(m.queue[0]):
			ui.advance(1.,Vector2.ZERO)
		for j in 15:
			if j==14 and not m.wall:continue
			var pt=ui.point(j)
			assert(pt.x>=118 and pt.x<=1322 and pt.y>=196 and pt.y<=590)
			ui.pointer=pt
			# AI initiative can eliminate the militia before player input.
			assert(ui.pick()==(j if j==14 or m.count[j]>0 else -1))
		if i==0:
			var id=m.queue[0]
			var t=m.targets(id)[0]
			var before=m.count.duplicate()
			click(g,ui.point(t))
			assert(ui.inspect==t and m.queue[0]==id and before==m.count)
			click(g,ui.point(id),MOUSE_BUTTON_RIGHT)
			assert(m.queue[0]==id)
			click(g,ui.point(t),MOUSE_BUTTON_RIGHT)
			assert(m.count[t]<before[t])
		elif i==1:
			var id=m.queue[0]
			key(g,KEY_SPACE)
			assert(id in m.guard)
		ui.command("托管")
		for j in 1000:
			ui.advance(.5,Vector2.ZERO)
			if m.winner>=0:break
		assert(m.winner>=0)
		await draw(g)
	key(g,KEY_ESCAPE)
	assert(not g.rts and g.panel=="选国")
	key(g,KEY_F4)
	assert(g.rts and g.rts.trial)
	g.rts.command("退出")
	g.begin("shu")
	var base=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var who=base.pool.slice(0,1)
	base.pool.erase(who[0])
	var uid=s.spawn(base.p,who,160,"wei","普通步兵",200)
	s.contact(s.armies[0],base.p,uid)
	s.event.aids=[]
	await draw(g)
	click(g,Vector2(330,582))
	assert(g.rts and not g.rts.trial)
	ui=g.rts
	ui.command("托管")
	for i in 1000:
		ui.advance(1.,Vector2.ZERO)
		if ui.model.winner>=0:break
	var r=ui.model.result()
	assert(Contract.valid(s.encounter.pending,r))
	ui.command("完成")
	assert(s.event.kind=="战报" and not s.encounter.accept(s,r))
	print("PASS formation trials, input, projection, autoplay, campaign and one settlement")
	for defend in [false,true]:
		g.begin("wei","228")
		var city=s.cities[s.home() if defend else s.by_id[s.cfg.starts.shu.capital]]
		var pop=city.pop
		if defend:
			var enemy=s.cities[s.by_id[s.cfg.starts.shu.capital]]
			var officer=enemy.pool.pop_front()
			var army=s.spawn(enemy.p,[officer],1600,"shu","普通步兵",4000)
			assert(s.regent.offer(s,s.armies[army],city.p))
		else:
			s.contact(s.armies[0],city.p,-1,true)
		var request=s.encounter.build(s)
		assert(request.siege and request.defending==defend)
		var battle=EngineRules.new(request)
		while battle.winner<0:battle.act(battle.choose())
		var answer=battle.result()
		assert(s.encounter.accept(s,answer))
		assert(s.event.kind=="战报" and s.event.win==answer.win and city.pop<=pop)
		assert(not s.encounter.accept(s,answer))
	print("PASS formation city assault and defense settlement")
