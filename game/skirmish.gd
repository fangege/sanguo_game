extends RefCounted
# Tactical coordinates use X and Z in the ground plane. Fixed 30 Hz steps.
const LIMIT=Vector2(29,20)
const LABEL=["甲士","弓手","轻骑","主将"]
class Fighter:
	var id:int
	var side:int
	var role:int
	var hero=""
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
	var swing=0.
	var flash=0.
	var moving=false
	var stride=0.
	var buff=0.
	var skill=0.
	var origin:Vector2
	var route=0.
	var mana=100.
	var wisdom=70
	var fallen=0.
	var radius=.49
var units=[]
var alive=[0,0]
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
func setup(s,trial):
	if trial:
		men=[3600,3600]
		forces=[5400.,5100.]
		names=[["赵云","张飞","诸葛亮"],["曹操","张辽","郭嘉"]]
	else:
		var e=s.event
		defending=e.get("protect",false)
		siege=e.f==-1 or (defending and e.p in s.cities)
		var b=s.armies[e.f] if e.f>=0 else s.cities[e.p] if siege else s.state.fords[e.p]
		factions=[s.player,b.side]
		arena=e.title+" · "+("守城" if siege and defending else "攻城" if siege else "渡口" if e.p in s.state.fords else "野战")
		men=[e.own,e.other+e.get("reserve",0)]
		names=[e.left,e.right]
		kinds=["普通步兵" if defending else s.armies[e.id].kind,b.kind if e.f>=0 else "普通步兵"]
		forces=[e.force_left*s.growth.factor(e.get("plan",0))/s.growth.loss(e.get("plan",0)),e.force_right*men[1]/maxf(1,e.other)/s.growth.loss(e.get("enemy_plan",0))]
	for side in 2:
		if men[side]<=0:continue
		var fraction=float(men[side])/maxi(1,men[0]+men[1])
		var count=25+roundi(19*fraction)
		var horse=roundi(count*(.45 if kinds[side]=="骑兵" else .19))
		var bow=roundi(count*(.17 if kinds[side]=="重步兵" else .29))
		var foot=count-horse-bow
		var dir=1-2*side
		for i in count+names[side].size():
			var u=Fighter.new()
			u.side=side
			u.id=units.size()
			u.face=Vector2(dir,0)
			if i<foot:
				var rows=ceili(foot*.5)
				u.p=Vector2(-dir*(11.8+1.6*floori(float(i)/rows)),(i%rows-(rows-1)*.5)*1.44)
			elif i<foot+bow:
				u.role=1
				u.p=Vector2(-dir*18.6,(i-foot-(bow-1)*.5)*1.38)
			elif i<count:
				u.role=2
				var j=i-foot-bow
				u.p=Vector2(-dir*(12.+(j%5)*1.95),(1 if j%2 else -1)*(9.1+floori(j/5.)*2.35))
			else:
				u.hero=names[side][i-count]
				u.role=3
				u.p=Vector2(-dir*15.95,(i-count-(names[side].size()-1)*.5)*3.2)
				if s.heroes.has(u.hero):
					u.wisdom=s.heroes[u.hero].wit
					u.mana=clampf(s.heroes[u.hero].energy,0,100)
			u.goal=u.p
			u.radius=[.5,.45,.73,.85][u.role]
			u.reach=[1.57,10.8,1.93,2.38][u.role]
			u.speed=[2.6,2.7,5.25,4.35][u.role]
			u.cap=[130.,72.,117.,295.][u.role]
			u.power=[14.,11.,17.,25.][u.role]
			if u.hero and s.heroes.has(u.hero):u.power*=.55+s.heroes[u.hero].war*.006
			if u.role==0 and kinds[side]=="重步兵":u.cap*=1.23
			u.reload=.04*(i%9)
			units.append(u)
			totals[side]+=1
	alive=totals.duplicate()
	# Allocation conserves relative campaign strength even when model counts are capped.
	for u in units:
		var scale_factor=forces[u.side]*totals[1-u.side]/maxf(.1,forces[1-u.side]*totals[u.side])
		var factor=pow(clampf(scale_factor,.0025,400.),.32)
		u.cap*=factor
		u.hp=u.cap
		u.power*=factor*.63
		if u.side==1:
			u.mode="attack"
			u.goal=Vector2(-17,u.p.y*.45)
			if u.role==2:
				u.mode="move"
				u.goal=Vector2(-11,u.p.y)
				u.orders.append(["attack",Vector2(-19,u.p.y*.25),-1])
func own():
	return units.filter(func(u):return u.side==0 and u.hp>0)
func assign(u,order):
	u.origin=u.p
	u.mode=order[0]
	u.goal=order[1]
	u.focus=order[2]
	u.target=-1
func command(group,mode,dest=Vector2.ZERO,foe=-1,append=false):
	var squad=group.filter(func(u):return u.hp>0 and u.side==0)
	if not squad:return
	var center=Vector2.ZERO
	for u in squad:center+=u.p
	center/=squad.size()
	var axis=center.direction_to(dest)
	if axis.is_zero_approx():axis=Vector2.RIGHT
	var row=Vector2(-axis.y,axis.x)
	var cols=ceili(sqrt(squad.size()*1.75))
	var rows=ceili(float(squad.size())/cols)
	squad.sort_custom(func(a,b):return a.p.dot(row)<b.p.dot(row))
	for i in squad.size():
		var u=squad[i]
		var point=dest+row*(floori(float(i)/rows)-(cols-1)*.5)*1.62+axis*(i%rows-(rows-1)*.5)*1.85
		var order=[mode,point.clamp(-LIMIT,LIMIT),foe]
		if append and u.mode in ["move","attack","focus","patrol"]:
			if u.orders.size()<24:u.orders.append(order)
		else:
			u.orders.clear()
			assign(u,order)
