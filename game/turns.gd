extends RefCounted
# Player orders run independently of the AI clock.
const STEP=.125
var active=false
var finishing=false
var player_time=0.0
var report_day=-1
var fast=false
var budget=0.
var remaining=0.
var until_day=0
var reports=[]
var cursor=-1
var summary=""
var start_count=0
func pending(s):
	return s.armies.values().filter(func(a):return a.side==s.player and s.points(a)>0 and not a.path and not a.voyage and not a.camp and not a.has("raid") and not a.has("block") and not a.retreat and a.target<0)
var threat_key=[]
var threat_cities=[]
func threats(s):
	s.sight.refresh(s)
	var key=[s.state.day,s.revision,s.player,s.sight.revision]
	for a in s.armies.values():
		if a.side!=s.player:key.append([a.id,a.p,a.get("objective",-1),a.path.size()])
	if key==threat_key:return threat_cities
	threat_key=key
	threat_cities=[]
	for row in contacts(s):
		for place in [row.city,row.goal]:
			if place>=0 and place not in threat_cities:threat_cities.append(place)
		for item in row.close:
			if item[0] not in threat_cities:threat_cities.append(item[0])
	return threat_cities
func focus_at(g,p,id=-1):
	g.hud.menu.city=-1
	g.leave_map()
	g.hidden=false
	g.follow=false
	g.drag=null
	g.labels={}
	g.yaw=0.
	g.pitch=.78
	g.focus=g.sim.point(p)
	g.smooth=g.focus
	g.zoom=53. if g.mobile.enabled else 102.
	g.distance=g.zoom
	g.selected=[id] if id in g.sim.armies and g.sim.armies[id].side==g.sim.player else []
	if g.selected:
		g.focus=g.location(g.sim.armies[id])
		g.smooth=g.focus
func next(g,first=false):
	var s=g.sim
	var units=pending(s)
	if not units:
		s.msg("各队已有安排，可结束回合")
		return
	var i=0
	if not first and g.selected:
		for k in units.size():
			if units[k].id==g.selected[0]:i=(k+1)%units.size()
	var a=units[i]
	focus_at(g,a.p,a.id)
	g.squad_page=int(s.armies.values().filter(func(b):return b.side==s.player).find(a)/3)
func review(g,details=true):
	if not reports:return
	cursor=(cursor+1)%reports.size()
	var r=reports[cursor]
	focus_at(g,r.p,r.id)
	if details and r.has("report"):replay(g,r.report)
	else:g.sim.msg(r.note)
# Check once on restore, after turn settlement, or when another modal closes.
var check_sieges=true
var low_food=[]

func food_checks(s):
	var books={}
	var warnings={}
	var rows=[]
	for a in s.my_units():
		if a.men<=0 or not a.names:continue
		var stock=a.grain
		var cost=maxi(1,s.economy.ration(a,s))
		var source="随军粮"
		if s.stationed(a):
			var c=s.cities[a.p]
			if s.war.current(s,c):
				stock=s.war.stock(s,c)
				source=c.title+" · 守粮"
				cost=s.war.consumption(s,c)
			else:
				if not books:books=s.economy.accounts(s,s.player)
				var row=books[c.p]
				if c.p not in warnings:warnings[c.p]=s.economy.posted_warnings(s,c,row)
				if a.id not in warnings[c.p]:continue
				stock=warnings[c.p][a.id]
				source=c.title+" · 城+携"
				cost=row.posted_costs[a.id]
		if stock>2*cost:continue
		rows.append({id=a.id,dry=a.get("empty_days",0),name=a.names[0],source=source,stock=stock,cost=cost,days=float(stock)/maxi(1,cost)})
	rows.sort_custom(func(a,b):return a.days<b.days)
	return rows

func offer_food(g):
	var s=g.sim
	if active or s.event or g.panel or s.state.ends or s.state.get("food_alert_day",-1)!=s.state.day:return false
	s.state.erase("food_alert_day")
	low_food=food_checks(s)
	if not low_food:return false
	g.hud.council.warning_page=0
	g.hud.buttons=[]
	g.panel="军粮告急"
	return true

