extends RefCounted
const Prisoners=preload("res://game/strategy/prisoners.gd")
const Works=preload("res://game/strategy/construction.gd")

const POP=Works.POP
const LABEL=["村寨","小城","郡城","大城","都市","港口","关隘"]
const WALL=[40,60,75,90,100,50,100]
const DEF=[15,25,35,45,50,15,60]
const DAYS=[1,1,2,3,4,1,4]
const COST=[100,250,200,300,400,600,800]

func tier(c):
	return 5 if c.type=="port" else 6 if c.type=="gate" else c.level-1

func update(c,_initial=false):
	if c.type=="city":
		c.level=Works.city_level(c.pop)
		if not _initial:Works.limit_grain(c)
	c.wall=mini(c.wall,WALL[tier(c)])

func bonus(c):
	var t=tier(c)
	return DEF[t]*.01*c.wall/WALL[t]*Works.factor(c,"城墙")

func days(c,mix,men):
	var pct=mix[6]*100/maxi(men,1)
	return maxi(1,DAYS[tier(c)]-(3 if pct>=20 else 2 if pct>=10 else 1 if pct>=5 else 0))

func equipment(_mix,_old=[]):return 0 # Paid during training.

# An owned city must be invested even when its reserve and all posted
# squads are gone. Ports and passes keep their existing empty-site rules.
func required(s,c):
	return s.economy.modern and (c.type=="city" or s.muster.strength_at(s,c)>0)

func minimum(c):
	return maxi(1000,ceili(c.guard*.5)) if c.guard or c.type=="city" else 0

func walls_only(s,c):
	return c.type=="city" and c.wall>0 and s.muster.strength_at(s,c)==0

func mark_wall(s,a,c):
	if walls_only(s,c):
		a.wall_phase=true
		a.erase("ready")
		a.erase("counter")
		a.erase("siege_notice")
	else:a.erase("wall_phase")

func wall_damage(s,a):
	return breach_rate(s.corps.sync(a))

func breach_rate(v):
	var force=v[0]+v[1]+v[2]+int((v[4]+v[5])*.22)+4*v[6]
	return clampi(10+int(force/250),10,50)

# Provision the arrival and the first breach hit in the ordinary siege
# budget. Empty cities can need more hits after the minimum has elapsed.
func supply_rounds(s,c,mix,men):
	var wait=days(c,mix,men)
	if not required(s,c):return wait
	if not walls_only(s,c):return wait+1
	var left=maxi(0,c.wall-2*(wait-1))
	return wait+maxi(1,ceili(float(left)/breach_rate(mix)))

# Only actual hex neighbours count. A ferry is a route, not a land edge.
func land_edge(s,q,p):
	return q in s.links[p] and s.legal(q) and not s.river.water.has_point(q) and s.edge(q,p) not in s.crossings

func positioned(s,a,p):
	return a.port<0 and not a.voyage and land_edge(s,a.p,p) and s.nearest(a.pos)==a.p

func defended_bank(s,side,p):
	if not s.economy.modern or p not in s.cities:return false
	var c=s.cities[p]
	return c.side!=side and not s.at_peace(side,c.side) and required(s,c)

# A shore hex must touch both the final water waypoint and the city.
# Never jump behind the city, onto a garrison or through an occupied hex.
func shore(s,p,water,masked=false):
	if not s.river.water.has_point(water):return -1
	for q in s.links[p]:
		if q not in s.links[water] or not land_edge(s,q,p):continue
		if q in s.cities or q in s.state.fords:continue
		if s.armies.values().any(func(b):return b.port<0 and b.p==q and (not masked or s.sight.army(s,b))):continue
		return q
	return -1

func return_course(a):
	var route=a.get("outbound",[]).duplicate()
	if route:route.pop_back()
	route.reverse()
	route.append(a.port)
	return route

