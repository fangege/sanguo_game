extends RefCounted
# Tactical coordinates use X and Z in the ground plane. Fixed 30 Hz steps.
const LIMIT=Vector2(80,50)
const LABEL=["甲士","弓手","轻骑","主将"]
class Fighter:
	var style="v1"
	var fallback_until=0.
	var recovered=false
	var flank=false
	var checkpoint=Vector2.INF
	var yielding=false
	var passage=INF
	var ammo=0
	var branch=0
	var source=-1
	var count=100
	var allied=false
	var active=false
	var arrival=0.
	var id:int
	var side:int
	var role:int
	var hero=""
	var primary=false
	var lead=0
	var resolve=70.
	var escaped=0
	var captain=-1
	var direct=false
	var command_bonus=Vector2.ZERO
	var p:Vector2
	var face:Vector2
	var goal:Vector2
	var mode="guard"
	var orders=[]
	var focus=-1
	var target=-1
	var hp:float
	var cap:float
	var speed:float
	var reach:float
	var power:float
	var reload=0.
	var casting=0.
	var swing=0.
	var flash=0.
	var moving=false
	var stride=0.
	var buff=0.
	var level=1
	var xp=0
	var path_seed=0
	var earned=0
	var labels=[]
	var effects=[]
	var skills=[]
	var cool=[0.,0.,0.,0.]
	var auto=[false,false,false,false]
	var valor=70
	var advance=0.
	var ward=0.
	var haste=0.
	var burn=0.
	var slow=0.
	var weak=0.
	var rooted=0.
	var origin:Vector2
	var route=0.
	var mana=100.
	var wisdom=70
	var fallen=0.
	var radius=.49
