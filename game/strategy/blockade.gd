extends RefCounted

const POP=[0,30000,80000,145000,225000]
const LABEL=["村寨","小城","郡城","大城","都城","港口","关隘"]
const WALL=[40,60,75,90,100,50,100]
const DEF=[15,25,35,45,50,15,60]
const DAYS=[1,2,3,4,5,1,4]
const COST=[100,250,200,300,400,600,800]

func tier(c):
	return 5 if c.type=="port" else 6 if c.type=="gate" else c.level-1

func update(c,initial=false):
	if c.type=="city":
		if initial:c.level=1
		while c.level<5 and c.pop>=POP[c.level]:c.level+=1
		while c.level>1 and c.pop*10<POP[c.level-1]*9:c.level-=1
	c.wall=mini(c.wall,WALL[tier(c)])

func bonus(c):
	var t=tier(c)
	return DEF[t]*.01*c.wall/WALL[t]

func days(c,mix,men):
	var pct=mix[6]*100/maxi(men,1)
	return maxi(1,DAYS[tier(c)]-(3 if pct>=20 else 2 if pct>=10 else 1 if pct>=5 else 0))

func equipment(mix,old=[]):
	var cost=0
	for i in 7:cost+=COST[i]*maxi(0,mix[i]-(old[i] if old else 0))
	return ceili(cost*.001)

func minimum(c):
	return maxi(1000,ceili(c.guard*.5)) if c.guard else 0

func current(s,c):
	var a=s.armies.get(c.get("besieger",-1))
	if not a or a.get("block",-1)!=c.p or a.side==c.side or s.at_peace(a.side,c.side):return null
	return a

func clear(s,a):
	if not a.has("block"):return
	s.revision+=1
	var c=s.cities[a.block]
	if c.get("besieger")==a.id:c.erase("besieger")
	for key in ["block","need","elapsed","ready","landing_siege"]:a.erase(key)
	a.mode="待命"

func cancel(s,a):
	var landing=a.get("landing_siege",false)
	clear(s,a)
	if (landing or a.voyage) and a.side==s.player:
		a.voyage=[a.port]
		a.erase("local_ferry")
		a.mode="返航"
	elif a.side!=s.player:s.peace.cancel(s,a)
	else:s.stop(a)

func start(s,a,c,landing=false):
	if current(s,c) or a.men<minimum(c) or a.grain<=0:
		if a.side==s.player:s.msg("已有围城部队" if current(s,c) else "围城至少需 %d 兵并携带军粮"%minimum(c))
		if landing:
			a.voyage=[a.port]
			a.erase("local_ferry")
		cancel(s,a)
		return
	s.stop(a)
	a.erase("station")
	a.camp=false
	if c.side==s.player:s.notify_attack(a.side,c.p,a.id)
	a.block=c.p
	a.elapsed=0
	a.need=days(c,s.corps.sync(a),a.men)
	if a.need<DAYS[tier(c)]:s.state.reduced=s.state.get("reduced",0)+1
	a.mode="围城"
	a.landing_siege=landing
	c.besieger=a.id
	if s.player in [a.side,c.side]:s.bulletin(c.p,"围城","%s围攻%s，准备 %d 回合"%[a.names[0],c.title,a.need],a.id)
	s.revision+=1
	s.state.sieges=s.state.get("sieges",0)+1

func remaining(a):return maxi(0,a.need-a.elapsed)

func estimate(s,a,c,early):
	var line=s.economy.line(s,c)
	var atk=s.economy.army_force(s,a,c)*s.growth.factor(s.growth.best(s,a.names))
	var def=line.power*s.growth.factor(line.plan)*c.guard/maxi(1,line.men)
	return s.economy.odds(atk*(1.-.1*remaining(a) if early else 1.),def,a.men,c.guard)

