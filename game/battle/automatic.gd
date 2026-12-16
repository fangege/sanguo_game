extends RefCounted
const Protocol=preload("res://game/shared/contract.gd")

static func simulate(spec,rng):
	var d=spec.odds
	var own=d.own
	var other=d.other
	var chance=d.chance
	# Ticket zero belongs to the background simulation, never the player.
	var guaranteed=spec.ticket>0 and chance>=Protocol.WIN_THRESHOLD
	var win=false
	var lost=0
	var kill=0
	var rounds=[]
	if spec.groups.size()>2:
		win=rng.randi_range(1,100)<=chance or guaranteed
		lost=mini(own-1,roundi(own*(1.-chance*.01)*.52)) if win else own if spec.defending else ceili(own*.58)
		kill=other if win else mini(other-1,roundi(other*chance*.005))
	elif spec.siege:
		var attackers=other if spec.defending else own
		var guard=own if spec.defending else other
		for line in d.lines:
			if attackers<=0 or guard<=0:break
			var strike=line.attack*attackers
			chance=0 if attackers*10<line.men else clampi(roundi(100.*strike/maxf(1.,strike+line.defense)),1,99)
			var won=rng.randi_range(1,100)<=chance
			if guaranteed:won=not spec.defending
			var loss=mini(attackers-1,ceili(line.men*rng.randf_range(.15,.31))) if won else ceili(attackers*rng.randf_range(.4,.75))
			var harm=line.men if won else 0 if not chance else mini(line.men-1,ceili(attackers*rng.randf_range(.12,.26)*line.resist))
			loss=mini(attackers-int(won),ceili(loss*line.loss))
			rounds.append({lost=loss,kill=harm})
			attackers-=loss
			guard-=harm
			if not won:break
		win=guard>0 if spec.defending else guard==0
		lost=own-(guard if spec.defending else attackers)
		kill=other-(attackers if spec.defending else guard)
	elif spec.defending:
		win=guaranteed or own>=other
		lost=mini(own-1,ceili(other*.25)) if win else own
		kill=other if win else ceili(own*.35)
	else:
		win=other==0 or rng.randi_range(1,100)<=chance or guaranteed
		var bleed=rng.randf_range(.1,.26)+(.05 if d.ford else 0.)
		lost=mini(own-1,ceili(other*bleed)) if win else mini(own,ceili(own*rng.randf_range(.4,.78)))
		lost=mini(own-int(win),ceili(lost*d.left_loss))
		kill=other if win else mini(maxi(0,other-1),ceili(ceili(own*bleed)*d.right_loss))
	var out=Protocol.result(spec,"auto",win,lost,kill)
	out.rounds=rounds
	for group in spec.groups:
		var n=Protocol.total(group.mix)
		if group.slot<0:n-=lost if group.side==0 else kill
		else:n=roundi(n*(.84 if win==(group.side==0) else .57))
		out.survivors[group.slot]=Protocol.portion(group.mix,n)
	return out
