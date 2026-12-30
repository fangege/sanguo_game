extends RefCounted
const Prisoners=preload("res://game/strategy/prisoners.gd")
const Works=preload("res://game/strategy/construction.gd")
# Owns the only pending settlement ticket. No references to campaign objects cross the boundary.
const Protocol=preload("res://game/shared/contract.gd")
const Auto=preload("res://game/battle/automatic.gd")
var settlement=preload("res://game/strategy/settlement.gd").new()
var serial=0
var pending={}
var source_event={}

func cancel():
	pending={}
	source_event={}

func officer(s,n,practice=false):
	var h=s.heroes.get(n,{})
	var gear=s.armory.bonus(h)
	var raw_war=h.get("war",76)-gear.get("war",0)
	var raw_wit=h.get("wit",85)-gear.get("wit",0)
	if practice:gear={}
	return {lead=h.get("lead",70),injured=bool(h.get("injury",0)) and not practice,command_types=s.corps.command_types(s,n),mastery=s.corps.mastery(s,n),gear=gear,raw_war=raw_war,raw_wit=raw_wit,
		war=raw_war+gear.get("war",0),wit=raw_wit+gear.get("wit",0),energy=h.get("energy",100),
		level=8 if practice else h.get("level",1),xp=0 if practice else h.get("xp",0),
		talent_seed=randi() if practice else h.get("talent_seed",n.hash()),
		skill=s.growth.profile(n).skill,elite=n in s.economy.rules.renowned}

const WIN_THRESHOLD=Protocol.WIN_THRESHOLD
func estimate(s,e):
	s.muster.scan(s,e)
	return s.muster.odds(s,e) if e.aids.any(func(r):return r.on) else e.get("chance",50)

func build(s,trial=false):
	var e=s.event
	var siege=false
	var defending=false
	var factions=["shu","wei"]
	var names=[]
	var groups=[]
	var arena=""
	var wall=0
	var odds={}
	if trial:
		siege=typeof(trial)==TYPE_INT and trial in [3,4]
		defending=typeof(trial)==TYPE_INT and trial==4
		arena=("守城演武" if defending else "攻城演武") if siege else "清溪原 · 野战"
		names=[["赵云","张飞","诸葛亮"],["曹操","张辽","郭嘉"]]
		for side in 2:groups.append({side=side,mix=[300,900,600,800,500,300,100],names=names[side],index=-1,angle=0.,power=1.48 if not side else 1.4})
		if typeof(trial)==TYPE_INT and trial==2:
			arena="援军演武"
			for side in 2:groups.append({side=side,mix=[0,200,200,200,300,100,0],names=[["关羽","徐晃"][side]],index=side,angle=-2.35 if not side else .79,power=1.42})
	else:
		if e.get("kind")!="提示":return {}
		defending=e.get("protect",false)
		if e.get("sortie",false):defending=not defending
		siege=not e.get("sortie",false) and e.p in s.cities and (e.f==-1 or defending)
		var core=s.muster.primary(s,e)
		factions=[s.player,core[1].side]
		arena=e.title+" · "+("守城" if siege and defending else "攻城" if siege else "海港" if e.p in s.state.fords else "渡口野战" if s.river.public_bank(s,e.p) else "野战")
		names=[e.left,e.right]
		groups=s.muster.detachments(s,e)
		if siege:wall=s.cities[e.p].wall
		odds={chance=estimate(s,e),
			own=e.own,other=e.other+e.get("reserve",0),ford=e.p in s.state.fords,
			left_loss=s.growth.loss(e.plan),right_loss=s.growth.loss(e.enemy_plan)}
		if siege and groups.size()==2:odds.lines=waves(s,core[int(not defending)],core[int(defending)],e.enemy_plan if defending else e.plan)
		for group in groups:
			var o=core[group.side] if group.index<0 else s.muster.source(s,e.aids[group.index])
			# Hex leadership is resolved per bound troop. Keep strategic power
			# intact for other modes, including the pre-battle estimate.
			group.hex_power=group.power/s.officer_factor(group.names)
			group.rts_power=group.hex_power*s.officer_factor(group.names,false)
			if siege and group.index<0 and group.side==int(not defending):
				group.hex_power/=Works.tower_factor(s.cities[e.p])
			group.ai=s.ai.tactics(s,o.side,group.names)
			group.origin={kind="army" if o.has("names") else "city" if o.has("guard") else "ford",key=o.id if o.has("names") else o.get("p",e.p)}
	var heroes={}
	for group in groups:
		group.slot=group.index if group.index>=0 else -1-group.side
		for n in group.names:
			if not heroes.has(n):heroes[n]=officer(s,n,trial)
	var spec={difficulty=1 if trial else s.ai.level(s),version=Protocol.VERSION,ticket=0,practice=bool(trial),arena=arena,weather=s.state.weather,
		siege=siege,defending=defending,factions=factions,names=names,groups=groups,heroes=heroes,
		branches=s.corps.K,ammo=maxi(1,int(s.economy.rules.catapultShots)),wall=wall,
		gate_hp=1050. if trial else 0. if siege and wall<=0 else 550.+9.*wall,seconds=240,odds=odds}
	if not trial:
		spec.court_morale=factions.map(func(side):return s.economy.court.rate(s,side).morale)
		spec.ground=s.terrain_at(e.p)
		if spec.ground>3:spec.ground=0
		spec.ground_seed=e.p
		# Use the same regional boundary as the campaign architecture.
		spec.southern=s.point(e.p).y>360.
		spec.waterway=e.p in s.state.fords
	if siege:
		if not trial:
			spec.tower_level=Works.level(s.cities[e.p],"弩塔")
			spec.outpost_hp=spec.gate_hp*.45
			spec.gate_hp*=Works.factor(s.cities[e.p],"城墙")
		spec.city_level=3 if trial else s.cities[e.p].level
		spec.city_kind="city" if trial else s.cities[e.p].type
		if not trial and spec.city_kind=="city" and s.economy.modern:spec.governor=s.cities[e.p].gov
	if not trial:
		serial+=1
		spec.ticket=serial
		pending=spec.duplicate(true)
		source_event=e
	return spec.duplicate(true)