func launch(s,a):
	if not a.has("block") or s.event:return
	var c=s.cities[a.block]
	if not current(s,c) or a.men<minimum(c) or a.grain<=0:
		cancel(s,a)
		return
	var left=remaining(a)
	var landing=a.landing_siege
	clear(s,a)
	a.rush=left
	if left:s.state.rushes=s.state.get("rushes",0)+1
	if a.side==s.player:
		s.contact(a,c.p,-1,true)
		if landing and s.event:s.event.landing=true
	elif not s.regent.offer(s,a,c.p):s.regent.siege(s,a,c)

func process_ready(s):
	if s.event:return
	for a in s.armies.values():
		if a.get("ready",false) and a.id in s.armies:
			launch(s,a)
			if s.event:return

func tick(s):
	for a in s.armies.values():
		if not a.has("block") or a.id not in s.armies:continue
		var c=s.cities[a.block]
		if not current(s,c) or a.men<minimum(c) or not a.grain:
			cancel(s,a)
			continue
		if a.get("ready",false):continue
		a.elapsed+=1
		c.wall=maxi(0,c.wall-2)
		if remaining(a)==0 or not c.guard:a.ready=true
		elif a.side!=s.player:
			var low=a.grain<=remaining(a)*s.economy.ration(a,s)
			var odds=estimate(s,a,c,true)
			var capital=s.cities[s.by_id[s.cfg.starts[a.side].capital]]
			if capital.side==a.side and current(s,capital) and odds<50:
				cancel(s,a)
				continue
			var relief=s.armies.values().any(func(b):return b.side==c.side and s.point(b.p).distance_to(s.point(c.p))<50)
			if odds>=80 or ((low or relief) and odds>=52):a.ready=true
			elif low or (odds<25 and relief):
				cancel(s,a)
				continue
		if c.side!=s.player and not a.get("ready",false) and c.guard>a.men*1.35:
			sortie(s,c)
	process_ready(s)

# A sortie uses the city garrison, never a second siege or a city damage roll.
func sortie(s,c):
	var a=current(s,c)
	if not a or not c.guard or c.get("sortie_day",-1)==s.state.day:return
	c.sortie_day=s.state.day
	var line=s.economy.line(s,c)
	var force=line.power/(1.+bonus(c))*s.growth.factor(line.plan)
	var enemy=s.economy.army_force(s,a)*s.growth.factor(s.growth.best(s,a.names))
	var odds=s.economy.odds(force,enemy,line.men,a.men)
	var win=odds>=80 or s.rng.randi_range(1,100)<=odds
	var lost=mini(line.men-1,ceili(a.men*.24)) if win else ceili(line.men*s.rng.randf_range(.5,1.))
	var kill=mini(a.men-1,ceili(a.men*.65)) if win else mini(a.men-1,ceili(line.men*.22))
	var report={win=win,own=line.men,other=a.men,left=line.names,right=a.names.duplicate(),lost=lost,kill=kill,title=c.title+"出击",p=c.p,fates={},plan=line.plan,enemy_plan=0}
	c.guard-=lost
	a.men-=kill
	s.corps.sync(a)
	s.corps.sync(c)
	s.chronicle(report,c.side,a.side)
	s.state.ai_battles+=1
	if win or a.men<minimum(c):
		s.state.breakouts=s.state.get("breakouts",0)+1
		cancel(s,a)
	elif not c.guard:
		a.ready=true
		if a.side!=s.player:launch(s,a)
	if s.player in [a.side,c.side]:
		s.msg(c.title+("出击成功，围城解除" if win else "出击失利，残兵退城"))

func damage(s,c,a,won,deaths):
	var pop=c.pop
	var lv=c.level
	var wall=c.wall
	var rush=a.get("rush",0)>0
	var factor=(8 if rush else 5) if won else 1
	var floor_pop=c.get("population_floor",ceili(s.economy.limits(c).pop*.2))
	c.pop-=mini(maxi(0,pop-floor_pop),deaths*factor)
	c.wall=maxi(0,c.wall-((40 if rush else 30) if won else 10))
	update(c)
	a.erase("rush")
	return "人口 %d→%d（−%d）  Lv.%d→%d  城防 %d→%d"%[pop,c.pop,pop-c.pop,lv,c.level,wall,c.wall]
