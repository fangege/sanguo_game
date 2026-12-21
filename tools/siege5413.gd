extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const Board=preload("res://game/hex/board.gd")
const Auto=preload("res://game/battle/automatic.gd")

func fixture(home=false):
	var s=Campaign.new()
	s.reset("wei","228")
	var enemy=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var c=s.cities[s.home()] if home else enemy
	var p=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
	var a=s.armies[0]
	if home:a=s.armies[s.spawn(p,[enemy.pool.pop_back()],4000,enemy.side,"普通步兵",50000)]
	a.p=p
	a.pos=s.point(p)
	a.men=4000
	a.mix=[4000,0,0,0,0,0,0]
	a.grain=50000
	c.guard=1500
	s.corps.sync(c)
	s.economy.grain[c.side]=200000
	s.war.start(s,a,c)
	assert(s.war.current(s,c)==a and s.economy.grain[c.side]+c.siege_food==200000)
	return [s,a,c]

func _initialize():
	call_deferred("run")

func run():
	var f=fixture()
	var s=f[0]
	var a=f[1]
	var c=f[2]
	var w=s.war
	var start=c.siege_food
	var cost=w.consumption(s,c)
	assert(s.economy.ledger(s,c).food==0)
	for i in a.need+1:
		s.state.day+=1
		s.recruits.refresh(s)
		s.feed_armies()
		w.tick(s)
	assert(not s.event and a.elapsed>a.need and c.siege_food==start-cost*a.elapsed)
	var remain=c.siege_food
	var spent=start-remain
	w.cancel(s,a)
	assert(not w.current(s,c) and s.economy.grain[c.side]==200000-spent)
	var b=s.armies[1]
	b.p=a.p
	b.pos=a.pos
	b.men=4000
	b.grain=50000
	b.mix=a.mix.duplicate()
	w.start(s,b,c)
	assert(c.siege_food==remain and b.elapsed==0 and not a.has("block"))
	w.launch(s,b)
	assert(not s.event)
	assert(s.save_game("user://wheel.test") and s.load_game("user://wheel.test"))
	c=s.cities[c.p]
	b=s.armies[b.id]
	assert(c.siege_food==remain and w.current(s,c)==b)
	for i in 20:
		s.state.day+=1
		s.recruits.refresh(s)
		s.feed_armies()
		w.tick(s)
		if s.event:break
	assert(s.event.sortie and s.event.starved and c.siege_food==0)
	print("PASS rotation ",spent," + ",remain)
	for home in [true,false]:
		for mode in ["attack","defense","both","voluntary"]:
			f=fixture(home)
			s=f[0]
			a=f[1]
			c=f[2]
			w=s.war
			if mode in ["attack","both"]:
				a.elapsed=a.need-1
				a.grain=s.economy.ration(a,s)
			if mode in ["defense","both"]:c.siege_food=w.consumption(s,c)
			if mode=="voluntary":w.sortie(s,c)
			else:
				s.feed_armies()
				w.tick(s)
			var pop=c.pop
			assert(s.event.kind=="提示")
			var request=s.encounter.build(s)
			assert(request.siege==(mode=="attack"))
			if request.siege:
				assert(s.event.forced_assault and request.defending==home)
			else:
				assert(s.event.sortie and s.event.starved==(mode!="voluntary"))
				assert(request.defending!=home and not request.wall)
				assert(not s.encounter.settlement.escape_plan(s))
				var board=Board.new(request)
				assert(board.forts.is_empty())
			var result=Auto.simulate(request,s.rng)
			assert(s.encounter.accept(s,result) and not s.encounter.accept(s,result))
			assert(s.event.kind=="战报")
			if mode!="attack":assert(c.pop==pop)
			print("PASS ",home," ",mode)
	print("PASS siege5413")
	quit()