# Compute the order of relief waves from copies. Battle receives coefficients, never city or army objects.
func waves(s,city,army,plan):
	var c=city.duplicate(true)
	var a=army.duplicate(true)
	var lines=[]
	var removed=[]
	while c.guard>0:
		var d=s.economy.line(s,c)
		var attack=s.economy.army_force(s,a,c,not lines.is_empty())*s.growth.factor(plan)/maxi(1,a.men)
		lines.append({men=d.men,names=d.names,attack=attack,defense=d.power*s.growth.factor(d.plan),
			loss=s.growth.loss(plan),resist=s.growth.loss(d.plan)})
		c.guard-=d.men
		if not s.economy.modern:c.wall=maxi(0,c.wall-mini(35,ceili(60.*d.men/maxi(1,s.economy.limits(c).guard))))
		for n in d.names:
			if n in c.pool:c.pool.erase(n);removed.append(n)
		if s.economy.defenders(s,c).is_empty():
			c.pool.append_array(removed)
			removed=[]
		a.morale=maxi(20,a.morale-4)
	return lines

func resolve_auto(s):
	var request=build(s)
	return accept(s,Auto.simulate(request,s.rng),"auto")

# Background battles use a separate ticket, never consuming a player's pending result.
func background(groups,odds,rng):
	var spec={ticket=0,practice=false,seconds=0,heroes={},groups=groups.duplicate(true),defending=false,odds=odds.duplicate(true)}
	var answer=Auto.simulate(spec,rng)
	return checked_result(spec,answer,"auto")

func checked_result(request,answer,expected):
	if not Protocol.valid(request,answer) or answer.mode=="formation" or (expected and answer.mode!=expected):return {}
	var clean={}
	for key in Protocol.result(request,"",false,0,0):clean[key]=answer[key]
	if answer.has("wall_held"):clean.wall_held=true
	if answer.has("routed"):clean.routed=answer.routed
	if answer.has("captured"):
		clean.captured=answer.captured
		clean.captured_total=0
		for part in clean.captured.values():clean.captured_total+=Protocol.total(part)
	clean.automatic=clean.mode=="auto"
	clean=clean.duplicate(true)
	Prisoners.settle(request,clean)
	return clean

func accept(s,answer,expected=""):
	if pending.is_empty() or not is_same(source_event,s.event) or s.event.get("kind")!="提示":return false
	var clean=checked_result(pending,answer,expected)
	if not clean:return false
	cancel()
	for n in clean.officers:
		var xp=clean.officers[n].earned
		if xp>0:s.growth.award(s,n,xp)
	settlement.apply(s,clean)
	return true