# Rebuild from live sieges after mandatory dialogs. The day marker survives
# a manual save, while the pre-dialog autosave still has an outstanding alert.
var defenses=[]
func defense_checks(s):
	var rows=[]
	for c in s.cities.values():
		if c.side!=s.player or not c.has("besieger"):continue
		var a=s.war.current(s,c)
		if not a or s.war.remaining(a)>2:continue
		rows.append({p=c.p,title=c.title,days=s.war.remaining(a),status=s.war.countdown(a),
			food=s.war.stock(s,c),wall=c.wall})
	rows.sort_custom(func(a,b):return a.days<b.days if a.days!=b.days else a.p<b.p)
	return rows

# Calculate once on opening the modal. Never interrupt an existing order.
# The target is the visible besieger, not the isolated city's centre.
func relief_options(s,c):
	var enemy=s.war.current(s,c)
	if not enemy or not s.sight.army(s,enemy):return []
	var march=preload("res://game/march.gd").new()
	var options=[]
	for a in pending(s):
		if a.men<=0 or a.port>=0 or a.p==c.p or a.queue:continue
		if a.p in s.cities and s.war.current(s,s.cities[a.p]):continue
		var route=s.path(a.p,enemy.p,a.side,s.march_mix(a))
		if not route:continue
		var plan=march.forecast(s,a,route)
		if plan.costs.size()!=route.size():continue
		var uncertain=route.any(func(p):return not s.sight.seen(p))
		options.append({id=a.id,name=a.names[0],days=plan.days,cost=plan.ticks,uncertain=uncertain})
	options.sort_custom(func(a,b):return a.cost<b.cost if a.days==b.days else a.days<b.days)
	return options.slice(0,2)

func offer_defense(g):
	var s=g.sim
	if active or s.event or g.panel or s.state.ends or s.state.get("defense_review",-1)==s.state.day:return false
	defenses=defense_checks(s)
	s.state.defense_review=s.state.day
	if not defenses:return false
	for row in defenses:
		var town=s.cities[row.p]
		row.supply_days=ceili(float(row.food)/s.war.consumption(s,town))
		row.relief=relief_options(s,town)
	g.hud.council.warning_page=0
	g.hud.buttons=[]
	g.panel="守城告急"
	return true

var siege_id=-1
func offer_siege(g):
	var s=g.sim
	if not check_sieges or active or s.event or g.panel or s.state.ends:return false
	var ids=s.war.notices(s)
	check_sieges=not ids.is_empty()
	if not ids:return false
	siege_id=ids[0]
	if auto_focus:focus_at(g,s.armies[siege_id].block,siege_id)
	g.panel="围城就绪"
	g.hud.buttons=[]
	return true

func start(g,repeat_days=false):
	var s=g.sim
	if active or s.event or s.state.ends or g.panel or offer_defense(g) or offer_siege(g) or offer_food(g):return
	g.leave_map()
	g.hidden=false
	g.middle=false
	g.drag=null
	g.follow=false
	g.hud.buttons=[]
	if report_day!=s.state.day:
		reports=[]
		cursor=-1
	report_day=s.state.day
	observe(s)
	active=true
	finishing=s.marching()
	until_day=s.state.day+(5 if repeat_days else 1)
	budget=0.
	remaining=s.cfg.initial.daySeconds-s.state.clock
	start_count=s.total(s.player)
	summary=""
	if auto_focus and g.selected and g.selected[0] in s.armies:
		var a=s.armies[g.selected[0]]
		if a.path or a.voyage:g.follow=true
func interrupt(g):
	var e=g.sim.event
	if active:until_day=g.sim.state.day+int(remaining>0.)
	if not active or auto_focus:focus_at(g,e.p,e.get("id",-1))
func remember(s):
	var e=s.event
	if not active and report_day!=s.state.day:
		reports=[]
		cursor=-1
		report_day=s.state.day
	reports.append({p=e.p,id=e.get("id",-1),note=e.note,report=e.duplicate(true)})
	s.msg(e.note)

func replay(g,report):
	g.sim.event=report.duplicate(true)
	g.sim.event.list_page=0
	g.sim.event.replay=true

