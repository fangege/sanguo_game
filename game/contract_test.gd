extends RefCounted
const Arena=preload("res://game/battle/skirmish.gd")
const Auto=preload("res://game/battle/automatic.gd")
const Protocol=preload("res://game/shared/contract.gd")

func check(g):
	var s=g.sim
	var outcomes=[]
	for mode in ["rts","fixture"]:
		g.begin("shu")
		s.rng.seed=436
		var base=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		var who=base.pool.slice(0,1)
		base.pool.erase(who[0])
		var uid=s.spawn(base.p,who,160,"wei","普通步兵",200)
		var a=s.armies[0]
		s.contact(a,base.p,uid)
		s.event.aids=[]
		var n=a.names[0]
		var before=[a.men,s.heroes[n].xp,s.heroes[n].level]
		var spec=s.encounter.build(s)
		var rng=RandomNumberGenerator.new()
		rng.seed=123
		var proposal=Auto.simulate(spec,rng)
		assert(Protocol.valid(spec,proposal))
		var m=Arena.new()
		m.setup(spec)
		spec.groups[0].mix[0]+=999
		spec.heroes[n].xp+=99
		assert(m.spec.groups[0].mix!=spec.groups[0].mix and s.heroes[n].xp==before[1])
		m.finish(true)
		assert(Protocol.valid(m.spec,m.result))
		var trial=s.encounter.build(s,true)
		var bad=m.result.duplicate(true)
		bad.ticket=trial.ticket
		assert(not s.encounter.accept(s,bad))
		bad=m.result.duplicate(true)
		bad.survivors[-1][0]+=1
		assert(not s.encounter.accept(s,bad))
		bad=m.result.duplicate(true)
		bad.officers["未知"]={earned=1}
		assert(not s.encounter.accept(s,bad))
		var renewed=s.encounter.build(s)
		assert(not s.encounter.accept(s,m.result))
		assert(before==[a.men,s.heroes[n].xp,s.heroes[n].level])
		var answer=m.result.duplicate(true)
		answer.mode=mode
		answer.ticket=renewed.ticket
		answer.officers[n].earned=7
		assert(s.encounter.accept(s,answer))
		assert(s.event.kind=="战报" and not s.armies.has(uid))
		assert(not s.encounter.accept(s,answer))
		outcomes.append([a.men,a.mix,s.heroes[n].xp,s.heroes[n].level,s.event.win,s.event.lost,s.event.kill])
	assert(outcomes[0]==outcomes[1])
	print("PASS contract isolated request, auto and RTS, validation, stale and duplicate results, equivalent settlements")