var talents=preload("res://game/shared/talents.gd").new()
var barrier=0.
var width=3.4
var gap=6.
var gate=0.
var gate_max=0.
var wall_team=1
var live=[]
var units=[]
var ammo_limit=0
var control=0.
var breached=false
var post=Vector2.ZERO
var forces_live=[[],[]]
var commanders=[0,0]
const Lead=preload("res://game/shared/leadership.gd")
var alive=[0,0]
var soldiers=[0,0]
var routed=[0,0]
var army_bonus=[1.,1.]
var pressure_at=5.
var totals=[0,0]
var men=[0,0]
var forces=[0.,0.]
var names=[[],[]]
var factions=["shu","wei"]
var kinds=["普通步兵","普通步兵"]
var elapsed=0.
var result={}
var missiles=[]
var pulses=[]
var arena="演武场"
var tick=0
var siege=false
var defending=false
var ranks=[]
var reserves=[[],[]]
var present=[0,0]
var brought=[0,0]
const MAX_ACTIVE=100
var think_interval=12
var policy=preload("res://game/battle/realtime_ai.gd").new()
var spec={}
const Protocol=preload("res://game/shared/contract.gd")
func setup(request,brain=null):
	if brain!=null:policy=brain
	spec=request.duplicate(true)
	think_interval=[24,12,9,6][spec.get("difficulty",1)]
	ammo_limit=spec.ammo
	siege=spec.siege
	defending=spec.defending
	factions=spec.factions
	arena=spec.arena
	names=spec.names
	var groups=spec.groups
	if siege:
		wall_team=0 if defending else 1
		barrier=-23. if defending else 23.
		post=Vector2(barrier+signf(barrier)*26.,0.)
		width=1.45
		gap=6.5
		gate_max=maxf(1.,spec.gate_hp)
		gate=spec.gate_hp
		breached=gate<=0
		for id in [-3,-2,-1,1,2,3]:walls[id]=gate*2.
	for group in groups:
		var side=group.side
		var dir=1-2*side
		var wave=[]
		var count=Protocol.total(group.mix)
		if group.index<0:men[side]=count
		var row=0
		var riders=0
		for branch in [1,2,0,4,5,3,6,-1]:
			var size=group.names.size() if branch==-1 else ceili(group.mix[branch]/100.)
			for i in size:
				var u=Fighter.new()
				u.side=side
				u.style=group.get("ai",{}).get("style","v1")
				u.branch=branch
				if branch==6:u.ammo=ammo_limit
				if branch==-1 and group.index<0:commanders[side]+=1
				u.source=group.index if group.index>=0 else -1-side
				u.allied=side==0 and group.index>=0
				u.id=units.size()
				u.face=Vector2(dir,0)
				u.role=3 if branch==-1 else 2 if branch in [4,5] else 1 if branch in [3,6] else 0
				if u.role==3:
					u.hero=group.names[i]
					u.primary=group.index<0 and i==0
					u.lead=Lead.effective(spec.heroes[u.hero])
					u.style=group.get("ai",{}).get("officers",{}).get(u.hero,u.style)
					u.count=0
					u.wisdom=spec.heroes.get(u.hero,{"wit":85,"energy":100,"war":76}).wit
					u.mana=clampf(spec.heroes.get(u.hero,{"wit":85,"energy":100,"war":76}).energy,0,100)
					u.valor=spec.heroes.get(u.hero,{"war":76}).war
					talents.init(spec.heroes[u.hero],u)
					u.p=Vector2(-dir*16,(i-(size-1)*.5)*3.)
					u.cap=238.
					u.power=13.+spec.heroes.get(u.hero,{"wit":85,"energy":100,"war":76}).war*.12
					u.radius=.85
					u.speed=4.3
					u.reach=2.38
				else:
					soldiers[side]+=1
					u.count=mini(100,group.mix[branch]-100*i)
					equip(u,branch)
					var col=row%12
					u.p=Vector2(-dir*(10.8+floori(row/12.)*1.83),(col-5.5)*1.69)
					if u.role==1:u.p.x-=dir*3
					if u.role==2:
						u.p=Vector2(-dir*(9.+(floori(riders/2.)%10)*1.86),(1 if riders%2 else -1)*(11.+1.8*floori(riders/20.)))
						riders+=1
					row+=1
				if group.index>=0:
					var axis=Vector2.RIGHT.rotated(group.angle)
					u.p=(axis*Vector2(68,41)+Vector2(-axis.y,axis.x)*(wave.size()%11-5)*1.54-axis*floori(wave.size()/11.)*1.66).clamp(-LIMIT,LIMIT)
					u.arrival=2.+group.index*.35
					if siege:u.p.x=-dir*(56.+float(u.id%11))
				else:
					u.p.x-=dir*25.
					u.p.y*=1.48
				u.p=constrain(u.p)
				u.goal=u.p
				var f=clampf(sqrt(group.get("rts_power",group.power)),.72,1.95)
				u.cap*=f
				u.hp=u.cap
				u.power*=.58*f
				u.reload=.04*(i%9)
				if u.side or u.allied:
					u.mode="attack"
					u.goal=Vector2(dir*42,u.p.y*.38)
					if u.role==2 and not siege:
						u.mode="move"
						u.flank=true
						u.goal=Vector2(dir*12,29 if u.p.y>0 else -29)
						u.orders.append(["attack",Vector2(dir*42,u.p.y*.25),-1])
				if siege and side==wall_team and (side or u.allied):
					u.orders.clear()
					u.mode="guard"
					u.goal=u.p
					if u.role==1 and group.index<0:
						u.p.x=barrier-dir*(4.+i%3)
						u.goal=u.p
				units.append(u)
				if u.hero:wave.push_front(u)
				else:wave.append(u)
				totals[side]+=1
		ranks.append(wave)
	alive=totals.duplicate()
	# Interleave categories and detachments so large armies cannot starve support waves.
	for wave in ranks:
		wave.sort_custom(func(a,b):return (a.id%11 if not a.hero else -1)<(b.id%11 if not b.hero else -1))
	var pending=true
	while pending:
		pending=false
		for wave in ranks:
			if wave:
				pending=true
				var u=wave.pop_front()
				reserves[u.side].append(u)
	deploy()
	refresh_orders()