func advance(g,dt):
	var s=g.sim
	if s.event or s.state.ends:return
	if not active:
		if offer_defense(g) or offer_siege(g) or offer_food(g):return
		if not s.marching():
			player_time=0.
			return
		player_time+=minf(dt,.2)*3.
		while player_time>=STEP and s.marching():
			player_time-=STEP
			s.play_step(STEP,"player")
			if s.event:
				player_time=0.
				interrupt(g)
				return
		return
	budget+=minf(dt,.2)*(24. if fast else 5.)
	while active and not s.event:
		if finishing:
			if s.marching():
				if budget<STEP:return
				budget-=STEP
				s.play_step(STEP,"player")
				if s.event:
					budget=0.
					interrupt(g)
					return
				continue
			finishing=false
			g.follow=false
		if remaining<=0.000001 or s.state.ends:
			if not s.state.ends:
				publish(g)
				s.state.food_alert_day=s.state.day
				g.archives.autosave(g)
			var todo=pending(s)
			var dangers=threats(s)
			var besieged=[]
			for city in s.cities.values():
				if city.side!=s.player:continue
				var attacker=s.war.current(s,city)
				if attacker and attacker.elapsed==0:besieged.append(city)
			if besieged:
				var first=besieged[0]
				var warning=first.title+"遭围攻 · "+s.war.countdown(s.war.current(s,first))
				if besieged.size()>1:warning+=" · 共 %d 处新围城"%besieged.size()
				s.msg(warning)
				if auto_focus:focus_at(g,first.p)
			var hungry=food_checks(s)
			var wages=s.economy.payroll(s,s.player)
			var captives=s.prisoners()
			check_sieges=not s.war.notices(s).is_empty()
			var low_gate=s.state.get("gate_warning_day",-1)==s.state.day
			if not low_gate and not s.arrivals() and s.state.get("last_convoy_loss",-2)<s.state.day-1 and not check_sieges and not s.alliance.pending(s) and not captives and s.state.day<until_day and not wages.days and not todo and not hungry and not besieged and not defense_checks(s) and not dangers and not s.state.ends and not reports:
				observe(s)
				remaining=s.cfg.initial.daySeconds
				finishing=s.marching()
				continue
			active=false
			g.follow=false
			g.hud.buttons=[]
			summary="据点 %+d    战报 %d    受威胁 %d"%[s.total(s.player)-start_count,reports.size(),dangers.size()]
			if not s.state.ends and s.alliance.pending(s):
				g.diplomacy.open(g)
				return
			if not s.state.ends and captives:
				g.panel="处置俘将"
				g.chosen=""
				g.execution=""
				g.page=0
				return
			if offer_defense(g) or offer_siege(g) or offer_food(g):return
			if not s.state.ends and not besieged:
				if dangers:
					if auto_focus:focus_at(g,dangers[0])
					s.msg(s.cities[dangers[0]].title+" 周边敌情  ·  K 查看")
				elif wages.days:s.msg(s.economy.payroll_summary(wages))
				elif low_gate:s.msg(s.state.gate_warning_note)
				elif auto_focus and todo:next(g,true)
				elif auto_focus and reports:review(g,false)
			return
		var delta=minf(remaining,STEP)
		if budget<delta:return
		budget-=delta
		remaining-=delta
		s.play_step(delta,"ai")
		if s.event:
			budget=0.
			interrupt(g)
			return

var auto_focus=false
var agenda=[]
var tab=0
func tasks(s):
	var rows=[]
	var wages=s.economy.payroll(s,s.player)
	if wages.days:rows.append({category="欠饷",body=s.economy.payroll_summary(wages),p=s.home(),id=-1})
	for p in threats(s):
		var block=s.war.current(s,s.cities[p])
		if block:
			rows.append({category="告急",body=s.cities[p].title+" · "+s.war.countdown(block),p=p,id=-1})
			continue
		var direct=s.armies.values().any(func(a):return s.sight.army(s,a) and a.side!=s.player and a.get("objective",-1)==p)
		rows.append({category="告急" if direct else "邻近",body=s.cities[p].title+(" 正遭敌军进攻" if direct else " 周边出现敌军"),p=p,id=-1})
	for alert in food_checks(s):
		var a=s.armies[alert.id]
		rows.append({category="缺粮",body=a.names[0]+"部 "+s.supply_hint(a),p=a.p,id=a.id})
	for a in pending(s):
		rows.append({category="待命",body=a.names[0]+"部   "+str(a.men)+" 兵，等待军令",p=a.p,id=a.id})
	for c in s.cities.values():
		if c.side!=s.player or s.war.current(s,c):continue
		if c.type=="gate":
			var left=s.economy.gate_turns(c,s.economy.raw_ledger(s,c))
			if left<0:continue
			if c.grain>0 and left<=8:rows.append({category="缺粮",body=c.title+"余粮可供 %d 回合，请调运粮食"%left,p=c.p,id=-1})
		if c.grain==0:rows.append({category="民生",body=c.title+("缺粮，请调运粮食" if c.type=="gate" else "缺粮，预备兵停止补充"),p=c.p,id=-1})
	return rows
