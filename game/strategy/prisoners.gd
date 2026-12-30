extends RefCounted
const Protocol=preload("res://game/shared/contract.gd")
const ZERO=[0,0,0,0,0,0,0]

# Only actual battle casualties enter the ratio. Captivity itself is not a casualty.
static func rate(loss,enemy_loss):
	if loss<=0:return 0.0
	return clampf(.40*loss/(loss+maxi(0,enemy_loss)),.10,.40)

static func summarize(mix,living,winner_loss):
	var initial=Protocol.total(mix)
	if not initial:return {}
	var alive=Protocol.total(living)
	var loss=initial-alive
	var fraction=rate(loss,winner_loss)
	# Round the combined battle once, never separately for each arm or reinforcement.
	var wounded=mini(loss,maxi(ceili(.10*loss),roundi(loss*fraction)))
	var casualties=ZERO.duplicate()
	for i in 7:casualties[i]=mix[i]-living[i]
	var wounded_mix=Protocol.portion(casualties,wounded)
	var stock=living.duplicate()
	for i in 7:stock[i]+=wounded_mix[i]
	return {alive=alive,wounded=wounded,dead=loss-wounded,loss=loss,winner_loss=winner_loss,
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
		r.prisoners=row
		r.captured_total=row.total