# Tactical proximity is sampled with deployment, never at render frequency.
func refresh_orders():
	var leaders=[[],[]]
	var influence=[0.,0.]
	for u in live:
		if not u.hero or u.hp<=0 or u.weak>0 or u.lead<=0:continue
		leaders[u.side].append(u)
		influence[u.side]+=Lead.points(u.lead,u.primary,u.source>=0)
	for side in 2:
		army_bonus[side]=1.+minf(30.,influence[side])*.005
	for u in live:
		if u.hero or u.hp<=0:continue
		u.captain=-1
		u.direct=false
		u.command_bonus=Vector2.ZERO
		if u.weak>0:continue
		var best=-1
		for h in leaders[u.side]:
			var d=h.p.distance_squared_to(u.p)
			if d>144. or blocked(h.p,u.p):continue
			var direct=d<=25. and h.source==u.source
			var weight=h.lead+(200 if direct else 0)
			if weight<=best:continue
			best=weight
			u.direct=direct
			u.captain=h.id
			var ranks=spec.heroes[h.hero].get("mastery",[])
			u.command_bonus=Lead.bonus(h.lead,direct,ranks[u.branch] if ranks.size()==7 else 0)

func factor(u,attack):
	if u.hero:return 1.
	var order=u.command_bonus.x if attack else u.command_bonus.y
	return (1.+order*.01)*Lead.factor(u.resolve)*army_bonus[u.side]

func shift(u,amount):
	if not u or u.hero or u.hp<=0 or not u.active:return
	var lead=units[u.captain].lead if u.direct and u.captain>=0 and units[u.captain].hp>0 else 0
	u.resolve=Lead.adjust(u.resolve,amount,lead)
	if u.resolve>0:return
	u.escaped=ceili(u.count*clampf(u.hp/u.cap,0.,1.))
	routed[u.side]+=u.escaped
	u.hp=0.
	# Let the normal dead-unit sweep retire the model without a death animation.
	u.fallen=1.35
	alive[u.side]-=1
	present[u.side]-=1
	soldiers[u.side]-=1
	pulses.append([u.p,u.side,.8,2.,"破门","溃退"])
	for friend in forces_live[u.side]:
		if friend.hp>0 and friend.p.distance_squared_to(u.p)<=25.:shift(friend,-8)

func morale_tick():
	if elapsed<pressure_at:return
	pressure_at=elapsed+5.
	for u in live:
		if u.hero or u.hp<=0:continue
		var crowd=0
		for v in forces_live[1-u.side]:
			if v.hp<=0 or v.hero or v.p.distance_squared_to(u.p)>16. or blocked(v.p,u.p):continue
			crowd+=1
			if crowd==3:
				shift(u,-5)
				break

func gate_fell():
	for u in forces_live[1-wall_team]:shift(u,10)

func deploy():
	for side in 2:
		var j=0
		while j<reserves[side].size() and present[side]<MAX_ACTIVE:
			var u=reserves[side][j]
			if u.arrival>elapsed:
				j+=1
				continue
			reserves[side].remove_at(j)
			if u.source<0 and (brought[side]>=MAX_ACTIVE or u.p.x*signf(u.face.x)<-77.):
				u.p=Vector2(74 if side else -74,(u.id%17-8)*1.6)
				if not side:
					u.mode="attack"
					u.goal=Vector2(0,u.p.y)
			u.active=true
			live.append(u)
			forces_live[u.side].append(u)
			brought[side]+=1
			present[side]+=1
func own():
	return forces_live[0].filter(func(u):return not u.allied and u.active and u.hp>0)
func assign(u,order):
	u.origin=u.p
	u.passage=INF
	u.yielding=false
	u.checkpoint=Vector2.INF
	u.mode=order[0]
	u.goal=order[1]
	u.focus=order[2]
	u.target=-1
const SHAPES=["方阵","横阵","纵队"]
var formation=0
func line_rank(u):
	if u.branch==1:return 0
	if u.role==0:return 1
	if u.role==2:return 2
	if u.hero:return 3
	return 5 if u.branch==6 else 4