# Handle the final leg before the normal dock/field-battle code. The boat
# actually travels to the shore and only then converts to a land unit.
func beach(s,a,p,dt,after_tick=false):
	if a.voyage.size()!=1 or a.voyage.front()!=p or not defended_bank(s,a.side,p):return false
	var player=a.side==s.player
	var course=a.get("outbound",[]) if player else s.passage(a.port,p)
	var water=course[-2] if course.size()>1 else a.p
	var q=shore(s,p,water)
	if q<0 or a.men<=0:
		if player:
			s.stop(a)
			a.erase("local_ferry")
			a.voyage=return_course(a)
			a.mode="返航"
			s.msg("%s岸边无法登陆围城，已返航，请改走陆路或其他渡口"%s.cities[p].title)
		else:s.regent.withdraw(s,a)
		return true
	var dest=s.point(q)
	a.dir=(dest-a.pos).normalized()
	a.pos=a.pos.move_toward(dest,dt*s.sailing(a))
	if a.pos.distance_to(dest)>.001:return true
	a.voyage=[]
	a.p=q
	a.pos=dest
	a.erase("bank")
	s.river.land(s,a)
	s.stop(a)
	s.revision+=1
	if player:s.contact(a,p)
	else:start(s,a,s.cities[p],false,after_tick)
	return true

func current(s,c):
	var a=s.armies.get(c.get("besieger",-1))
	if not a or a.get("block",-1)!=c.p or a.side==c.side or s.at_peace(a.side,c.side) or not positioned(s,a,c.p):return null
	return a

func clear(s,a):
	if not a.has("block"):return
	s.raid.cancel(a)
	s.revision+=1
	var c=s.cities[a.block]
	if c.get("besieger")==a.id:
		c.erase("besieger")
		release_reserve(c)
	for key in ["block","need","elapsed","siege_notice","ready","counter","landing_siege","arrival","wall_phase"]:a.erase(key)
	a.mode="待命"

func cancel(s,a):
	var landing=a.get("landing_siege",false)
	clear(s,a)
	if a.port>=0 and a.side==s.player and (landing or a.voyage):
		a.voyage=return_course(a)
		a.erase("local_ferry")
		a.mode="返航"
	elif a.side!=s.player:s.regent.withdraw(s,a)
	else:s.stop(a)

func start(s,a,c,landing=false,after_tick=false):
	if not positioned(s,a,c.p):
		if a.side==s.player:s.msg("围城须先在目标相邻的陆地上站稳")
		if a.has("block"):cancel(s,a)
		elif a.port<0 and not a.voyage:
			if a.side==s.player:s.stop(a)
			else:s.regent.withdraw(s,a)
		return
	if is_same(current(s,c),a):return
	if current(s,c) or a.men<minimum(c) or a.grain<=0:
		if a.side==s.player:s.msg("已有围城部队，请先撤围再派新军" if current(s,c) else "围城至少需 %d 兵并携带军粮"%minimum(c))
		cancel(s,a)
		return
	s.stop(a)
	a.erase("station")
	a.camp=false
	if c.side==s.player:s.notify_attack(a.side,c.p,a.id)
	s.peace.engage(s,a.side,c.side)
	a.block=c.p
	a.elapsed=0
	# Ordinary arrivals skip the upcoming settlement. An AI movement on
	# the very last step runs after settlement and already skipped it.
	if not after_tick:a.arrival=true
	a.need=days(c,s.corps.sync(a),a.men)
	if a.need<DAYS[tier(c)]:s.state.reduced=s.state.get("reduced",0)+1
	a.mode="围城"
	a.landing_siege=false
	c.besieger=a.id
	mark_wall(s,a,c)
	reserve(s,c)
	if s.player in [a.side,c.side]:
		var note="%s部围攻%s，抵达当回合不计，需围城 %d 回合"%[a.names[0],c.title,a.need]
		if a.side==s.player:s.arrival(c.p,note,a.id,-1,false,"围城")
		else:s.bulletin(c.p,"围城",note,a.id)
		s.msg(note)
	s.revision+=1
	s.state.sieges=s.state.get("sieges",0)+1

