extends SceneTree
# No rule changes. The stock brain reads spec.difficulty at the start of every step.
const Board=preload("res://game/hex/board.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var samples=FileAccess.open(args[0],FileAccess.READ).get_var()
	var cases=FileAccess.open(args[1],FileAccess.READ)
	var out=FileAccess.open(args[2],FileAccess.WRITE)
	while cases.get_position()<cases.get_length():
		var line=cases.get_line()
		if line.is_empty():continue
		var fields=line.split(",")
		var side=int(fields[1])
		var mult=float(fields[2])
		var req=samples[side].duplicate(true)
		req.city_level=int(fields[3])
		req.gate_hp=float(fields[4])
		if int(fields[5])>=0:
			req.ground=int(fields[5])
			req.ground_seed=int(fields[6])
		var tiers=[int(fields[8]),int(fields[9])]
		for group in req.groups:
			if group.side==side:
				for k in 7:group.mix[k]=roundi(group.mix[k]*mult)
		var b=Board.new(req)
		b.arts.rng.seed=int(fields[7])
		var initial=b.arts.rng.state
		var breach=0
		var enter=0
		var steps=0
		var start=Time.get_ticks_msec()
		while b.winner<0 and steps<2000:
			var diff=tiers[int(b.phase!=side)]
			b.spec.difficulty=diff
			if b.brain.level(b)!=diff or b.army.attacker!=side:
				quit(3)
				return
			b.brain.step(b)
			steps+=1
			if not breach and b.breached():breach=b.turn
			if breach and not enter:
				for u in b.units.values():
					if u.s==side and u.k<7 and b.column(u.p)>b.WALL_X:enter=b.turn
		if b.winner<0 or not b.army.Protocol.valid(req,b.result()):
			push_error("Unsettled "+line)
			quit(2)
			return
		var result=[int(b.winner==side),b.turn,breach,enter,b.army.total(side),b.army.total(1-side),steps,int(b.arts.rng.state!=initial),b.reason,Time.get_ticks_msec()-start]
		out.store_line(line+","+",".join(result.map(func(v):return str(v))))
		out.flush()
	out.close()
	quit()