func slots(group,dest,append=false):
	var squad=group.filter(func(u):return u.hp>0 and u.side==0 and u.active and not u.allied)
	var plan=[]
	if not squad:return plan
	var center=Vector2.ZERO
	for u in squad:center+=u.orders.back()[1] if append and u.orders else u.goal if append else u.p
	var axis=(center/squad.size()).direction_to(dest)
	if axis.is_zero_approx():axis=Vector2.RIGHT
	var row=Vector2(-axis.y,axis.x)
	var cols=mini(squad.size(),ceili(sqrt(squad.size()*[1.45,4.2,.32][formation])))
	var rows=ceili(float(squad.size())/cols)
	# Move the footprint as a whole at the map edge, rather than stacking clamped slots.
	var extent=row.abs()*(cols-1)*.91+axis.abs()*(rows-1)*1.02
	dest=dest.clamp(-LIMIT+extent,LIMIT-extent)
	squad.sort_custom(func(a,b):
		if line_rank(a)!=line_rank(b):return line_rank(a)<line_rank(b)
		return a.p.dot(axis)>b.p.dot(axis))
	for j in rows:
		var line=squad.slice(j*cols,(j+1)*cols)
		line.sort_custom(func(a,b):return a.p.dot(row)<b.p.dot(row))
		for i in line.size():
			var point=dest+row*(i-(line.size()-1)*.5)*1.82+axis*((rows-1)*.5-j)*2.04
			plan.append([line[i],constrain(point)])
	return plan

func command(group,mode,dest=Vector2.ZERO,foe=-1,append=false):
	for slot in slots(group,dest,append):
		var u=slot[0]
		var order=[mode,u.p if mode in ["guard","hold"] else slot[1],foe]
		if append and u.mode in ["move","attack","focus","patrol","bombard"]:
			if u.orders.size()<24:u.orders.append(order)
		else:
			u.orders.clear()
			assign(u,order)
func next(u):
	if u.orders:assign(u,u.orders.pop_front())
	else:assign(u,["hunt" if (u.side or u.allied) else "guard",u.p,-1])
func divided(a,b):
	return (a.x-barrier)*(b.x-barrier)<=0.
# 0 is the gate. Signed indices run out from the gate along either wing.
const SPAN=14.5
var walls={}
func section(y):
	return 0 if absf(y)<=gap else int(signf(y))*mini(3,ceili((absf(y)-gap)/SPAN))
func middle(id):
	return 0. if not id else signf(id)*(gap+(absi(id)-.5)*SPAN)
func structure(id):
	return Vector2(barrier,middle(id))
func health(id):
	return gate if not id else walls[id]
func structure_name(id):
	if not id:return "城门"
	return ("北墙" if id<0 else "南墙")+str(absi(id))
func bombard(group,id,append=false):
	if not siege or defending or (id and not walls.has(id)) or health(id)<=0:return false
	var sent=false
	for u in group:
		if u.branch!=6 or u.ammo<=0 or u.side or u.allied or not u.active or u.hp<=0:continue
		var order=["bombard",structure(id),id]
		if append and u.mode in ["move","attack","focus","patrol","bombard"]:
			if u.orders.size()>=24:continue
			u.orders.append(order)
		else:
			u.orders.clear()
			assign(u,order)
		sent=true
	return sent
func spend_shot(u):
	if u.ammo<=0:return false
	u.ammo-=1
	return true
func launch(u,id):
	if not spend_shot(u):return
	u.reload=2.4
	u.swing=.39
	var dest=structure(id)
	var duration=maxf(.24,u.p.distance_to(dest)/15.)
	missiles.append([u.p,-1,duration,duration,u.power*factor(u,true)*7.,true,id])
func impact(id,damage):
	if health(id)<=0:return
	var hp=maxf(0.,health(id)-damage)
	if id:walls[id]=hp
	else:
		gate=hp
		if not hp:gate_fell()
	check_breach()
	var fx=[structure(id),1-wall_team,.85,2.2 if hp else 6.,"破门"]
	if not hp:fx.append(structure_name(id)+"已破")
	pulses.append(fx)
