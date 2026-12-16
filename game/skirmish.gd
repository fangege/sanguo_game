extends RefCounted
# Tactical coordinates use X and Z in the ground plane. Fixed 30 Hz steps.
const LIMIT=Vector2(29,20)
const LABEL=["甲士","弓手","轻骑","主将"]
class Fighter:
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
var ranks=[]
var reserves=[[],[]]
var present=[0,0]
var brought=[0,0]
const MAX_ACTIVE=100
func setup(s,trial):
	var groups=[]
	if trial:
		names=[["赵云","张飞","诸葛亮"],["曹操","张辽","郭嘉"]]
		for side in 2:groups.append({side=side,mix=[300,900,600,800,500,300,100],names=names[side],index=-1,angle=0.,power=1.48 if not side else 1.4})
		if typeof(trial)==TYPE_INT and trial==2:
			arena="援军演武"
			for side in 2:groups.append({side=side,mix=[0,200,200,200,300,100,0],names=[["关羽","徐晃"][side]],index=side,angle=-2.35 if not side else .79,power=1.42})
	else:
		var e=s.event
		defending=e.get("protect",false)
		siege=e.f==-1 or (defending and e.p in s.cities)
		factions=[s.player,s.muster.primary(s,e)[1].side]
		arena=e.title+" · "+("守城" if siege and defending else "攻城" if siege else "渡口" if e.p in s.state.fords else "野战")
		names=[e.left,e.right]
		groups=s.muster.detachments(s,e)
	for group in groups:
		var side=group.side
		var dir=1-2*side
		var wave=[]
		var count=s.corps.total(group.mix)
		if group.index<0:men[side]=count
		var row=0
		var riders=0
		for branch in [1,2,0,4,5,3,6,-1]:
			var size=group.names.size() if branch==-1 else ceili(group.mix[branch]/100.)
			for i in size:
				var u=Fighter.new()
				u.side=side
				u.branch=branch
				u.source=group.index if group.index>=0 else -1-side
				u.allied=side==0 and group.index>=0
				u.id=units.size()
				u.face=Vector2(dir,0)
				u.role=3 if branch==-1 else 2 if branch in [4,5] else 1 if branch in [3,6] else 0
				if u.role==3:
					u.hero=group.names[i]
					u.count=0
					u.wisdom=s.heroes.get(u.hero,{"wit":85,"energy":100,"war":76}).wit
					u.mana=clampf(s.heroes.get(u.hero,{"wit":85,"energy":100,"war":76}).energy,0,100)
					u.p=Vector2(-dir*16,(i-(size-1)*.5)*3.)
					u.cap=238.
					u.power=13.+s.heroes.get(u.hero,{"wit":85,"energy":100,"war":76}).war*.12
					u.radius=.85
					u.speed=4.3
					u.reach=2.38
				else:
					u.count=mini(100,group.mix[branch]-100*i)
					u.radius=[.49,.53,.51,.46,.69,.76,.75][branch]
					u.cap=[72.,151.,108.,76.,105.,169.,85.][branch]*u.count*.01
					u.speed=[2.6,2.22,2.55,2.7,5.42,4.15,1.55][branch]
					u.reach=[1.5,1.64,2.08,10.5,1.89,2.04,14.][branch]
					u.power=[9.,11.,14.,11.,15.,18.,23.][branch]*sqrt(u.count*.01)
					var col=row%12
					u.p=Vector2(-dir*(10.8+floori(row/12.)*1.83),(col-5.5)*1.69)
					if u.role==1:u.p.x-=dir*3
					if u.role==2:
						u.p=Vector2(-dir*(9.+(floori(riders/2.)%10)*1.86),(1 if riders%2 else -1)*(11.+1.8*floori(riders/20.)))
						riders+=1
					row+=1
				if group.index>=0:
					var axis=Vector2.RIGHT.rotated(group.angle)
					u.p=(axis*Vector2(26,17)+Vector2(-axis.y,axis.x)*(wave.size()%11-5)*1.54-axis*floori(wave.size()/11.)*1.66).clamp(-LIMIT,LIMIT)
					u.arrival=2.+group.index*.35
				u.p=u.p.clamp(-LIMIT,LIMIT)
				u.goal=u.p
				var f=clampf(sqrt(group.power),.72,1.95)
				u.cap*=f
				u.hp=u.cap
				u.power*=.58*f
				u.reload=.04*(i%9)
				if u.side or u.allied:
					u.mode="attack"
					u.goal=Vector2(dir*16,u.p.y*.38)
					if u.role==2:
						u.mode="move"
						u.goal=Vector2(dir*10,12 if u.p.y>0 else -12)
						u.orders.append(["attack",Vector2(dir*18,u.p.y*.25),-1])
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
func deploy():
	for side in 2:
		var j=0
		while j<reserves[side].size() and present[side]<MAX_ACTIVE:
			var u=reserves[side][j]
			if u.arrival>elapsed:
				j+=1
				continue
			reserves[side].remove_at(j)
			if u.source<0 and (brought[side]>=MAX_ACTIVE or u.p.x*signf(u.face.x)<-28.):
				u.p=Vector2(27 if side else -27,(u.id%17-8)*1.6)
				if not side:
					u.mode="attack"
					u.goal=Vector2(0,u.p.y)
			u.active=true
			brought[side]+=1
			present[side]+=1
