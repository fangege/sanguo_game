extends "res://game/city_rules.gd"
const Settlements=preload("res://game/strategy/settlements.gd")
func init(s):
	s.state.convoys=[]
	funds={}
	s.state.funds=funds
	s.state.supply_version=1
	s.state.next_cart=1
	s.state.ai_orders=0
	s.state.ai_battles=0
	s.state.ai_captures=0
	var base=rules.treasury
	for c in s.cities.values():
		setup(c)
		var cap=limits(c).pop
		if c.type=="gate":
			c.pop=0
			if modern:c.native_level=c.level
		elif modern and c.type=="city":
			c.agri=int(corps.db.cities[c.id].agri)
			c.native_level=c.level
			c.pop=Settlements.population(s.state.era,c,cap)
			# A sparsely settled site may already be below the old casualty floor.
			c.population_floor=mini(ceili(cap*.2),ceili(c.pop*.5))
			war.update(c,true)
		else:
			c.pop=mini(cap,maxi(ceili(c.guard/.06),roundi(cap*.68)))
			if modern:c.native_level=c.level
		if modern:c.wall=limits(c).wall
		var opening=int(base.baseGold+base.goldPerLevel*c.level)
		var food=int(base.baseFood+base.foodPerLevel*c.level)
		if c.id==s.cfg.starts[c.side].capital:
			opening=int(s.cfg.initial.gold)
			food=int(s.cfg.initial.food)
		funds[c.side]=funds.get(c.side,0)+opening
		if modern and c.type=="gate":food=16000
		# Extra space is empty on day one. Keep the scenario's existing ration grant.
		if modern and c.type=="city":food=mini(food,int(Works.base_storage(c)*.75))
		c.grain=food
		c.guard=mini(c.guard,limits(c).guard)
		corps.prepare(c)
		corps.Drill.start(s,c)
		appoint(s,c)
func treasury(s):
	return [funds[s.player],total_food(s,s.player)]
func nearest(s,p):
	var best=null
	var d=INF
	for c in s.cities.values():
		if c.side!=s.player:continue
		var r=s.point(p).distance_squared_to(s.point(c.p))
		if r<d:
			best=c
			d=r
	return best
func restore(s):
	modern=s.eras.year_of(s.state)!="legacy"
	for c in s.cities.values():
		# Older saves assigned civilians to passes. Do not convert them into recruits.
		if c.type=="gate":
			c.pop=0
			c.erase("population_floor")
		if modern and c.type=="city":
			c.agri=int(corps.db.cities[c.id].agri)
			war.update(c)
		if modern and not c.has("native_level"):
			c.native_level=c.level
			war.update(c,true)
	funds=s.state.funds
	var legacy=not s.state.has("supply_version")
	var pool=s.state.get("grain",{}).duplicate()
	var weights={}
	if legacy:
		for c in s.cities.values():
			weights[c.side]=weights.get(c.side,0)+Works.storage(c)
			if not s.state.has("grain"):pool[c.side]=pool.get(c.side,0)+c.get("food",0)
		if not s.state.has("grain"):
			for item in s.state.get("convoys",[]):pool[s.player]=pool.get(s.player,0)+item.get("food",0)
		s.state.convoys=[]
		s.state.next_cart=1
		s.state.supply_version=1
		s.state.erase("grain")
	for c in s.cities.values():
		if legacy:
			var size=Works.storage(c)
			var left=pool.get(c.side,0)
			c.grain=floori(float(left)*size/weights[c.side])
			pool[c.side]=left-c.grain
			weights[c.side]-=size
		setup(c)
		corps.prepare(c,legacy)
		if not c.has("training"):corps.Drill.init(c)
		# Legacy queues were unpaid. Discard pending requests, never the trained mix.
		elif c.side==s.player:corps.Drill.reset(c)
		appoint(s,c)

# Roster changes and save restoration validate incumbents only.
func appoint(s,c):
	if not governed(s,c):c.gov=""