func blocked(a,b):
	if not siege or not divided(a,b):return false
	var t=(barrier-a.x)/(b.x-a.x) if not is_equal_approx(a.x,b.x) else 0.
	return health(section(lerpf(a.y,b.y,t)))>0
func lane(p):
	if not siege:return clampf(roundf(p.y/29.)*29.,-29.,29.)
	var best=0.
	var dist=absf(p.y) if gate<=0 else INF
	for id in walls:
		if walls[id]>0:continue
		var d=absf(p.y-middle(id))
		if d<dist:
			best=middle(id)
			dist=d
	return best
func solid(y):
	return health(section(y))>0 if siege else absf(y-lane(Vector2(0,y)))>gap
func constrain(p):
	p=p.clamp(-LIMIT,LIMIT)
	if absf(p.x-barrier)<width and solid(p.y):
		p.x=barrier+(-width if p.x<barrier else width)
	return p
func best_passage(a,to):
	var options=[-29.,0.,29.]
	if siege:
		options=[]
		if gate<=0:options.append(0.)
		for id in walls:
			if walls[id]<=0:options.append(middle(id))
	var best=0.
	var cost=INF
	for y in options:
		var entry=Vector2(barrier+signf(a.x-barrier)*width,y)
		var exit=Vector2(2*barrier-entry.x,y)
		var length=a.distance_to(entry)+to.distance_to(exit)
		if length<cost:
			cost=length
			best=y
	return best

func route_to(u,to):
	var a=u.p
	var dx=a.x-barrier
	if absf(dx)<width:
		u.passage=lane(a)
	elif is_inf(u.passage) or (tick+u.id)%30==0:
		u.passage=best_passage(a,to)
	var y=u.passage
	var room=gap-u.radius-.32
	# Preserve separate files inside a ford, even when the destination is far off axis.
	var offset=clampf((u.id%7-3)*1.31,-room,room)
	if absf(dx)>=width and absf(a.y-y)>room:
		return Vector2(barrier+signf(dx)*(width+1.),y+offset)
	return Vector2(barrier+signf(to.x-barrier)*(width+1.),y+offset)

func breach(u):
	var door=Vector2(barrier,clampf(u.p.y,-gap+.5,gap-.5))
	var delta=u.p.distance_to(door)
	if u.side==wall_team or u.mode=="hold":return true
	if delta>maxf(width+.85,u.reach+.7):return false
	u.face=u.p.direction_to(door)
	if u.branch==6:
		if u.reload<=0:launch(u,0)
		return true
	if u.branch==3:return true
	if u.reload<=0:
		u.swing=.39
		u.reload=1.5
		var intact=gate>0
		gate=maxf(0.,gate-gate_power(u)*factor(u,true))
		if intact and gate==0:gate_fell()
		check_breach()
		pulses.append([door,u.side,.85,1.5,"破门"])
	return true
func acquire(u):
	var bot=(u.side!=0 or u.allied) and u.mode!="hold"
	var reach=pow(maxf(u.reach,8.5 if u.mode in ["attack","patrol"] else 4.),2)
	if u.mode=="hunt" or (bot and elapsed>24.):reach=INF
	if u.mode=="hold":reach=u.reach*u.reach
	var best=INF
	u.target=-1
	for v in forces_live[1-u.side]:
		if v.hp<=0:continue
		var d=u.p.distance_squared_to(v.p)
		if d>reach:continue
		var score=d
		if bot:
			score=policy.target_cost(self,u,v,d)
		if score<best:
			best=score
			u.target=v.id

func tactics(u):
	policy.tactics(self,u)

func occupation(dt):
	if not breached:return
	var claim=[false,false]
	for u in live:
		if u.hp>0 and u.p.distance_squared_to(post)<=36.:claim[u.side]=true
	if claim[1-wall_team] and not claim[wall_team]:control+=dt
	elif not claim[1-wall_team]:control=maxf(0.,control-2.*dt)
	if control>=10.:
		finish(wall_team==1)
		result.reason="城内军旗失守" if defending else "占领城内军旗"

