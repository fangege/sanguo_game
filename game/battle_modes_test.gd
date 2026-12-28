extends "res://game/controls_test.gd"

func check(g):
	var s=g.sim
	g.begin("wei","228")
	g.panel="选国"
	assert(g.battles.factories.keys()==["hex","rts"])
	assert(not g.battles.open(g,"formation",1))
	key(g,KEY_F4)
	assert(not g.rts)
	await draw(g)
	hit_button(g,"展开/演武")
	await draw(g)
	assert(g.hud.buttons[0][1]=="六角演武" and g.hud.buttons.size()==6)
	hit_button(g,"六角演武")
	assert(g.battles.active_mode=="hex" and g.rts.trial)
	g.rts.command("退出")
	for k in [KEY_F3,KEY_F5,KEY_F6,KEY_F7,KEY_F8]:
		key(g,k)
		assert(g.battles.active_mode==("hex" if k==KEY_F3 else "rts") and g.rts.trial)
		await draw(g)
		if k==KEY_F3:g.rts.command("退出")
		else:g.rts.close()
		assert(not g.rts and not s.event)
	print("PASS practice menu, F3, retired F4, RTS F5-F8")
	for choice in ["六角战场","手动战斗","自动战斗","撤退"]:
		g.begin("shu")
		s.rng.seed=436
		var base=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		var uid=s.spawn(base.p,[base.pool.pop_front()],160,"wei","普通步兵",200)
		s.contact(s.armies[0],base.p,uid)
		s.event.aids=[]
		await draw(g)
		var row=g.hud.buttons.filter(func(b):return b[1] in ["六角战场","手动战斗","自动战斗","撤退","军阵回合"])
		assert(row.map(func(b):return b[1])==["六角战场","手动战斗","自动战斗","撤退"])
		assert(row[0][0].size.y>row[1][0].size.y)
		for i in 3:assert(row[i][0].end.y<row[i+1][0].position.y)
		hit_button(g,choice)
		var answer={}
		if choice=="六角战场":
			assert(g.battles.active_mode=="hex" and not g.rts.trial)
			var b=g.rts.b
			for step in 2000:
				if b.winner>=0:break
				b.brain.step(b)
			assert(b.winner>=0)
			answer=b.result()
			var stale=answer.duplicate(true)
			stale.mode="formation"
			assert(not s.encounter.accept(s,stale))
			g.rts.command("完成")
		elif choice=="手动战斗":
			assert(g.battles.active_mode=="rts" and not g.rts.trial)
			g.rts.model.finish(true)
			answer=g.rts.model.result.duplicate(true)
			g.rts.close()
		assert(not g.rts and not g.battles.active_mode)
		if choice!="撤退":assert(s.event.kind=="战报")
		else:assert(s.event.get("kind")!="提示")
		if answer:assert(not s.encounter.accept(s,answer))
		print("PASS campaign ",choice)
	g.begin("wei","228")
	var c=s.cities[s.home()]
	var invader=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var outside=s.links[c.p].filter(func(q):return s.war.land_edge(s,q,c.p) and q not in s.cities)[0]
	var army=s.armies[s.spawn(outside,[invader.pool.pop_back()],4000,invader.side,"普通步兵",9000)]
	c.guard=4000
	s.corps.sync(c)
	s.war.start(s,army,c)
	for by_key in [false,true]:
		s.war.sortie(s,c)
		await draw(g)
		assert(s.war.can_cancel_sortie(s))
		if by_key:key(g,KEY_ESCAPE)
		else:hit_button(g,"取消出击")
		assert(not s.event and c.guard==4000 and c.get("sortie_day",-1)!=s.state.day)
	print("PASS cancel sortie button and Esc")