func eligible(s,c,n):
	return n!="" and n in c.pool and n in s.heroes and not s.heroes[n].injury and s.heroes[n].status not in ["阵亡","被俘","流亡","在野"]

func governor_net(s,side,books=null,rebate=-1.):
	if books==null:books=accounts(s,side)
	var net=0
	for l in books.values():net+=l.gold
	for t in s.state.convoys:
		if t.side==side:net-=s.freight.price(t,rebate if rebate>=0 else court.rebate(s,side))
	return net

# The ordinary salary is already in the ledger. A cabinet post supersedes it.
func governor_cost(s,c,n,posts):
	var old=c.gov if governed(s,c) else ""
	var premium=4*int(scale.salary)
	if court.minister(s,posts)=="陈群":premium=roundi(premium*.8)
	return premium*(int(n!="" and n not in posts.values())-int(old!="" and old not in posts.values()))

func govern(s,c,n):
	if c==null or c.side!=s.player or s.event or s.state.ends or s.encounter.pending:return false
	if not eligible(s,c,n):return false
	if c.gov==n:
		c.gov=""
		s.msg(n+"已卸任，留在本城")
	else:
		var extra=governor_cost(s,c,n,court.appointments(s,c.side))
		if governor_net(s,c.side)<maxi(0,extra):
			s.msg("势力每轮净金需达到 %d 金"%maxi(0,extra))
			return false
		c.gov=n
		s.msg(n+"出任太守")
	s.revision+=1
	return true

# At most one change per planning round. Compare actual upkeeps and output,
# then verify the shortlisted post against the whole faction's ledger.
func plan_governors(s,side):
	if side==s.player or side in s.state.defeated:return
	var net=governor_net(s,side)
	var staff=court.rate(s,side)
	var crisis=net<0 or payroll(s,side).days>0
	var best=null
	var pick=""
	var score=0.
	for c in s.cities.values():
		if c.side!=side:continue
		if crisis:
			if not c.gov or governor_cost(s,c,"",staff.posts)>=0:continue
			var vacant=c.duplicate()
			vacant.gov=""
			var saved=raw_ledger(s,vacant,staff).gold-raw_ledger(s,c,staff).gold
			if saved>score:
				score=saved
				best=c
			continue
		if c.gov or c.type!="city" or siege(s,c) or not c.pool:continue
		var base=raw_ledger(s,c,staff)
		var proposal=c.duplicate()
		for n in c.pool:
			if not eligible(s,c,n):continue
			var extra=governor_cost(s,c,n,staff.posts)
			if net<extra or funds[side]<3*extra:continue
			proposal.gov=n
			var after=raw_ledger(s,proposal,staff)
			var gain=after.gold-base.gold
			var food=maxi(0,after.crop-base.crop)
			var value=gain+food*(.6 if base.food<0 else .15)+after.pol*.15
			if s.strategy.role(s,c)=="发展" and s.strategy.plan(s,side):
				value+=s.heroes[n].politics*minf(1.,c.pop/60000.)*.35
			if value>score:
				score=value
				best=c
				pick=n
	if best==null:return
	var proposal=best.duplicate()
	proposal.gov=pick
	var projected=governor_net(s,side,accounts(s,side,proposal))
	if (crisis and projected<=net) or (not crisis and projected<0):return
	best.gov=pick
	s.revision+=1

# Scale only the initial field detachments. Keep officers and the city roster intact.
func fit_opening(s):
	var b=s.recruits.balance(s,s.player,null,true)
	# Only the initial roster budget uses scenario captains. Regular accounts start vacant.
	var base_pay=b.count*int(scale.salary)
	if b.net+b.salary-base_pay>=0:return
	var factor=clampf(float(b.gross-base_pay-b.guard_pay-4)/maxi(1,b.field),0.,1.)
	for a in s.armies.values():
		a.men=floori(a.men*factor)
		a.mix=corps.portion(a.mix,a.men)
		a.grain=provisions(a.men,a.mix)