func remaining(a):return maxi(0,a.need-a.elapsed)

func countdown(a):
	var left=remaining(a)
	if a.get("wall_phase",false) and not left:return "破墙中"
	return "围城剩 %d 回合"%left if left else "可攻城"

# The notice travels with the siege in autosaves. "ready" orders a mandatory attack.
func notices(s):
	var ids=[]
	if s.state.ends:return ids
	for a in s.armies.values():
		if a.side!=s.player or not a.get("siege_notice",false) or not a.has("block"):continue
		var c=s.cities[a.block]
		if not is_same(current(s,c),a) or remaining(a) or a.men<minimum(c):continue
		if not s.muster.strength_at(s,c) or a.grain<=0 or a.get("ready",false):continue
		if c.guard and (not stock(s,c) or a.get("counter",false)) and c.get("sortie_day",-1)!=s.state.day:continue
		ids.append(a.id)
	return ids

# City stores and the carried grain of posted teams remain separate on relief.
func consumption(s,c):
	var l=s.economy.raw_ledger(s,c)
	return maxi(1,l.mouths+l.army)

func release_reserve(c):
	c.erase("store_limit")
	if c.has("siege_food"):
		c.grain+=c.siege_food
		c.erase("siege_food")
	Works.limit_grain(c)

func reserve(_s,c):
	c.erase("store_limit")
	c.siege_food=c.get("siege_food",0)+c.grain
	c.grain=0
	Works.limit_grain(c)

func stock(s,c):
	var n=c.get("siege_food",0)+c.grain
	for a in s.armies.values():
		if a.p==c.p and s.stationed(a):n+=a.grain
	return n

func consume(s,c):
	var cost=consumption(s,c)
	var paid=mini(c.siege_food,cost)
	c.siege_food-=paid
	var gap=cost-paid
	if not gap:return
	var units=s.armies.values().filter(func(a):return a.p==c.p and s.stationed(a) and a.grain>0)
	units.sort_custom(func(a,b):return a.id<b.id)
	var supply=0
	for a in units:supply+=a.grain
	gap=mini(gap,supply)
	for a in units:
		if not gap:break
		var share=int(gap*a.grain/supply)
		supply-=a.grain
		a.grain-=share
		gap-=share

func age_reserve(s,c):
	if c.type!="city":return
	var stores={}
	for a in s.armies.values():
		if a.p==c.p and s.stationed(a):stores[a.id]=a.grain
	var loss=Works.losses(c,c.siege_food,stores)
	c.siege_food-=loss.city
	for id in loss.units:s.armies[id].grain-=loss.units[id]

func supply_rounds_left(s,c):
	var food=stock(s,c)
	var burn=consumption(s,c)
	var turns=0
	while food>burn:
		var rot=Works.decay(c,food-burn)
		if not rot:break
		food-=burn+rot
		turns+=1
	return turns+ceili(float(food)/burn)

func supply(s,a,c):
	var own=ceili(float(a.grain)/maxi(1,s.economy.ration(a,s)))
	var other=supply_rounds_left(s,c)
	return "攻粮 %d 轮 · 守粮 %d 轮"%[own,other]

# Include only reinforcements that can actually join the battle. Do not
# consume their turn or count a column still on its way as present.
func estimate(s,a,c,early=false):
	var post=s.muster.defense(s,c)
	var line=s.economy.line(s,post)
	var plan=s.growth.best(s,a.names)
	var base=s.economy.army_force(s,a,post)
	var defense=line.power*s.growth.factor(line.plan)
	if not early and s.ai.level(s)>0 and a.side!=s.player and a.has("block"):
		var e={kind="提示",bots=true,id=a.id,f=-1,p=c.p,own=a.men,other=line.men,
			reserve=post.guard-line.men,plan=plan,force_left=base,force_right=defense}
		s.muster.scan(s,e)
		if e.aids:return s.muster.odds(s,e)
	return s.economy.odds(base*s.growth.factor(plan),defense*post.guard/maxi(1,line.men),a.men,post.guard)

