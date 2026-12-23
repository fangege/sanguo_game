extends "res://game/controls_test.gd"

func check(g):
	g.begin("wu")
	var s=g.sim
	gather(s)
	var t=g.transfer
	var c=s.cities[s.home()]
	var a=s.armies[0]
	var z=s.economy.limits(c)
	var pool=c.pool.duplicate()
	var names=a.names.duplicate()
	var gold=s.economy.funds[c.side]
	var men=a.men
	var food=a.grain
	var gear=c.gear[a.kind]
	var total_men=men+c.guard
	var total_food=food+s.economy.grain[c.side]
	assert(not t.allowed(s,0))
	g.action("入城")
	s.spend(a)
	await draw(g)
	hit_button(g,"调配/0")
	await draw(g)
	assert(g.panel=="驻城调配" and g.draft==names)
	click(g,Vector2(431,505))
	click(g,Vector2(630,547))
	await draw(g)
	assert(t.soldiers==men-100 and t.food==food-100)
	assert(a.men==men and a.grain==food)
	key(g,KEY_ESCAPE)
	assert(not g.panel and a.men==men and a.grain==food)
	key(g,KEY_Z)
	await draw(g)
	click(g,Vector2(1130,251))
	await draw(g)
	assert(g.panel=="驻城调配")
	click(g,Vector2(431,505))
	click(g,Vector2(630,547))
	await draw(g)
	click(g,Vector2(1133,656))
	await draw(g)
	assert(g.panel=="部队列表" and a.men==men-100 and a.grain==food-100)
	assert(c.guard+a.men==total_men and s.economy.grain[c.side]+a.grain==total_food and c.gear[a.kind]==gear+100)
	click(g,Vector2(1130,251))
	await draw(g)
	click(g,Vector2(1210,505))
	click(g,Vector2(1011,547))
	await draw(g)
	click(g,Vector2(1133,656))
	assert(a.men==men and a.grain==food and s.economy.funds[c.side]==gold and c.gear[a.kind]==gear)
	t.begin(g,0)
	await draw(g)
	click(g,Vector2(580,343))
	assert(g.draft.size()==2)
	await draw(g)
	click(g,Vector2(580,440))
	await draw(g)
	assert(g.draft.size()==3 and g.draft[2]==pool[1])
	click(g,Vector2(867,652))
	await draw(g)
	assert(g.page==1)
	g.action("拨/兵/-1000")
	assert(t.commit(s,g.draft))
	t.leave(g)
	assert(a.names[2]==pool[1] and names[2] in c.pool and not pool[1] in c.pool and s.points(a)==63)
	assert(c.guard+a.men==total_men and s.economy.grain[c.side]+a.grain==total_food)
	t.begin(g,0)
	c.guard=z.guard
	s.economy.grain[c.side]=10000
	assert(t.bounds(s,g.draft,true)[0]==0 and t.bounds(s,g.draft,false)[0]==0)
	var preview=s.disband_plan(c,a)
	assert(preview.retired>0 and preview.kept+preview.retired==a.men)
	assert(c.guard+preview.kept<=s.corps.total(s.corps.limits_at(c.id,c.pop+preview.gain)))
	t.soldiers-=1
	assert(t.returns(s,t.soldiers).retired==1 and not t.issue(s,g.draft) and c.guard==z.guard)
	t.soldiers=a.men
	t.food=-1
	assert(not t.commit(s,g.draft) and s.economy.grain[c.side]==10000)
	t.food=a.grain
	assert(not t.commit(s,[]) and not t.commit(s,[a.names[0],a.names[0]]))
	c.guard-=17
	s.economy.grain[c.side]-=23
	var before_pop=c.pop
	g.action("拨/兵/-100")
	g.action("拨/粮/-100")
	assert(t.commit(s,g.draft) and s.economy.grain[c.side]==10077 and c.guard==z.guard)
	assert(c.pop==mini(before_pop+83,z.pop) and s.corps.total(c.mix)==c.guard)
	t.leave(g)
	t.begin(g,0)
	t.soldiers=s.capacity(g.draft)+1
	assert(not t.commit(s,g.draft))
	t.soldiers=a.men
	c.leaders=[c.gov]
	var gov=c.gov
	g.draft[2]=gov
	s.heroes[gov].march_day=s.state.day
	s.heroes[gov].mp=19
	assert(t.commit(s,g.draft))
	assert(c.gov!=gov and gov not in c.leaders and s.points(a)==19)
	t.leave(g)
	var old=s.save_path
	s.save_path="user://transfer3165.test"
	assert(s.save_game() and s.load_game())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	s.save_path=old
	assert(s.armies[0].names==a.names and s.points(s.armies[0])==19 and s.stationed(s.armies[0]))
	print("PASS transfers dual entry, both directions, cancellation, limits, equipment, officers, action points and save")
	g.begin("wei")