func open_agenda(g,section=0):
	g.hidden=false
	g.panel="军务"
	g.page=0
	tab=section
	if section==4:
		agenda=g.sim.arrivals(false)
		g.sim.read_arrivals()
		return
	if section==3:
		agenda=[]
		var s=g.sim
		if s.sight.enabled:
			for r in contacts(s):
				agenda.append({category=r.category,body="%s军  %s   %d 兵    %s"%[s.side_name(r.side),r.name,r.men,r.desc],p=r.p,id=r.id})
			return
		for side in s.cfg.starts:
			if side==s.player or side in s.state.defeated:continue
			var count=0
			for a in s.armies.values():
				if a.side!=side or not a.has("objective"):continue
				var goal=s.cities[a.objective]
				var info="%s军  %s   %d 兵    %s → %s    余 %d 格"%[s.side_name(side),a.names[0],a.men,s.cities[a.origin].title,goal.title,a.path.size()]
				agenda.append({category="来袭" if goal.side==s.player else "出征",body=info,p=a.p,id=a.id})
				count+=1
			if count==0:
				var why=s.state.get("ai_status",{}).get(side,"等待回合结算")
				if why in ["已出征","在外部队已达上限"]:why="已收兵，等待下次调度"
				agenda.append({category=s.side_name(side)+"军",body=why,p=-1,id=-1})
		return
	agenda=tasks(g.sim) if section==0 else g.sim.state.get("bulletins",[]).filter(func(r):return (r.category=="内政")==(section==2))
func jump(g,i):
	if i<0 or i>=agenda.size():return
	var r=agenda[i]
	if r.p<0:return
	g.panel=""
	g.carts.selected=null
	var a=g.sim.armies.get(r.id)
	var current=(tab==0 or tab==4 or r.has("arrival_until")) and a and a.side==g.sim.player
	if r.has("cart_id"):
		var t=g.sim.freight.find(g.sim,r.cart_id)
		if t:
			focus_at(g,t.p)
			g.carts.choose(g,t.id)
			g.sim.msg(r.body)
			return
	focus_at(g,a.p if current else r.p,r.id if current else -1)
	if r.has("report"):replay(g,r.report);return
	if tab==0 and r.category in ["空缺","民生"]:g.administration(r.p)
	else:g.sim.msg(r.body)

# Snapshot each AI phase. A unit can finish a siege and disappear before planning resumes.
const WATCH=5
var previous={}
var folded=false
var nearby_cache={}
func observe(s):
	s.sight.refresh(s)
	previous={}
	s.scouting={}
	for a in s.armies.values():
		if a.side!=s.player and s.sight.army(s,a):
			a.scout_steps=0
			previous[a.id]={p=a.p,pos=a.pos,men=a.men,name=a.names[0],side=a.side}
func nearby(s,p):
	# Count local ferry links in threat range, but exclude long port voyages.
	if nearby_cache.has(p):return nearby_cache[p]
	# A ship may be midway across a river, outside the land graph.
	# Measure its proximity on the map, without inferring a landing route.
	var offshore=not s.graph.has_point(p)
	var q=[p]
	var steps={}
	steps[p]=0
	var found=[]
	for k in q:
		var d=steps[k]
		if k in s.cities and s.cities[k].side==s.player:
			found.append([k,d])
			continue
		if d>=WATCH:continue
		for j in s.links[k] if offshore else s.graph.get_point_connections(k):
			if steps.has(j) or (not offshore and not s.legal(j)):continue
			steps[j]=d+1
			q.append(j)
	nearby_cache[p]=found
	return found
func rank_notice(a,b):
	if a.rank!=b.rank:return a.rank<b.rank
	if a.distance!=b.distance:return a.distance<b.distance
	if a.men!=b.men:return a.men>b.men
	return a.id<b.id