func incoming(s,a,c,enemy):
	var side=c.side if enemy else a.side
	for b in s.armies.values():
		if b.side!=side or b.id==a.id or b.men<maxi(200,int(a.men*.15)):continue
		if b.port>=0 or b.retreat or b.get("returning",false) or b.has("block") or not b.path:continue
		var goal=b.get("objective",b.path.back())
		if goal!=c.p and goal!=a.p:continue
		var center=c.p if enemy else a.p
		if b.p==center or (b.p in s.links[center] and s.edge(b.p,center) not in s.crossings):continue
		if b.path.size()<=3 and s.travel_days(b.p,b.path,b.mix)<=1:return true
	return false

# Compare *remaining* paid turns after upkeep. Never wait through a
# settlement that would empty our stores. Negative means withdraw.
func decide(level,odds,waited,own,other,allies,relief,engines,weak):
	if level==0:
		if odds>=55 or (odds>=49 and (waited>0 or own<=1)):return 1
		return 0 if own>1 and waited==0 and odds>=46 else -1
	var hard=level>=2
	var threshold=50
	if hard:
		threshold=52-(4 if engines else 0)-(4 if weak else 0)-(5 if relief else 0)
		threshold=maxi(43,threshold)
	if own>1 and not relief:
		if other<=2 and own>other+1 and odds>=36 and odds<60:return 0
		if allies and waited<2 and odds>=34 and odds<60:return 0
	if odds>=threshold:return 1
	if hard and relief:return -1
	if odds>=(45 if hard else 48) and (own<=2 or waited>=1):return 1
	if own<=2 or waited>=1 or odds<42:return -1
	return 0

func siege_decision(s,a,c):
	var level=s.ai.level(s)
	var odds=estimate(s,a,c)
	var own=ceili(float(a.grain)/maxi(1,s.economy.ration(a,s)))
	var other=supply_rounds_left(s,c) if level>0 else 0
	return decide(level,odds,a.elapsed-a.need,own,other,
		level>0 and incoming(s,a,c,false),level>=2 and incoming(s,a,c,true),
		a.mix[6]*10>=a.men,c.wall*2<=WALL[tier(c)])

func disengage(s,a,c):
	if c.side==s.player:
		var note="%s部撤离%s，围城解除"%[a.names[0],c.title]
		s.bulletin(c.p,"围城",note)
		s.msg(note)
	cancel(s,a)

# Count the round just settled. Before the minimum, a starving army
# lifts the siege even if both sides ran out of food together.
func lift_if_starved(s,a,c):
	if a.grain>0 or (not remaining(a) and a.side==s.player and not walls_only(s,c)):return false
	var note=""
	if a.side==s.player:
		note="%s部围攻%s，粮尽撤围"%[a.names[0],c.title]
	elif c.side==s.player:
		note="%s围军断粮，已撤围回撤"%c.title
	if note:
		s.bulletin(c.p,"围城",note,a.id if a.side==s.player else -1)
		s.msg(note)
	cancel(s,a)
	return true

func supply_rule(a):
	return "本轮攻粮尽则撤围" if a.get("wall_phase",false) or a.get("arrival",false) or remaining(a)>1 else "本轮攻粮尽则攻城"

func launch(s,a):
	if not a.has("block") or s.event:return
	var c=s.cities[a.block]
	if not is_same(current(s,c),a) or a.men<minimum(c):
		cancel(s,a)
		return
	if lift_if_starved(s,a,c):return
	var forced=a.grain<=0
	if remaining(a)>0:
		if a.side==s.player:s.msg("还需围城 %d 回合才能攻城"%remaining(a))
		return
	if walls_only(s,c):
		mark_wall(s,a,c)
		if a.side==s.player:s.msg("城内已无守军，每回合自动破墙")
		return
	var landing=a.landing_siege
	clear(s,a)
	a.rush=0
	if a.side==s.player:
		s.contact(a,c.p,-1,true)
		if landing and s.event:s.event.landing=true
		if s.event.get("kind")=="提示" and not s.event.other and not c.wall:s.resolve()
	elif not s.regent.offer(s,a,c.p):s.regent.siege(s,a,c)
	if forced and s.event.get("kind")=="提示":s.event.forced_assault=true

