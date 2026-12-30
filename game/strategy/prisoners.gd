extends RefCounted
const Protocol=preload("res://game/shared/contract.gd")
const ZERO=[0,0,0,0,0,0,0]

# Only actual battle casualties enter the ratio. Captivity itself is not a casualty.
static func rate(loss,enemy_loss):
	if loss<=0:return 0.0
	return clampf(.40*loss/(loss+maxi(0,enemy_loss)),.10,.40)

static func saved(loss,fraction):
	return mini(loss,maxi(ceili(.10*loss),roundi(loss*fraction)))

static func summarize(mix,living,winner_loss):
	var initial=Protocol.total(mix)
	if not initial:return {}
	var alive=Protocol.total(living)
	var loss=initial-alive
	var fraction=rate(loss,winner_loss)
	# Round the combined battle once, never separately for each arm or reinforcement.
	var wounded=saved(loss,fraction)
	var winner_rate=rate(winner_loss,loss)
	var recovered=saved(winner_loss,winner_rate)
	var casualties=ZERO.duplicate()
	for i in 7:casualties[i]=mix[i]-living[i]
	var wounded_mix=Protocol.portion(casualties,wounded)
	var stock=living.duplicate()
	for i in 7:stock[i]+=wounded_mix[i]
	return {alive=alive,wounded=wounded,dead=loss-wounded,loss=loss,winner_loss=winner_loss,
		winner_rate=winner_rate,recovered=recovered,main_recovered=recovered,winner_dead=winner_loss-recovered,
		rate=fraction,total=alive+wounded,mix=stock,alive_mix=living.duplicate(),wounded_mix=wounded_mix}

# Roll-only AI battles have no individual survivor manifest.
static func duel(mix,loss,winner_loss):
	return summarize(mix,Protocol.portion(mix,Protocol.total(mix)-loss),winner_loss)

# Process only a validated, private copy. Existing hex capitulations have
# already moved living troops out of the survivors vector.
static func settle(spec,r):
	if r.withdraw or r.has("prisoners"):return
	var side=int(r.win)
	var winner_loss=0
	var mix=ZERO.duplicate()
	var alive=ZERO.duplicate()
	for g in spec.groups:
		var left=r.survivors[g.slot]
		if g.side!=side:
			winner_loss+=Protocol.total(g.mix)-Protocol.total(left)
			continue
		var live=r.get("captured",{}).get(g.slot,left)
		for j in 7:
			mix[j]+=g.mix[j]
			alive[j]+=live[j]
		if g.slot<0:
			if r.win:r.kill=Protocol.total(g.mix)
			else:r.lost=Protocol.total(g.mix)
		left.fill(0)
	var row=summarize(mix,alive,winner_loss)
	if row:
		# Freeze both gross losses first. Return each survivor to their original
		# formation and troop type before any captured soldiers fill the ranks.
		var remaining=row.recovered
		var losses=winner_loss
		for g in spec.groups:
			if g.side==side:continue
			var left=r.survivors[g.slot]
			var fallen=ZERO.duplicate()
			for j in 7:fallen[j]=g.mix[j]-left[j]
			var count=Protocol.total(fallen)
			var n=roundi(float(count)*remaining/maxi(1,losses))
			losses-=count
			remaining-=n
			var healed=Protocol.portion(fallen,n)
			for j in 7:left[j]+=healed[j]
			if g.slot<0:
				row.main_recovered=n
				if r.win:r.lost-=n
				else:r.kill-=n
		if r.has("routed"):
			row.loser_routed=r.routed[side]
			row.winner_routed=r.routed[1-side]
		r.prisoners=row
		r.captured_total=row.total