func contacts(s):
	s.sight.refresh(s)
	nearby_cache={}
	var rows=[]
	for a in s.armies.values():
		if a.side==s.player or s.at_peace(s.player,a.side) or not s.sight.army(s,a):continue
		var goal=a.get("objective",-1)
		var target=s.cities.get(goal) if s.sight.seen(goal) else null
		var hostile=target!=null and target.side==s.player
		var tile=s.sight.tile(s,a) if s.sight.enabled else a.p
		var close=nearby(s,tile)
		var city=goal if hostile else -1
		var distance=a.path.size() if hostile else 999
		var rank=3
		var label="行军"
		if hostile:
			rank=0 if distance<=WATCH else 2
			label="告急" if distance<=WATCH else "来袭"
		if close and not hostile:
			city=close[0][0]
			distance=close[0][1]
			rank=1
			label="邻近"
		var desc="目标"+target.title if target else ("行军中" if s.sight.enabled and a.path else "野外驻留")
		var alert=""
		if rank==1:alert="距%s %d格"%[s.cities[city].title,distance]
		elif hostile:alert="攻向%s  余%d格"%[target.title,distance]
		elif target:desc+="  余%d格"%a.path.size()
		rows.append({id=a.id,p=tile,side=a.side,name=a.names[0],men=a.men,category=label,city=city,distance=distance,rank=rank,alert=alert,desc=desc,goal=goal if hostile else -1,close=close})
	rows.sort_custom(rank_notice)
	return rows
func publish(g):
	var s=g.sim
	var rows=contacts(s)
	for r in rows:
		var a=s.armies[r.id]
		var prior=previous.get(r.id)
		var action=""
		if not prior:
			var origin=s.cities.get(a.get("origin",a.p))
			action="发现敌军" if s.sight.enabled else (origin.title if origin else "")+"出征"
		else:
			var moved=prior.pos.distance_to(a.pos)>.01 or prior.p!=a.p
			action="原地驻留"
			if moved:
				var steps=a.get("scout_steps",0)
				action="推进%d格"%steps if steps else "行军中"
			if s.scouting.has(a.id) and s.sight.seen(s.scouting[a.id].get("p",a.p)):action=s.scouting[a.id].action
		r.action=action
		if r.rank==3:r.category="出征" if not prior else "行动"
		if r.rank==1:r.desc+="  ·  "+r.alert
		elif r.goal>=0:r.desc=r.alert
		r.erase("close")
	for id in previous:
		if s.armies.has(id):continue
		var old=previous[id]
		var outcome=s.scouting.get(id,{})
		var p=outcome.get("p",old.p)
		var important=outcome.get("own",false)
		if not important and not s.sight.seen(p):continue
		var status=outcome.get("action","已收兵" if old.side not in s.state.defeated else "势力覆灭")
		rows.append({id=id,p=p,side=old.side,name=old.name,men=outcome.get("men",old.men),rank=-1 if important and status=="攻克" else 2 if important else 4,distance=998,city=p if important else -1,category="失守" if important and status=="攻克" else "战况",action=status,alert="",desc=outcome.get("place","上回合位置"),goal=-1})
	for r in rows:
		var u=s.heroes[r.name]
		r.hp=g.hud.health(u)
		r.energy=roundi(100.*g.hud.stamina(u)/u.max_energy)
		if r.action.ends_with("出征") and rows.any(func(other):return other.id!=r.id and other.name==r.name):
			r.action=r.action.trim_suffix("出征")+"再出征"
	rows.sort_custom(rank_notice)
	var days=s.state.get("scout_days",[])
	days.push_front({day=s.state.day,rows=rows})
	if days.size()>5:days.resize(5)
	s.state.scout_days=days
	folded=false
func latest(s):
	var days=s.state.get("scout_days",[])
	return days[0].rows if days else []
func open_scout(g):
	g.hidden=false
	g.panel="敌情"
	g.page=0
	scout_day=0
var scout_day=0
func scout_jump(g,index,city=false):
	var days=g.sim.state.get("scout_days",[])
	if scout_day>=days.size() or index<0 or index>=days[scout_day].rows.size():return
	var r=days[scout_day].rows[index]
	var dest=r.city if city and r.city>=0 else r.p
	g.hud.buttons=[]
	g.panel=""
	focus_at(g,dest)
	g.sim.msg("%s军 %s  ·  %s  %s"%[g.sim.cfg.factions[r.side],r.name,r.action,r.desc])