func process_ready(s):
	if s.event or s.state.ends:return
	for a in s.armies.values():
		if not a.has("block") or a.id not in s.armies:continue
		var c=s.cities[a.block]
		if not is_same(current(s,c),a):
			cancel(s,a)
			continue
		if lift_if_starved(s,a,c):continue
		# Do not force a sortie/attack before the first full response turn.
		# Voluntary sorties still use sortie() directly.
		if a.elapsed==0:continue
		if not s.muster.strength_at(s,c):
			mark_wall(s,a,c)
			if not remaining(a) and not a.get("wall_phase",false):launch(s,a)
			if s.event or s.state.ends:return
			continue
		if c.guard and (stock(s,c)<=0 or a.get("counter",false)) and c.get("sortie_day",-1)!=s.state.day:
			sortie(s,c,true)
		elif a.get("ready",false) or not a.grain:
			launch(s,a)
		elif not c.guard and not stock(s,c) and not remaining(a):
			# Only posted teams remain. They defend inside instead of sending an empty sortie.
			launch(s,a)
		if s.event or s.state.ends:return

func tick(s):
	for a in s.armies.values():
		if not a.has("block") or a.id not in s.armies:continue
		var c=s.cities[a.block]
		if not is_same(current(s,c),a) or a.men<minimum(c):
			cancel(s,a)
			continue
		reserve(s,c)
		# Rations are still paid on arrival. No wall damage or progress yet.
		consume(s,c)
		age_reserve(s,c)
		if a.erase("arrival") and a.elapsed==0:
			lift_if_starved(s,a,c)
			continue
		a.elapsed+=1
		if a.side==s.player and a.elapsed==a.need:a.siege_notice=true
		mark_wall(s,a,c)
		# Wall damage is applied only once in the turn settlement, never
		# while closing a report, reloading or polling the campaign.
		if lift_if_starved(s,a,c):continue
		var batter=a.get("wall_phase",false) and not remaining(a)
		c.wall=maxi(0,c.wall-(wall_damage(s,a) if batter else 2))
		a.erase("ready")
		if a.side!=s.player and c.type=="city" and a.grain>0:
			var cost=s.economy.ration(a,s)
			# Guard against an extra travel turn or a delayed crossing.
			if remaining(a)>0 and a.grain<=cost and stock(s,c)>0 and not s.freight.timely_supply(s,a):
				disengage(s,a,c)
				continue
			if not remaining(a) and stock(s,c)>0 and s.muster.strength_at(s,c):
				var decision=siege_decision(s,a,c)
				if decision<0:
					disengage(s,a,c)
					continue
				if decision>0:a.ready=true
		if not stock(s,c) or not a.grain or not s.muster.strength_at(s,c):continue
		if a.side!=s.player and c.type!="city" and not remaining(a):
			var odds=estimate(s,a,c,true)
			if odds>=70 or (a.grain<=s.economy.ration(a,s) and odds>=50):a.ready=true
		if c.side!=s.player and c.guard>a.men*1.35 and not a.get("ready",false):
			a.counter=true
	process_ready(s)

func can_cancel_sortie(s):
	var e=s.event
	return e.get("kind")=="提示" and e.get("sortie",false) and e.get("voluntary",false) and e.get("protect",false) and s.encounter.pending.is_empty()

func cancel_sortie(s):
	if not can_cancel_sortie(s):return false
	# A preview never spent the sortie or changed the besieger's orders.
	s.event={}
	return true

func commit_sortie(s,a,c):
	c.sortie_day=s.state.day
	a.erase("counter")