func hurt(v,dmg,source=null):
	if result or v.hp<=0:return
	if v.hero and v.effects[2]=="坚毅":dmg*=1.-.07*v.skills[2]
	var before=v.hp
	dmg/=factor(v,false)
	v.hp=maxf(0,v.hp-dmg*(.56 if v.ward>0 else 1.)*(1.35 if v.weak>0 else 1.))
	v.flash=.12
	if v.hp>0 and before-v.hp>before*.2:
		shift(v,-10)
		if v.escaped:shift(source,10)
		return
	if v.hp==0:
		shift(source,15 if v.hero else 10)
		if not v.hero:soldiers[v.side]-=1
		else:
			for friend in forces_live[v.side]:
				if friend.direct and friend.captain==v.id:shift(friend,-25)
				elif v.primary:shift(friend,-20)
			refresh_orders()
		for h in live:
			if h.hero and h.hp>0 and h.side!=v.side and h.p.distance_squared_to(v.p)<625:talents.gain(h,15 if v.hero else 3)
		alive[v.side]-=1
		present[v.side]-=1
		if v.hero and v.source<0:
			commanders[v.side]-=1
			if commanders[v.side]==0:
				finish(v.side==1)
				result.reason="敌方主将全部倒下" if v.side else "我方主将全部倒下"
func act(u,dt):
	u.moving=false
	if u.hp<=0:
		u.flash=maxf(0.,u.flash-dt)
		u.swing=0.
		u.casting=0.
		u.fallen+=dt
		return
	u.reload-=dt
	u.flash-=dt
	u.casting-=dt
	u.swing-=dt
	u.buff-=dt
	u.ward-=dt
	u.slow-=dt
	u.haste-=dt
	u.weak-=dt
	u.rooted-=dt
	if u.burn>0:
		u.burn-=dt
		if tick%15==0:hurt(u,5.)
		if result or u.hp<=0:return
	if u.hero:
		u.advance-=dt
		for k in 4:u.cool[k]=maxf(0,u.cool[k]-dt)
		u.mana=minf(100,u.mana+dt*1.1)
		if u.effects[2]=="养息":u.hp=minf(u.cap,u.hp+dt*u.skills[2])
		if (tick+u.id)%17==0:
			for k in policy.skill_order(u.style if u.side or u.allied else "v1"):
				if (u.side or u.allied or u.auto[k]) and talents.cast(self,u,k,true):break
	if result:return
	if (u.side or u.allied) and (tick+u.id)%think_interval==0:tactics(u)
	if u.branch==6 and u.ammo==0:
		# A spent formation can still reposition but must not chase or attack.
		u.target=-1
		while u.mode in ["bombard","focus","attack","hunt","patrol"]:
			if not u.orders:
				assign(u,["guard",u.p,-1])
				break
			assign(u,u.orders.pop_front())
		if u.mode!="move":return
	if u.mode=="bombard":
		if health(u.focus)<=0:
			next(u)
			return
		u.face=u.p.direction_to(u.goal)
		if u.p.distance_to(u.goal)<=u.reach:
			if u.reload<=0:launch(u,u.focus)
		elif u.rooted<=0:
			var move=u.speed*dt
			u.p=constrain(u.p+u.face*move)
			u.moving=true
			u.stride+=move*3.4
		return
	if u.fallback_until>elapsed and u.mode!="move":return
	if u.mode=="focus":
		if units[u.focus].hp<=0:next(u)
		else:u.target=u.focus
	if u.mode not in ["move","focus"] and ((tick+u.id)%6==0 or (u.target>=0 and units[u.target].hp<=0)):acquire(u)
	var aim=u.goal
	if u.target>=0:
		var v=units[u.target]
		aim=v.p
		var dist=u.p.distance_to(aim)
		if blocked(u.p,aim) and (u.role!=1 or u.side!=wall_team):dist=INF
		if dist<=u.reach:
			u.face=u.p.direction_to(aim)
			if u.reload<=0:
				u.reload=[1.15,1.65,1.25,1.05][u.role]
				u.swing=.39
				var dmg=u.power*factor(u,true)*(1.34 if u.buff>0 else 1.)
				if u.hero and u.effects[2]=="锐锋":dmg*=1.+.09*u.skills[2]
				if u.role==2 and u.route>4:dmg*=2.1
				if u.branch==2 and v.role==2:dmg*=1.85
				if u.branch==3 and v.branch==1:dmg*=.42
				if u.role==2 and v.role==1:dmg*=1.52
				if u.branch==6:
					if not spend_shot(u):return
					u.reload=3.36
				if u.role==1:missiles.append([u.p,v.id,maxf(.06,dist/19.),maxf(.06,dist/19.),dmg,u.branch==6,u.id])
				else:hurt(v,dmg,u)
				u.route=0
			return
	elif u.mode not in ["move","attack","patrol"]:return
	if u.mode=="hold" or u.rooted>0:return
	if u.mode=="move" and (tick+u.id)%30==0:
		u.yielding=u.checkpoint.distance_squared_to(u.p)<.36
		u.checkpoint=u.p
	if siege and gate>0 and divided(u.p,aim) and lane(u.p)==0. and breach(u):return
	if divided(u.p,aim) and (lane(u.p)!=lane(aim) or absf(u.p.y-lane(u.p))>gap or absf(aim.y-lane(u.p))>gap or (siege and solid(aim.y))):aim=route_to(u,aim)
	elif absf(u.p.x-barrier)<width and absf(u.p.y-lane(u.p))<gap and absf(aim.y-lane(u.p))>gap:
		aim=Vector2(barrier+signf(aim.x-barrier)*(width+.5),lane(u.p))
	if u.p.distance_to(aim)<.65 and aim==u.goal:
		if u.mode=="patrol" and not u.orders:
			var start=u.origin
			u.origin=u.goal
			u.goal=start
		else:next(u)
		return
	u.face=u.p.direction_to(aim)
	var step=u.speed*dt*(1.4 if u.haste>0 else 1.)*(.5 if u.slow>0 else 1.)
	step=minf(step,u.p.distance_to(aim))
	u.p=constrain(u.p+u.face*step)
	u.route+=step
	u.stride+=step*3.4
	u.moving=true
