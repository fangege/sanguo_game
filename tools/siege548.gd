extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Formation=preload("res://game/battle/formation.gd")
const RTS=preload("res://game/battle/skirmish.gd")
const Auto=preload("res://game/battle/automatic.gd")
const MIXES={"重骑":[0,0,0,0,0,100,0],"轻骑":[0,0,0,0,100,0,0],"盾兵":[0,100,0,0,0,0,0],"枪兵":[0,0,100,0,0,0,0],"混编":[0,30,30,20,0,10,10]}
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var source=s.encounter.build(s,3)
	for name in MIXES:
		for n in [3500,5600,7000,10500]:
			var r=source.duplicate(true)
			r.groups[0].mix=MIXES[name].map(func(pct):return roundi(pct*n*.01))
			assert(Formation.Protocol.total(r.groups[0].mix)==n)
			for g in r.groups:g.power=1.
			var f=Formation.new(r)
			for i in 900:
				if f.winner>=0:break
				assert(f.act(f.choose()))
			assert(f.winner>=0)
			var b=Board.new(r)
			for j in 1600:
				if b.winner>=0:break
				b.brain.step(b)
			assert(b.winner>=0)
			var e=s.economy
			var atk=e.assault_weight(r.groups[0].mix,true)
			var defend=e.assault_weight(r.groups[1].mix,false)*3500*1.35
			var chance=e.odds(atk*n,defend,n,3500)
			r.odds={own=n,other=3500,chance=chance,lines=[{attack=atk,defense=defend,men=3500,loss=1.,resist=1.}]}
			var rng=RandomNumberGenerator.new()
			rng.seed=548
			var wins=0
			for i in 500:
				if Auto.simulate(r,rng).win:wins+=1
			print("B ",name," ",n," ",f.winner," ",f.round_no," ",f.total(0)," ",f.wall," ",b.winner," ",b.turn," ",b.army.total(0)," ",b.forts[b.city]," ",chance," ",wins)
			if n<=7000:
				var rt=RTS.new()
				seed(548)
				rt.setup(r)
				rt.command(rt.own(),"attack",rt.post)
				for i in 7201:
					if rt.result:break
					rt.step(1./30.)
				assert(rt.result)
				print("RT ",name," ",n," ",rt.breached," ",rt.result.win," ",rt.result.seconds," ",rt.result.lost)
	for level in range(1,6):
		for name in MIXES:
			var r=source.duplicate(true)
			r.city_level=level
			r.gate_hp=550+9*s.war.WALL[level-1]
			var defense=level*700
			r.groups[0].mix=MIXES[name].map(func(v):return v*defense*2/100)
			r.groups[1].mix=Formation.Protocol.portion(r.groups[1].mix,defense)
			for group in r.groups:group.power=1.
			var b=Board.new(r)
			for j in 1600:
				if b.winner>=0:break
				b.brain.step(b)
			assert(b.winner>=0)
			print("LEVEL ",level," ",name," ",b.winner," ",b.turn," ",b.forts[b.city]," ",b.reason)
	print("PASS siege548")
	quit()