func sortie(s,c,forced=false):
	var a=current(s,c)
	if s.event or not a or not c.guard or c.get("sortie_day",-1)==s.state.day:return
	if lift_if_starved(s,a,c):return
	var voluntary=c.side==s.player and not forced and stock(s,c)>0
	if not voluntary:commit_sortie(s,a,c)
	var line=s.economy.line(s,c)
	var force=s.power(line.names,c.guard,c.spirit)*s.corps.weight(c,s.economy,"power")
	var enemy=s.economy.army_force(s,a)
	var atk=s.growth.best(s,a.names)
	var home=c.side==s.player
	if home or a.side==s.player:
		var e={kind="提示",sortie=true,voluntary=voluntary,starved=stock(s,c)<=0,protect=home,id=a.id,f=a.id if home else -1,p=c.p,
			left=(line.names if home else a.names).duplicate(),right=(a.names if home else line.names).duplicate(),
			title=c.title+"城外",own=c.guard if home else a.men,other=a.men if home else c.guard,
			force_left=force if home else enemy,enemy_plan=atk if home else line.plan}
		e.force_right=(enemy if home else force)*s.growth.factor(e.enemy_plan)
		e.rank=s.growth.rank(s,e.left)
		s.growth.forecast(e,line.plan if home else atk)
		s.event=e
		return
	var odds=s.economy.odds(force*s.growth.factor(line.plan),enemy*s.growth.factor(atk),c.guard,a.men)
	var win=odds>=80 or s.rng.randi_range(1,100)<=odds
	var lost=mini(c.guard-1,ceili(a.men*.24)) if win else ceili(c.guard*s.rng.randf_range(.5,1.))
	var kill=mini(a.men-1,ceili(a.men*.65)) if win else mini(a.men-1,ceili(c.guard*.22))
	var report={win=win,own=c.guard,other=a.men,left=line.names,right=a.names.duplicate(),lost=lost,kill=kill,title=c.title+"出击",p=c.p,fates={},plan=line.plan,enemy_plan=atk}
	var row=Prisoners.duel(s.muster.troop(s,a),kill,lost) if win else Prisoners.duel(s.muster.troop(s,c),lost,kill)
	if win:
		report.kill=a.men
		report.lost-=row.get("recovered",0)
	else:
		report.lost=c.guard
		report.kill-=row.get("recovered",0)
	c.guard-=report.lost
	a.men-=report.kill
	s.corps.sync(a)
	s.corps.sync(c)
	s.encounter.settlement.absorb(s,report,null if win else a,c if win else null,row)
	s.trim_grain(a)
	s.chronicle(report,c.side,a.side)
	s.state.ai_battles+=1
	if a.men:
		after_sortie(s,a,c,win)
	else:
		clear(s,a)
		s.regent.resettle(s,a.side,a.names,0,a.grain,a.p)
		s.armies.erase(a.id)
		s.state.breakouts=s.state.get("breakouts",0)+1

func after_sortie(s,a,c,win):
	if win or a.men<minimum(c) or a.men<=0:
		s.state.breakouts=s.state.get("breakouts",0)+1
		cancel(s,a)
	else:
		mark_wall(s,a,c)
		if not a.grain:lift_if_starved(s,a,c)

func damage(s,c,a,won,deaths):
	var pop=c.pop
	var lv=c.level
	var wall=c.wall
	var rush=a.get("rush",0)>0
	var factor=(8 if rush else 5) if won else 1
	var floor_pop=c.get("population_floor",ceili(s.economy.limits(c).pop*.2))
	if c.type=="city" and lv>1:floor_pop=maxi(floor_pop,POP[lv-2])
	c.pop-=mini(maxi(0,pop-floor_pop),deaths*factor)
	c.wall=maxi(0,c.wall-((40 if rush else 30) if won else 10))
	update(c)
	a.erase("rush")
	if c.type=="gate":return "关隘城防 %d→%d"%[wall,c.wall]
	return "人口 %d→%d（−%d）  Lv.%d→%d  城防 %d→%d"%[pop,c.pop,pop-c.pop,lv,c.level,wall,c.wall]