func next(u):
	if u.orders:assign(u,u.orders.pop_front())
	else:assign(u,["hunt" if u.side else "guard",u.p,-1])
func inspire(u):
	if not u or u.role!=3 or u.hp<=0 or u.skill>0 or u.mana<35:return false
	u.mana-=35
	u.skill=18.
	pulses.append([u.p,u.side,.85])
	for v in units:
		if v.side==u.side and v.hp>0 and u.p.distance_squared_to(v.p)<=81:
			v.buff=6.+u.wisdom*.035
			v.hp=minf(v.cap,v.hp+v.cap*(.06+u.wisdom*.001))
	return true
func acquire(u):
	var best=INF if u.mode=="hunt" or (u.side and elapsed>24) else pow(maxf(u.reach,8.5 if u.mode in ["attack","patrol"] else 4.),2)
	if u.mode=="hold":best=u.reach*u.reach
	u.target=-1
	for v in units:
		if u.side==v.side or v.hp<=0:continue
		var d=u.p.distance_squared_to(v.p)
		if d<best:
			best=d
			u.target=v.id
func hurt(v,dmg):
	if v.hp<=0:return
	v.hp=maxf(0,v.hp-dmg)
	v.flash=.12
	if v.hp==0:alive[v.side]-=1
func act(u,dt):
	u.moving=false
	if u.hp<=0:
		u.fallen+=dt
		return
	u.reload-=dt
	u.flash-=dt
	u.swing-=dt
	u.buff-=dt
	u.skill-=dt
	u.mana=minf(100,u.mana+dt*1.1)
	if u.mode=="focus":
		if units[u.focus].hp<=0:next(u)
		else:u.target=u.focus
	if u.mode not in ["move","focus"] and ((tick+u.id)%6==0 or (u.target>=0 and units[u.target].hp<=0)):acquire(u)
	var aim=u.goal
	if u.target>=0:
		var v=units[u.target]
		aim=v.p
		var dist=u.p.distance_to(aim)
		if u.side and u.role==3 and dist<6 and u.hp<u.cap*.88:inspire(u)
		if dist<=u.reach:
			u.face=u.p.direction_to(aim)
			if u.reload<=0:
				u.reload=[1.15,1.65,1.25,1.05][u.role]
				u.swing=.39
				var dmg=u.power*(1.34 if u.buff>0 else 1.)
				if u.role==2 and u.route>4:dmg*=2.1
				if u.role==0 and v.role==2:dmg*=1.55
				if u.role==1:missiles.append([u.p,v.id,dist/19.,dist/19.,dmg])
				else:hurt(v,dmg)
				u.route=0
			return
	elif u.mode not in ["move","attack","patrol"]:return
	if u.mode=="hold":return
	if u.p.distance_to(aim)<.48:
		if u.mode=="patrol" and not u.orders:
			var start=u.origin
			u.origin=u.goal
			u.goal=start
		else:next(u)
		return
	u.face=u.p.direction_to(aim)
	var step=u.speed*dt
	u.p+=u.face*step
	u.route+=step
	u.stride+=step*3.4
	u.moving=true
func step(dt):
	if result:return
	elapsed+=dt
	tick+=1
	for pulse in pulses:pulse[2]-=dt
	while pulses and pulses[0][2]<=0:pulses.pop_front()
	for i in range(missiles.size()-1,-1,-1):
		var shot=missiles[i]
		shot[2]-=dt
		if shot[2]<=0:
			hurt(units[shot[1]],shot[4])
			missiles.remove_at(i)
	# Alternate priority for simultaneous engagements.
	for i in units.size():act(units[i if tick%2 else -1-i],dt)
	for u in units:
		if u.hp<=0:continue
		for j in range(u.id):
			var v=units[j]
			if v.hp<=0:continue
			var d=u.p-v.p
			if d.length_squared()>2.9:continue
			var r=u.radius+v.radius
			if d.length_squared()<r*r:
				var push=(d.normalized() if d!=Vector2.ZERO else Vector2.RIGHT)*(r-d.length())*.46
				u.p+=push
				v.p-=push
	for u in units:u.p=u.p.clamp(-LIMIT,LIMIT)
	if not alive[0] or not alive[1] or elapsed>=240:finish(alive[0]>0 and alive[1]==0)
func remaining(side):
	var hp=0.
	var cap=0.
	for u in units:
		if u.side==side:
			hp+=u.hp
			cap+=u.cap
	return clampi(roundi(men[side]*hp/maxf(.001,cap)),1 if alive[side] else 0,men[side])
func finish(win,retreat=false):
	if result:return
	var left=remaining(0)
	if retreat:left=floori(left*.9)
	if defending and not win:left=0
	result={win=win,lost=men[0]-left,kill=men[1] if win else mini(men[1]-1,men[1]-remaining(1)),seconds=ceili(elapsed),withdraw=retreat}