func own():
	return units.filter(func(u):return u.side==0 and not u.allied and u.active and u.hp>0)
func assign(u,order):
	u.origin=u.p
	u.mode=order[0]
	u.goal=order[1]
	u.focus=order[2]
	u.target=-1
func command(group,mode,dest=Vector2.ZERO,foe=-1,append=false):
	var squad=group.filter(func(u):return u.hp>0 and u.side==0 and u.active and not u.allied)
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
	else:assign(u,["hunt" if (u.side or u.allied) else "guard",u.p,-1])
func inspire(u):
	if not u or not u.active or u.role!=3 or u.hp<=0 or u.skill>0 or u.mana<35:return false
	u.mana-=35
	u.skill=18.
	pulses.append([u.p,u.side,.85])
	for v in units:
		if v.active and v.side==u.side and v.hp>0 and u.p.distance_squared_to(v.p)<=81:
			v.buff=6.+u.wisdom*.035
			v.hp=minf(v.cap,v.hp+v.cap*(.06+u.wisdom*.001))
	return true
func acquire(u):
	var best=INF if u.mode=="hunt" or ((u.side or u.allied) and elapsed>24) else pow(maxf(u.reach,8.5 if u.mode in ["attack","patrol"] else 4.),2)
	if u.mode=="hold":best=u.reach*u.reach
	u.target=-1
	for v in units:
		if not v.active or u.side==v.side or v.hp<=0:continue
		var d=u.p.distance_squared_to(v.p)
		if d<best:
			best=d
			u.target=v.id
func hurt(v,dmg):
	if v.hp<=0:return
	v.hp=maxf(0,v.hp-dmg)
	v.flash=.12
	if v.hp==0:
		alive[v.side]-=1
		present[v.side]-=1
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
		if (u.side or u.allied) and u.role==3 and dist<6 and u.hp<u.cap*.88:inspire(u)
		if dist<=u.reach:
			u.face=u.p.direction_to(aim)
			if u.reload<=0:
				u.reload=[1.15,1.65,1.25,1.05][u.role]
				u.swing=.39
				var dmg=u.power*(1.34 if u.buff>0 else 1.)
				if u.role==2 and u.route>4:dmg*=2.1
				if u.branch==2 and v.role==2:dmg*=1.85
				if u.branch==3 and v.branch==1:dmg*=.42
				if u.role==2 and v.role==1:dmg*=1.52
				if u.branch==6:u.reload=3.36
				if u.role==1:missiles.append([u.p,v.id,dist/19.,dist/19.,dmg,u.branch==6])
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
	if tick%6==0:deploy()
	for pulse in pulses:pulse[2]-=dt
	while pulses and pulses[0][2]<=0:pulses.pop_front()
	for i in range(missiles.size()-1,-1,-1):
		var shot=missiles[i]
		shot[2]-=dt
		if shot[2]<=0:
			var victim=units[shot[1]]
			hurt(victim,shot[4])
			if shot[5]:
				for near in units:
					if near.active and near.side==victim.side and near!=victim and near.p.distance_squared_to(victim.p)<4.85:hurt(near,shot[4]*.44)
			missiles.remove_at(i)
	# Alternate priority for simultaneous engagements.
	for i in units.size():
		var actor=units[i if tick%2 else -1-i]
		if actor.active:act(actor,dt)
	var grid={}
	for u in units:
		if not u.active or u.hp<=0:continue
		var cell=Vector2i((u.p*.5).floor())
		for x in range(-1,2):
			for y in range(-1,2):
				var key=cell+Vector2i(x,y)
				if not grid.has(key):continue
				for v in grid[key]:
					var d=u.p-v.p
					var r=u.radius+v.radius
					if d.length_squared()<r*r:
						var push=(d.normalized() if d!=Vector2.ZERO else Vector2.RIGHT)*(r-d.length())*.46
						u.p+=push
						v.p-=push
		if not grid.has(cell):grid[cell]=[]
		grid[cell].append(u)
	for u in units:u.p=u.p.clamp(-LIMIT,LIMIT)
	if not alive[0] or not alive[1] or elapsed>=240:finish(alive[0]>0 and alive[1]==0)
func finish(win,retreat=false):
	if result:return
	var survivors={}
	for u in units:
		if u.hero:continue
		if not survivors.has(u.source):survivors[u.source]=[0,0,0,0,0,0,0]
		var n=ceili(u.count*clampf(u.hp/u.cap,0,1))
		if retreat and u.source==-1:n=floori(n*.9)
		survivors[u.source][u.branch]+=n
	var left=survivors[-1].reduce(func(a,b):return a+b)
	var right=survivors[-2].reduce(func(a,b):return a+b)
	if defending and not win:left=0
	result={win=win,lost=men[0]-maxi(left,int(win)),kill=men[1] if win else men[1]-maxi(1,right),seconds=ceili(elapsed),withdraw=retreat,survivors=survivors}
