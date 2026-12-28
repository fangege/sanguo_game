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
		appoint(s,c)

func best_officer(s,c):
	var best=""
	for n in c.pool:
		if s.heroes[n].injury>0 or s.heroes[n].status in ["被俘","流亡","阵亡"]:continue
		if not best or s.heroes[n].wit>s.heroes[best].wit:best=n
	return best

func appoint(s,c):
	if not governed(s,c):c.gov=best_officer(s,c)

# Scale only the initial field detachments. Keep officers and the city roster intact.
func fit_opening(s):
	var b=s.recruits.balance(s,s.player)
	# Keep scenario troop counts independent of role premiums. These are
	# charged normally from the first settlement, including initial governors.
	var base_pay=b.count*int(scale.salary)
	if b.net+b.salary-base_pay>=0:return
	var factor=clampf(float(b.gross-base_pay-b.guard_pay-4)/maxi(1,b.field),0.,1.)
	for a in s.armies.values():
		a.men=floori(a.men*factor)
		a.mix=corps.portion(a.mix,a.men)
		a.grain=provisions(a.men,a.mix)