func step(dt):
	if result:return
	elapsed+=dt
	tick+=1
	if tick%6==0:
		deploy()
		refresh_orders()
		morale_tick()
	check_breach()
	if tick%30==0:
		for side in 2:forces_live[side]=forces_live[side].filter(func(u):return u.hp>0)
	for pulse in pulses:pulse[2]-=dt
	while pulses and pulses[0][2]<=0:pulses.pop_front()
	for i in range(missiles.size()-1,-1,-1):
		var shot=missiles[i]
		shot[2]-=dt
		if shot[2]<=0:
			if shot[1]==-1:
				impact(shot[6],shot[4])
				missiles.remove_at(i)
				continue
			var victim=units[shot[1]]
			var source=units[shot[6]] if shot.size()>6 else null
			hurt(victim,shot[4],source)
			if result:return
			if shot[5]:pulses.append([victim.p,victim.side,.85,2.2,"破门"])
			if shot[5]:
				for near in live:
					if near.active and near.side==victim.side and near!=victim and near.p.distance_squared_to(victim.p)<4.85:hurt(near,shot[4]*.44,source)
			missiles.remove_at(i)
	# Alternate priority for simultaneous engagements.
	for i in live.size():
		var actor=live[i if tick%2 else -1-i]
		if actor.active:act(actor,dt)
		if result:return
	var grid={}
	for u in live:
		if not u.active or u.hp<=0:continue
		var cell=Vector2i((u.p*.5).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				var key=cell+Vector2i(x,y)
				if not grid.has(key):continue
				for v in grid[key]:
					var d=u.p-v.p
					var r=u.radius+v.radius
					if u.side==v.side and not (u.yielding or v.yielding) and (u.moving or v.moving) and d.length_squared()<(r+.6)*(r+.6):
						var closing=(u.face if u.moving else Vector2.ZERO)-(v.face if v.moving else Vector2.ZERO)
						if d.dot(closing)<-.2:
							var tangent=Vector2(-closing.y,closing.x).normalized()
							var side_step=tangent*(.043 if d.dot(tangent)>=0 else -.043)
							if u.moving:u.p+=side_step
							if v.moving:v.p-=side_step
					if u.side==v.side and (u.mode=="move" or v.mode=="move"):r*=.56 if u.yielding or v.yielding else .76
					if d.length_squared()<r*r:
						var push=(d.normalized() if d!=Vector2.ZERO else Vector2.RIGHT)*(r-d.length())*.46
						var share=.5
						if u.side==v.side and u.moving!=v.moving:share=.6 if u.moving else .4
						u.p+=push*(2.*share)
						v.p-=push*(2.-2.*share)
		if not grid.has(cell):grid[cell]=[]
		grid[cell].append(u)
	for u in live:u.p=constrain(u.p)
	if siege:occupation(dt)
	if tick%30==0:live=live.filter(func(u):return u.hp>0 or u.fallen<2.)
	for side in 2:
		if routed[side] and not soldiers[side] and soldiers[1-side]>0:
			finish(side==1)
			result.reason="我军溃退" if side==0 else "敌军溃退"
			return
	if not alive[0] or not alive[1] or elapsed>=spec.seconds:finish(alive[0]>0 and (alive[1]==0 or (defending and elapsed>=spec.seconds)))
func finish(win,retreat=false):
	if result:return
	var survivors={}
	for group in spec.groups:survivors[group.slot]=[0,0,0,0,0,0,0]
	for u in units:
		if u.hero:continue
		if not survivors.has(u.source):survivors[u.source]=[0,0,0,0,0,0,0]
		var n=u.escaped if u.escaped else ceili(u.count*clampf(u.hp/u.cap,0,1))
		if retreat and u.source==-1:n=floori(n*.9)
		survivors[u.source][u.branch]+=n
	var left=survivors[-1].reduce(func(a,b):return a+b)
	var right=survivors[-2].reduce(func(a,b):return a+b)
	var prisoners={}
	if not retreat:
		var living=0
		for group in spec.groups:
			if group.side!=int(win):continue
			prisoners[group.slot]=survivors[group.slot].duplicate()
			living+=Protocol.total(prisoners[group.slot])
			survivors[group.slot].fill(0)
		if living==0:prisoners={}
	if not win and (defending or not retreat):left=0
	left=mini(men[0],maxi(left,int(win)))
	right=0 if win else mini(men[1],maxi(1,right))
	result=Protocol.result(spec,"rts",win,men[0]-left,men[1]-right)
	result.seconds=ceili(elapsed)
	result.withdraw=retreat
	if not retreat:result.routed=routed.duplicate()
	if prisoners:result.captured=prisoners
	for group in spec.groups:
		var n=left if group.slot==-1 else right if group.slot==-2 else Protocol.total(survivors[group.slot])
		if n!=Protocol.total(survivors[group.slot]):survivors[group.slot]=Protocol.portion(group.mix,n)
	result.survivors=survivors
	for u in units:
		if u.hero:result.officers[u.hero]={earned=u.earned,hp=u.hp,mana=u.mana}

func equip(u,branch):
	u.branch=branch
	u.radius=[.49,.53,.51,.46,.69,.76,.75][branch]
	u.cap=[72.,151.,108.,76.,105.,169.,85.][branch]*u.count*.01
	u.speed=[2.6,2.22,2.55,2.7,5.42,4.15,1.55][branch]
	u.reach=[1.5,1.64,2.08,10.5,1.89,2.04,14.][branch]
	u.power=ATTACK[branch]*sqrt(u.count*.01)

func check_breach():
	if breached or not siege or (gate>0 and not walls.values().has(0.)):return
	breached=true

const ATTACK=[9.,11.,14.,11.,15.,18.,23.]
func gate_power(u):
	return u.power*ATTACK[0]/ATTACK[u.branch] if u.branch in [4,5] else u.power
