extends RefCounted
# Tactical coordinates are axial. The renderer alone needs pixel positions.
const Army=preload("res://game/hex/army.gd")
const Terrain=preload("res://game/shared/terrain.gd")
const MOVE=[2,2,2,2,5,4,2]
const RANGE=[1,1,1,3,1,1,4,2,2]
const DIR=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i(-1,1),Vector2i.LEFT,Vector2i.UP,Vector2i(1,-1)]
const VOID=Vector2i(-99,-99)
var army
var land={}
var forts={}
var city=VOID
# City assaults have a separate capture point behind a line of independent tiles.
var gate=VOID
const Works=preload("res://game/strategy/construction.gd")
var tower=VOID
var tower_level=0
var volley={}
var wall_max={}
# City weapons strike one section at a time. The gate is the weak point.
const GATE_PERCENT=65
var city_rank=0
var moat=false
const WALL_X=8
const BRIDGE_X=6
const BREAK=[.15,.15,.20,0.,.05,.06,3.8]
var city_cells=[]
var units={}
var phase
var limit=40
var turn=1
var note=""
var raid_turn=-1
var winner=-1
var deployed=[false,false]
var surrendered=false
var withdrew=false
var reason=""
var penalty=0
var trace=[]
var trace_actor=-1
var charge_path=[]
var prev={}
var spec
var romance=0
var arts=preload("res://game/hex/stratagems.gd").new()
const Lead=preload("res://game/shared/leadership.gd")
var routed=[0,0]
var relief_points=[0.,0.]
var ladder=preload("res://game/hex/ladder.gd").new()
var brain=preload("res://game/hex/brain.gd").new()

static func at(x,y):
	return Vector2i(x-(y>>1),y)

static func dist(a,b):
	var d=a-b
	return maxi(maxi(absi(d.x),absi(d.y)),absi(d.x+d.y))

func _init(req):
	spec=req
	var degree=req.get("hex_romance",0)
	romance=degree if typeof(degree)==TYPE_INT and degree in [0,25,50,75,100] else 0
	var battle_request=req.duplicate(true)
	for group in battle_request.groups:
		group.power=group.get("hex_power",group.power)
	army=Army.new(battle_request)
	phase=army.attacker
	for y in 9:
		for x in 13:land[at(x,y)]="平原"
	for p in [[4,0],[8,8],[5,6],[7,2]]:land[at(p[0],p[1])]="山峰"
	for p in [[3,1],[4,2],[5,2],[7,7],[8,6],[9,7],[3,6],[9,1]]:land[at(p[0],p[1])]="树林"
	for p in [[3,3],[4,5],[8,3],[9,5],[8,1],[4,7]]:land[at(p[0],p[1])]="丘陵"
	for y in 9:land[at(6,y)]="桥梁" if y in [1,4,7] else "浅河"
	if req.has("ground"):generate_ground(req)
	if req.siege:
		city=at(10,4)
		var level=clampi(req.get("city_level",3),1,5)
		match req.get("city_kind","city"):
			"port":level=1
			"gate":level=3
		limit=16+4*level
		if req.get("city_kind","city")=="city":
			build_city(level,roundi(req.gate_hp))
		else:
			city_cells=[city]
			forts[city]=roundi(req.gate_hp)
			land[city]="主城"
			for p in [at(9,3),at(9,5)].slice(0,level-1):
				forts[p]=roundi(req.get("outpost_hp",req.gate_hp*.45))
				land[p]="碉堡"
	for s in 2:
		var left=s==phase
		for k in 7:
			var id=s*7+k
			if not army.count[id]:continue
			var x=2 if k<3 or k in [4,5] else 1
			var p=at(x if left else 12-x,[3,4,5,3,1,7,5][k])
			if urban() and left and k==6:p=at(3,4)
			if req.siege and not left:
				if urban():
					p=[at(10,3),at(9,4),at(10,5),at(WALL_X,2),at(11,1),at(11,7),at(WALL_X,6)][k]
				elif k==3:p=city
				elif k==1:p=at(9,4)
				elif k==6:p=at(11,5)
				elif k in [0,2]:p=at(9,3 if k==0 else 5)
			spawn(id,s,p,k,str(req.branches[k]))
		var n=0
		for g in req.groups:
			if g.side!=s:continue
			if g.slot>=0:
				# Relief soldiers merge by branch. Their officers remain off the board.
				for title in g.names:relief_points[s]+=Lead.points(Lead.effective(req.heroes.get(title,{})),false,true)
				continue
			var defending_city=req.siege and not left and req.get("city_kind","city")=="city"
			for title in g.names.slice(0,4 if defending_city else 3):
				var data=req.heroes[title]
				# Keep the six existing IDs stable, including when the player defends.
				var id=21 if n==3 else 15+s*3+n
				var at_keep=defending_city and (title==req.get("governor","") or (n==3 and occupant(city,true)<0))
				var pos=city if at_keep else at(1 if left else 11,2+n*2)
				if defending_city and not at_keep:pos=[at(10,2),at(12,3),at(10,6),at(12,5)][n]
				spawn(id,s,pos,7,title)
				deployed[s]=true
				var gear=data.get("gear",{})
				var natural=data.get("raw_war",data.war)
				var mind=data.get("raw_wit",data.wit)
				units[id].gear=gear
				arts.learn(units[id],mini(100,mind)+gear.get("wit",0))
				units[id].types=data.get("command_types",[])
				units[id].mastery=data.get("mastery",[])
				units[id].lead_war=clampi(natural,0,100)
				units[id].war=clampi(units[id].lead_war+gear.get("war",0),0,110)
				units[id].hp=100
				units[id].lead=Lead.effective(data)
				units[id].primary=n==0
				units[id].spirit=Lead.points(units[id].lead,n==0,false)
				units[id].aura=clampi(roundi(maxf(mind,natural)/10.),4,12)
				n+=1
	if req.practice and req.get("drill",false):
		for i in 3:
			units[15+i].p=at(4,3+i)
			units[7+i].p=at(7,3+i)
		units[18].p=units[8].p
		units[1].p=at(3,5)
		army.count[1]-=300
		units[16].hp=65
	if city!=VOID and not urban():spawn(14,1-phase,city,8,"城防")
	for u in units.values():
		if u.k==7:bind_at(u)
	ladder.setup(self)
	begin()

func urban():
	return gate!=VOID

static func column(p):
	return p.x+(p.y>>1)

func bridge_name():
	return "木吊桥" if city_rank==4 else "石拱桥"

func build_city(level,hp):
	city_rank=level
	moat=level>=4
	city=at(11,4)
	city_cells=[city]
	gate=at(WALL_X,4)
	tower_level=clampi(spec.get("tower_level",0),0,3)
	if tower_level>0:tower=at(WALL_X,3)
	for y in 9:
		# Keep a walkable strip between the moat and the wall so every
		# breach is reachable from the single bridge, even on mountain maps.
		for x in range(5,13):
			land[at(x,y)]="城内" if x>WALL_X else "平原"
		if moat:land[at(BRIDGE_X,y)]=bridge_name() if y==4 else "护城河"
		var p=at(WALL_X,y)
		land[p]="城门" if p==gate else "城墙"
		wall_max[p]=maxi(1,roundi(hp*GATE_PERCENT*.01)) if p==gate else maxi(1,hp)
		forts[p]=wall_max[p] if hp>0 else 0
		if hp<=0:land[p]="缺口"
	for x in [3,4]:land[at(x,4)]="平原"
	land[city]="主城"

func access_open():
	return breached() or (ladder.present and ladder.raised)

func breached():
	if not urban():return forts.get(city,0)<=0
	return forts.values().has(0)

# A shot crossing the curtain needs a hole along its trajectory. Archers
# anywhere on the intact walkway fire directly from the wall.
func screened(a,p):
	if ladder.posted(a) or ladder.posted(p):return false
	if not urban() or (column(a)-WALL_X)*(column(p)-WALL_X)>=0:return false
	var n=dist(a,p)
	for i in range(1,n):
		var v=Vector2(a).lerp(Vector2(p),float(i)/n)
		var r=v.round()
		var z=-v.x-v.y
		var delta=(v-r).abs()
		if maxf(delta.x,delta.y)>absf(z-roundf(z)):
			if delta.x>delta.y:r.x=-r.y-roundf(z)
			else:r.y=-r.x-roundf(z)
		if wall_hp(Vector2i(r))>0:return true
	return false

# Deterministic patches, preserving deployment zones and the fort footprint.
func generate_ground(req):
	var kind=clampi(int(req.ground),0,3)
	var weights=[[70,25,5,0],[25,60,15,0],[20,25,55,0],[25,10,5,60]][kind]
	var offset=float(req.get("ground_seed",0)%997)
	for y in 9:
		for x in 13:
			var p=at(x,y)
			var v=clampf(50.+27.*sin(x*.94+y*.48+offset)+21.*cos(y*.91-x*.33+offset*.73),0.,99.99)
			var k=0
			var acc=weights[0]
			while k<3 and v>=acc:
				k+=1
				acc+=weights[k]
			land[p]=Terrain.NAMES[k]
			if kind==2 and land[p]=="山地" and x in range(3,9) and (x+y*3)%11==0:land[p]="山峰"
			elif land[p]=="平地" and (x*7+y*13+int(offset))%19==0:land[p]="树林"
	if req.get("waterway",false):
		for y in 9:land[at(6,y)]="桥梁" if y in [1,4,7] else "浅河"

func spawn(id,s,p,k,title):
	units[id]={id=id,s=s,p=p,k=k,title=title,mp=0,done=true,moved=false,guard=false,skill="",plans=[],used={},effects={},resolve=Lead.START,aura=0,weak=false,bound=-1}

func begin():
	for u in units.values():
		if u.s!=phase:continue
		u.skill=""
		u.mp=MOVE[u.k] if u.k<7 else (MOVE[4] if u.k==7 else 0)
		if u.k<8:u.mp=maxi(0,u.mp+arts.move_bonus(u)+u.get("gear",{}).get("move",0))
		u.done=u.k==8 and forts.get(city,0)<=0
		u.guard=false
		u.moved=false
	ladder.start_turn(self)

# A single officer can accompany a friendly formation, even if its type
# is not a command speciality. The formation can spend its escort’s unused basic attack.
func companion(u, roster=null):
	if roster==null:roster=units
	if u.k>=7:return -1
	for v in roster.values():
		if v.k==7 and v.s==u.s and v.bound==u.id and v.p==u.p:return v.id
	return -1

func bind_at(hero):
	hero.bound=-1
	var id=occupant(hero.p)
	if id>=0 and units[id].s==hero.s:
		hero.bound=id
		if ladder.occupied_by(hero):hold(hero,false)

func active(u):
	return winner<0 and u.s==phase and not u.done and units.has(u.id)

func finish():
	if winner>=0:return
	for u in units.values():
		if u.s!=phase or u.k>=7 or not units.has(u.id):continue
		var enemies=0
		for v in units.values():
			if v.s!=u.s and v.k<7 and dist(v.p,u.p)==1:enemies+=1
		if enemies>=3:shift(u,-5)
	check_rout(phase)
	if winner>=0:return
	arts.tick(self,phase)
	if winner>=0:return
	if phase!=army.attacker:
		if turn>=limit:
			lose(army.attacker,"限期已到")
			return
		turn+=1
	for u in units.values():
		if u.s==phase:
			u.done=true
			u.mp=0
			u.weak=false
	phase=1-phase
	begin()
	if phase!=army.attacker:fire_tower()

func lose(s,why):
	withdrew=why=="主动撤退"
	if not withdrew:
		end(1-s,why+"，余兵被俘")
		return
	var rest=army.total(s)
	penalty=ceili(rest*(.10 if spec.siege else .05))
	var mix=Army.Protocol.portion(army.count.slice(s*7,s*7+7),rest-penalty)
	for k in 7:army.count[s*7+k]=mix[k]
	end(1-s,why+"，撤离损失 %d 人"%penalty)

func end(s,why):
	ladder.cancel()
	winner=s
	reason=why

func result():
	if winner<0:return {}
	var r=army.result(winner)
	r.reason="六角战场 %d 轮 · "%turn+reason
	# An intact keep can still win on time even after the last defender falls.
	if winner!=army.attacker and not breached() and Army.Protocol.total(r.survivors[-1-winner])==0:
		r.wall_held=true
	r.withdraw=withdrew
	if not withdrew:r.routed=routed.duplicate()
	if not withdrew and army.total(1-winner)>0:
		# Include only the deployed part of each relief force. Returning these same
		# soldiers via survivors would duplicate them at the source.
		r.captured={}
		for g in spec.groups:
			if g.side==winner:continue
			r.captured[g.slot]=r.survivors[g.slot].duplicate()
			r.survivors[g.slot].fill(0)
			if g.slot<0:
				if winner==0:r.kill=Army.Protocol.total(g.mix)
				else:r.lost=Army.Protocol.total(g.mix)
	elif winner==army.attacker:
		var slot=-1-(1-winner)
		var remaining=Army.Protocol.total(r.survivors[slot])
		r.survivors[slot].fill(0)
		if winner==0:r.kill+=remaining
		else:r.lost+=remaining
	return r

func occupant(p,hero=false):
	for u in units.values():
		if u.p==p and (u.k==7 if hero else u.k<7):return u.id
	return -1

func hostile(p,s):
	for u in units.values():
		if u.p==p and u.s!=s and u.k<8:return true
	return false

func wall_key(p):
	return city if p in city_cells else p

func wall_hp(p,snapshot=null):
	return (forts if snapshot==null else snapshot).get(wall_key(p),0)

func structure_tiles():
	return forts.keys()+city_cells.slice(1)

func objective_distance(p,goal):
	var steps=dist(p,goal)
	if goal==city and forts.get(city,0)>0:
		for q in city_cells:steps=mini(steps,dist(p,q))
	return steps

func protected_site(p,s):
	return s==army.attacker and wall_hp(p)>0

func mounted(u):
	return u.k in [4,5,7]

const WALL_TROOPS=[0,1,2,3,6]

func on_wall(p,snapshot=null):
	return urban() and wall_hp(p,snapshot)>0

func stopped(u,p):
	if on_wall(p):return false
	if land[p]=="浅河":return true
	for v in units.values():
		if v.s==u.s or v.k in [3,6,7,8] or dist(v.p,p)!=1:continue
		if not mounted(u) or v.k in [2,4,5]:return true
	return false

# Check each edge of a path. A gap is ground, never a staircase.
func can_enter(u,p,origin=null):
	if not land.has(p) or land[p] in ["山峰","护城河"] or hostile(p,u.s):return false
	var a=u.p if origin==null else origin
	if ladder.raised:
		if p==ladder.foot:
			return ladder.eligible(self,u) and column(a)<WALL_X and not ladder.posted(p)
		if ladder.posted(a):
			if u.get("id",-1)!=ladder.rider or dist(a,p)!=1:return false
			# One bridge to the linked section. A withdrawal goes back outside.
			return (p==ladder.top and on_wall(p)) or column(p)<WALL_X
	if on_wall(p):
		return u.k in WALL_TROOPS and dist(a,p)==1 and (column(a)>WALL_X or on_wall(a))
	if protected_site(p,u.s):return false
	if on_wall(a) and column(p)<=WALL_X:return false
	if urban() and p==city and u.s==army.attacker and not access_open():return false
	return not (p==city and u.s==army.attacker and u.k in [3,6,7])

# The door is a ground-level edge between two open cells. The gate
# coordinate itself remains a wall-top cell with its own occupant.
func inner_door():
	return gate+Vector2i.RIGHT

func door_exits(a):
	if a==inner_door():return [gate+Vector2i.LEFT,gate+Vector2i.UP,gate+Vector2i(-1,1)]
	if column(a)==WALL_X-1 and dist(a,gate)==1:return [inner_door()]
	return []

func door_step(a,p):
	return on_wall(gate) and absi(column(a)-column(p))==2 and p in door_exits(a)

func step_cost(u,p):
	return Terrain.tactical(u.k,"平地" if spec.has("ground") and land[p]=="树林" else land[p])

func reach(u):
	prev={}
	return movement(u,prev)

func stronghold(p):
	return p in city_cells or p in forts or land.get(p,"") in ["主城","城市","军营","碉堡"]

# Normal movement and a sortie share terrain prices, interception and stops.
# An enemy officer is a terminal destination only, never a stepping stone.
func movement(u,via,charge=false):
	var costs={u.p:0}
	if not active(u) or u.mp<=0 or u.get("climb_turn",-1)==turn:return costs
	if ladder.aboard(u) and u.k==7:return costs
	var budget=mini(u.mp,ladder.mp) if ladder.carries(u) else u.mp
	var q=[u.p]
	var carrying=companion(u)>=0
	while q:
		var a=q.pop_front()
		if a!=u.p and (stopped(u,a) or ladder.posted(u.p) or (ladder.raised and a==ladder.foot)):continue
		var edges=DIR
		if not charge and u.s!=army.attacker and on_wall(gate):
			for exit_cell in door_exits(a):
				if edges.size()==DIR.size():edges=DIR.duplicate()
				edges.append(exit_cell-a)
		for d in edges:
			var b=a+d
			if b==u.p or b not in land or land[b] in ["山峰","护城河"]:continue
			if charge and (stronghold(b) or (ladder.raised and b==ladder.foot)):continue
			var value=costs[a]+step_cost(u,b)+int(dist(a,b)>1)
			if value>budget or value>=costs.get(b,99):continue
			var officer=occupant(b,true) if charge else -1
			var terminal=officer>=0 and units[officer].s!=u.s
			if not terminal:
				if not can_enter(u,b,a) or occupant(b,u.k==7)>=0:continue
				if (carrying or (urban() and wall_hp(b)>0)) and occupant(b,true)>=0:continue
			costs[b]=value
			via[b]=a
			if not terminal:q.append(b)
	# A wall marker selects a vertical climb order. Never expand through the
	# wall as part of a ground path or a mounted charge.
	if not charge and ladder.present and u.p==ladder.foot:
		for d in DIR:
			var top=u.p+d
			if ladder.can_climb(self,u,top):
				costs[top]=1
				via[top]=u.p
	return costs

# Occupied cells never enter reach() or become shortcuts through the line.
func swap_plan(u,p):
	if u.k>=7 or dist(u.p,p)!=1:return {}
	var id=occupant(p)
	if id<0 or units[id].s!=u.s:return {}
	var v=units[id]
	if ladder.posted(u.p) or ladder.posted(p):return {hint="梯顶不能换位 · 请先移至空格"}
	if u.get("climb_turn",-1)==turn or v.get("climb_turn",-1)==turn:return {hint="登墙当轮不能换位"}
	if not active(u) or not active(v):return {hint="无法换位 · 有部队已结束行动"}
	if not can_enter(u,p) or not can_enter(v,u.p):return {hint="无法换位 · 地形或城防限制"}
	var first=companion(u)
	var second=companion(v)
	if first!=occupant(u.p,true) or second!=occupant(p,true):return {hint="无法换位 · 武将占位"}
	var cost=step_cost(u,p)
	var back=step_cost(v,u.p)
	if (ladder.carries(u) and cost>ladder.mp) or (ladder.carries(v) and back>ladder.mp):
		return {hint="云梯行动力不足 · 卸下后可换位"}
	if u.mp<cost:return {hint="无法换位 · %s 需 %d 点行动力"%[u.title,cost]}
	if v.mp<back:return {hint="无法换位 · %s 需 %d 点行动力"%[v.title,back]}
	var hint="右键换位 · 本队 %d 点，友军 %d 点"%[cost,back]
	if stopped(u,p) or stopped(v,u.p):hint+=" · 有部队到达即停"
	return {other=id,first=first,second=second,cost=cost,back=back,hint=hint}

func relocate(u,p,spent,carried):
	var halt=stopped(u,p)
	u.mp=0 if halt else u.mp-spent
	u.p=p
	ladder.follow(self,u,spent,halt)
	u.moved=true
	if carried>=0:
		var hero=units[carried]
		hero.p=p
		hero.moved=true
		hero.mp=0 if halt else maxi(0,hero.mp-spent)

func move(u,p):
	if ladder.climb(self,u,p):return true
	if not active(u) or p==u.p:return false
	var plan=swap_plan(u,p)
	if plan:
		if not plan.has("other"):return false
		var v=units[plan.other]
		var start=u.p
		trace=[start,p]
		trace_actor=u.id
		prev={p:start}
		# Both escorts were resolved before either position changes.
		relocate(u,p,plan.cost,plan.first)
		relocate(v,start,plan.back,plan.second)
		note=u.title+" 与 "+v.title+" 已换位"
		if city in trace and u.s==army.attacker:end(u.s,"占领主城")
		return true
	var area=reach(u)
	if not area.has(p):return false
	trace=[u.p,p]
	trace_actor=u.id
	var carried=companion(u)
	var from_ladder=ladder.aboard(u)
	relocate(u,p,area[p],carried)
	note=u.title+(" 从梯顶登墙" if from_ladder and on_wall(p) else " 进至"+land[p])
	if u.k==7:
		bind_at(u)
		if u.bound>=0:note+=" · 随"+units[u.bound].title
	elif carried>=0:
		note+=" · "+units[carried].title+" 随军"
	elif u.k<7:
		var id=occupant(p,true)
		if id>=0:bind_at(units[id])
	if p==city and u.s==army.attacker:end(u.s,"占领主城")
	return true

func hold(u,guard):
	if not active(u):return
	u.guard=guard and not u.moved and u.k<7
	u.done=true
	u.mp=0

func high_bow(u,position=null):
	var p=u.p if position==null else position
	return u.k in [3,6] and urban() and u.s!=army.attacker and on_wall(p)

# Cover is local to the target and the exact flight path, not a global breach flag.
func bow_cover(u,p):
	if u.k!=3 or not urban():return 0
	if u.s!=army.attacker:
		return 30 if column(u.p)>WALL_X and column(p)<WALL_X and screened(u.p,p) else 0
	if on_wall(p):return 30
	if column(u.p)<WALL_X and column(p)>WALL_X and screened(u.p,p):return 50
	return 0

const FIRE_ARROW_RATE=.20
const FIRE_WIT=80
const FIRE_ENGINE_PERCENT=30

# Derive the passive from the actual escort at the moment of the order.
# Both the simulation and the pre-impact visual snapshot use this check.
func fire_adviser(hero):
	return urban() and hero!=null and hero.k==7 and hero.s==army.attacker and hero.hp>0 and hero.wit>=FIRE_WIT

func fire_support(troop,roster=null):
	if not urban() or troop==null or troop.k not in [3,6] or troop.s!=army.attacker:return false
	if roster==null:roster=units
	if troop.id not in roster:return false
	return fire_adviser(roster.get(companion(troop,roster)))

func fire_description(k):
	return "弓兵可射城门" if k==3 else "投石攻城 +%d%%"%FIRE_ENGINE_PERCENT

static func weapon_reach(kind,elevated):
	return RANGE[kind]+int(elevated)

func tower_range():
	return weapon_reach(6,true)

func tower_ready():
	return tower!=VOID and on_wall(tower)

# Resolve before the first defender order. No virtual unit or extra action.
func fire_tower():
	if not tower_ready():return
	var victim=null
	var best=INF
	for v in units.values():
		if v.s!=army.attacker or v.k>=7:continue
		var distance=dist(tower,v.p)
		if distance>tower_range() or not clear_shot(tower,v.p):continue
		# Nearest stack first, then a siege engine or archer, stable ties.
		var score=distance*100+(0 if v.k==6 else 20 if v.k==3 else 40)+v.id
		if score<best:
			best=score
			victim=v
	if victim==null:return
	var amount=Works.BOLTS[tower_level]*Army.ARMOR[victim.k]
	if land[victim.p] in ["树林","丘陵"]:amount*=.8
	if victim.guard:amount*=.72
	amount/=defense_factor(victim)
	var hit=clampi(roundi(amount),1,army.count[victim.id])
	volley={turn=turn,p=victim.p,id=victim.id,hit=hit}
	note="弩塔 · %s −%d"%[victim.title,hit]
	hurt(victim.id,hit)
	check_rout(army.attacker)

func radius(u,position=null):
	if u.skill in arts.RANGE:return arts.reach(self,u)
	if u.k<7:return maxi(1,weapon_reach(u.k,high_bow(u,position))-u.effects.get("迷阵",{}).get("range_loss",0))
	return RANGE[u.k]

# Resolve contact against a unit separately from a shot at a structure.
# Animation uses pre-impact HP so a destroyed gate never changes the weapon.
func close_combat(u,p,snapshot=null):
	if u.k not in [3,6] or dist(u.p,p)!=1:return false
	return u.s!=army.attacker or wall_hp(p,snapshot)<=0 or ladder.at_lip(u,p) or on_wall(u.p,snapshot) or (urban() and column(u.p)>WALL_X)

func attack_type(u,p):
	return 0 if close_combat(u,p) else u.k

func weapon(u,p,snapshot=null):
	if u.skill:return u.skill
	if close_combat(u,p,snapshot):return "短兵"
	if u.k==7:return "短兵" if dist(u.p,p)==1 else "射箭"
	return ["短兵","盾击","长枪","射箭","冲击","冲击","投石","","射箭"][u.k]

func clear_shot(a,p):
	if ladder.posted(a) or on_wall(a) or land[a] in ["丘陵","山地","碉堡","主城"]:return true
	# At least one shortest line must have clear intermediate tiles.
	return open_line(a,p,dist(a,p))

func open_line(a,p,left):
	if left<=1:return true
	for v in DIR:
		var m=a+v
		if dist(m,p)!=left-1 or land.get(m,"山峰") in ["山峰","树林","丘陵","山地"]:continue
		if open_line(m,p,left-1):return true
	return false

# Derive the total from living officers. No permanent bonus on the campaign army.
func marshal(side):
	return spec.court_morale[side] if spec.has("court_morale") else 0.

func morale(side,roster=null):
	if roster==null:roster=units
	var total=relief_points[side]
	for v in roster.values():
		if v.k==7 and v.s==side and ready(v):total+=v.spirit
	return Vector2.ONE*(minf(30.,total)*.5+marshal(side))

func ready(hero):
	return hero.hp>0 and hero.lead>0 and "离间" not in hero.effects

func escort_of(hero):
	var troop=units.get(hero.bound)
	if troop==null or companion(troop)!=hero.id or army.count[troop.id]<=0:return null
	return troop

func cover(hero):
	var troop=escort_of(hero)
	if troop==null:return 0
	var n=army.count[troop.id]
	# ARMOR is incoming damage, so a smaller value gives better cover.
	return mini(80,roundi(100.*n/(n+700.*Army.ARMOR[troop.k])))

# Martial training is separate from the optional romance multiplier.
func martial(hero):
	return clampf((hero.war-90)*.1,0.,1.)

# Romance scales personal attacks and defence separately. Keep the army's
# original command, morale, matchups and campaign attributes untouched.
func prowess(hero):
	var war=mini(100,hero.war)*.01
	return romance*.01*(.2+.8*war*war*war)

func personal_attack(hero):
	var ability=clampi(maxi(hero.war,hero.wit),65,85)
	return (1.-.03*(85-ability)+.85*martial(hero))*(1.+2.*prowess(hero))

func duel_defense(hero):
	return roundi(.4*hero.war+12.*martial(hero)+80.*prowess(hero))+marshal(hero.s)+hero.get("gear",{}).get("def",0)

func protected_hit(amount,hero,pierce=0):
	var armor=hero.get("gear",{}).get("armor",0)
	return maxi(1,roundi(amount*(1.-.01*armor*(1.-.01*pierce))))

func officer_hit(u,hero):
	return protected_hit(raw_hit(u,hero),hero,u.get("gear",{}).get("pierce",0))

func raw_hit(u,hero):
	if u.k==7:
		return roundi(20.*(1.+prowess(u))*(1.-.5*prowess(hero))*(1.+.25*martial(u))/(1.+.2*martial(hero)))
	if u.k==8:return 20
	return roundi(20.*attack_factor(u)*(1.-.75*prowess(hero))/(1.+.2*martial(hero)))

func duel_damage(u,hero):
	var troop=escort_of(hero)
	var force=(20.+.8*u.war+25.*martial(u))*(1.+prowess(u))*(100-cover(hero))/(100.+duel_defense(hero))
	if land[hero.p] in ["树林","丘陵"]:force*=.8
	if troop!=null and troop.guard:force*=.72
	var gear=u.get("gear",{})
	if u.skill=="斩将":force*=1.+gear.get("charge",0)*.01
	return protected_hit(force,hero,gear.get("pierce",0))

# Both sides strike at contact. Use the pre-impact guard and morale values.
# A charging officer leaves their own troops behind.
func escort_hit(u,hero):
	var troop=escort_of(hero)
	if troop==null:return 0
	var n=army.count[troop.id]
	var force=36.*n/(n+600.)
	# Blend the unit's anti-cavalry matchup with a neutral attack.
	force*=(100.+Army.MATCH[troop.k][4])/200.
	force*=attack_factor(troop)*100./(100.+duel_defense(u))
	if troop.guard:force*=1.25
	force*=1.-disruption(troop)
	force*=1.-u.get("gear",{}).get("guard",0)*.01
	return mini(protected_hit(force,u),u.hp)

const ARCHERS=["黄忠","太史慈","吕布","庞德","董卓","韩当"]

func can_snipe(u):
	return u.k==7 and (u.title in ARCHERS or u.get("gear",{}).has("shot"))

func officer_skill(u):
	return u.skill in ["斩将","射将"]

# A charge must start outside the same fort footprint that blocks its path.
# Shooting is stationary and keeps its own eligibility check.
func charge_origin(u):
	return not ladder.posted(u.p) and not stronghold(u.p)

func duel_block(u,p,area=null):
	if u.skill=="射将" and not can_snipe(u):return "该武将无法射将"
	if u.k!=7 or not active(u):return "武将无法行动"
	if u.mp<=0:return "行动力已耗尽"
	if u.skill=="斩将" and not charge_origin(u):return "请先离开主城或军营再斩将"
	if stronghold(p):return "主城、军营不可射将" if u.skill=="射将" else "主城、军营不可冲击"
	var id=occupant(p,true)
	if id<0 or units[id].s==u.s:return "请选择可达的敌将"
	if area==null:area=movement(u,{},true)
	return "" if p in area else "本次行动无法到达"

func target(u,p,area=null):
	if ladder.can_climb(self,u,p):return ""
	if not active(u) or p not in land or land[p]=="山峰" or (u.k==6 and u.moved and not close_combat(u,p)):return ""
	if u.skill in arts.RANGE:return u.skill if arts.target(self,u,p) else ""
	if u.skill and not officer_skill(u):return ""
	if officer_skill(u):return u.skill if duel_block(u,p,area)=="" else ""
	var d=dist(u.p,p)
	if d<1 or d>radius(u):return ""
	var id=occupant(p)
	if d>=2 and u.k in [3,7,8] and not clear_shot(u.p,p):return ""
	# Orders along the parapet, up the inner stairs or at the ladder lip
	# address the occupants. Never hit an empty platform instead of moving.
	if on_wall(p) and u.s==army.attacker and (ladder.at_lip(u,p) or on_wall(u.p) or column(u.p)>WALL_X):
		if id>=0 and units[id].s!=u.s:return "攻击"
		return "伤将" if hostile(p,u.s) else ""
	if urban() and u.k==3:
		if p==gate and wall_hp(p)>0 and fire_support(u):return "破墙"
		# Suppress a garrison without damaging its platform or targeting a sheltered officer.
		if id>=0 and units[id].s!=u.s and units[id].k<7 and bow_cover(u,p)>0:return "攻击"
	if screened(u.p,p):return ""
	if protected_site(p,u.s):return "破墙" if u.k in [0,1,2,4,5,6] else ""
	if id>=0 and units[id].s!=u.s:return "攻击"
	if hostile(p,u.s):return "伤将"
	return ""

# Use the same binding for damage, previews and the pre-impact render snapshot.
const Corps=preload("res://game/corps.gd")
func grade(hero,troop):
	if hero.k!=7 or troop.k>=7 or hero.s!=troop.s:return 0
	var grades=hero.get("mastery",[])
	return grades[troop.k] if grades.size()==7 else 0

func leads(hero,troop):return grade(hero,troop)>0

func commander(u,roster=null):
	if u.k>=7 or "离间" in u.effects:return null
	if roster==null:roster=units
	var best=null
	for v in roster.values():
		if v.k!=7 or v.s!=u.s or not ready(v):continue
		if v.p==u.p and v.bound==u.id:return v
		if dist(v.p,u.p)==1 and (best==null or best.lead<v.lead):best=v
	return best

func bound_grade(u,roster=null):
	var hero=commander(u,roster)
	return grade(hero,u) if hero and hero.p==u.p else 0

func orders_bonus(u,roster=null):
	var hero=commander(u,roster)
	return Lead.bonus(hero.lead,hero.p==u.p,grade(hero,u)) if hero else Vector2.ZERO

func aura(u,roster=null):return orders_bonus(u,roster).y
func command_bonus(u,roster=null):return orders_bonus(u,roster).x
func attack_factor(u):
	if u.k>=7:return 1.
	return (1.+command_bonus(u)*.01)*(1.+morale(u.s).x*.01)*Lead.factor(u.resolve)

func defense_factor(u):
	return (1.+aura(u)*.01)*(1.+morale(u.s).y*.01)*Lead.factor(u.resolve)

func bonus_label(rank):
	return Corps.GRADES[rank]+" 攻+%d%% 防+%d%%"%[Corps.ATTACK[rank],Corps.DEFENSE[rank]] if rank else "D 无适性加成"

# Overlapping orders use the stronger penalty, never multiply two vulnerabilities.
func disruption(u):
	var penalty=u.effects["离间"].penalty if "离间" in u.effects else (.35 if u.weak else 0.)
	if "迷阵" in u.effects:penalty=maxf(penalty,u.effects["迷阵"].penalty)
	return penalty

func damage(u,v,cover_percent=0):
	var kind=attack_type(u,v.p)
	var base=army.count[u.id]*[.28,.32,.38,.32,.38,.44,.49][kind] if u.k<7 else (145. if u.k==8 else 45.+u.aura*4.)
	var factor=Army.ARMOR[v.k]*army.power[u.s]/army.power[v.s]
	factor*=attack_factor(u)/defense_factor(v)
	if u.k<7:factor*=Army.MATCH[kind][v.k]*.01
	elif u.k==7 and not u.skill:
		factor*=personal_attack(u)
		if weapon(u,v.p)=="射箭":factor*=Army.MATCH[3][v.k]*.01
	if land[v.p] in ["树林","丘陵"]:factor*=.8
	if kind==3:factor*=1.-bow_cover(u,v.p)*.01
	elif cover_percent:factor*=1.-cover_percent*.01
	if v.guard:factor*=.72
	factor*=1.-disruption(u)
	if v.effects:factor*=1.+disruption(v)
	if u.k in [4,5] and u.moved:factor*=1.2
	return clampi(roundi(base*factor),1,army.count[v.id])

# Only a direct order against a living target spends the escort's action.
# Use the formation's legal reach and cover, never the officer's selected skill.
func joint_officer(u,kind):
	if u.k>=7 or kind not in ["攻击","伤将"] or not active(u):return null
	var hero=units.get(companion(u))
	if not hero or not active(hero) or hero.mp<=0 or hero.hp<=0:return null
	return hero

func joint_damage(hero,v,cover_percent):
	var basic=hero.duplicate()
	basic.skill=""
	return damage(basic,v,cover_percent)

func preview(u,p,area=null):
	var kind=target(u,p,area)
	if kind=="":return []
	if kind in arts.RANGE:
		var r=arts.forecast(self,u,p)
		return [kind,roundi(r.value*(1.-r.odds*.005)),0]
	var ally=joint_officer(u,kind)
	var id=occupant(p)
	var hit=0
	var back=0
	match kind:
		"斩将","射将","伤将":
			var hero=units[occupant(p,true)]
			var amount=duel_damage(u,hero) if kind!="伤将" else officer_hit(u,hero)
			if kind=="射将":
				var rate=.65 if u.title in ARCHERS else .45
				rate*=1.+u.get("gear",{}).get("shot",0)*.01
				rate*=1.-hero.get("gear",{}).get("evade",0)*.01
				amount=maxi(1,floori(amount*rate))
			if ally:amount+=officer_hit(ally,hero)
			hit=mini(hero.hp,amount)
			if kind=="斩将":back=escort_hit(u,hero)
		"破墙":
			var men=army.count[u.id] if u.k==6 else mini(3000,army.count[u.id])
			var rate=FIRE_ARROW_RATE if u.k==3 else BREAK[0 if not urban() and u.k in [4,5] else u.k]
			if u.k==6 and fire_support(u):rate*=1.+FIRE_ENGINE_PERCENT*.01
			hit=mini(wall_hp(p),ceili(men*rate*attack_factor(u)))
		"攻击":
			var v=units[id]
			hit=damage(u,v)
			if ally:hit=mini(army.count[id],hit+joint_damage(ally,v,bow_cover(u,p)))
			if u.k<7 and attack_type(u,p) not in [3,6] and v.k not in [3,6] and hit<army.count[id] and not breaks(v,hit):
				back=mini(army.count[u.id]-1,roundi(damage(v,u)*.45))
	return [kind,hit,back]

func detach(u):
	ladder.drop(u)
	var carried=companion(u)
	if carried>=0:units[carried].bound=-1
	units.erase(u.id)

func projected(u,delta):
	var h=commander(u)
	return Lead.adjust(u.resolve,delta,h.lead if h and h.p==u.p else 0)

func breaks(u,hit):
	var n=army.count[u.id]
	return hit<n and hit*5>n and projected(u,-10)<=0

func shift(u,delta):
	if u==null or u.k>=7 or not units.has(u.id):return
	u.resolve=projected(u,delta)
	if u.resolve>0:return
	# The stack leaves the tactical roster, but its men stay in the survivor ledger.
	routed[u.s]+=army.count[u.id]
	detach(u)
	note+=" · "+u.title+"溃退"
	for v in units.values():
		if v.s==u.s and v.k<7 and dist(u.p,v.p)==1:shift(v,-8)

func encourage(side):
	for v in units.values():
		if v.s==side:shift(v,10)

func fallen(hero,source=null):
	var bound=hero.bound
	units.erase(hero.id)
	if source:shift(units.get(source.bound) if source.k==7 else source,15)
	for v in units.values():
		if v.s==hero.s and v.k<7 and (hero.primary or v.id==bound):
			shift(v,-25 if v.id==bound else -20)

func hurt(id,n,source=null):
	if not units.has(id):return
	var v=units[id]
	var before=army.count[id]
	army.count[id]=maxi(0,before-n)
	if not army.count[id]:detach(v)
	elif n*5>before:shift(v,-10)
	if source and not units.has(id):shift(units.get(source.bound) if source.k==7 else source,10)

func attack(u,p):
	if u.skill in arts.RANGE:return arts.cast(self,u,p)
	var via={}
	var area=movement(u,via,true) if officer_skill(u) else null
	var row=preview(u,p,area)
	if not row:return false
	charge_path=[]
	if row[0]=="斩将":
		# Freeze the path before hold() consumes movement and the target may fall.
		var cell=p
		while cell!=u.p:
			charge_path.push_front(cell)
			cell=via[cell]
		charge_path.push_front(u.p)
	var id=occupant(p)
	trace=[u.p,p]
	trace_actor=u.id
	var ally=joint_officer(u,row[0])
	if ally:
		ally.skill=""
		hold(ally,false)
	hold(u,false)
	note=u.title+" · "+(weapon(u,p) if u.k==7 or close_combat(u,p) else row[0])+" %d  反击 %d"%[row[1],row[2]]
	match row[0]:
		"破墙":
			if fire_support(u):note=("火箭破门" if u.k==3 else "火箭投石")+" −%d"%row[1]
			var key=wall_key(p)
			forts[key]-=row[1]
			if urban():
				army.wall=mini(army.wall,ceili(spec.gate_hp*forts[key]/wall_max[key]))
			elif key==city:army.wall=forts[key]
			if not forts[key]:
				if ladder.raised and ladder.top==key:ladder.destroy()
				note=land[p]+"已破"
				if key==gate or (not urban() and key==city):encourage(u.s)
				if urban():
					land[p]="缺口"
					note+=" · 由缺口进占主城"
				elif key==city:
					units[14].done=true
		"斩将","射将","伤将":
			var hero=units[occupant(p,true)]
			hero.hp-=row[1]
			if row[2]:u.hp-=row[2]
			note="%s −%d"%[hero.title,row[1]]
			if hero.hp<=0:
				fallen(hero,u)
				note+=" 败退"
			if row[2]:
				note+=" · 护卫反击 %s −%d"%[u.title,row[2]]
				if u.hp<=0:
					fallen(u,hero)
					note+=" 败退"
			elif row[0]=="射将":note+=" · 射将无反击"
			elif row[0]=="斩将":note+=" · 无护卫反击"
		"攻击":
			var target=units[id]
			hurt(id,row[1],u)
			if row[2]:hurt(u.id,row[2],target)
	if ally:note=ally.title+"合击 · "+note
	check_rout(1-u.s)
	return true

func unled(side):
	if not deployed[side]:return false
	for u in units.values():
		if u.s==side and u.k==7 and u.hp>0:return false
	return true

func check_rout(side):
	if winner>=0:return
	# Check both sides after a single impact, including a lethal escort reply.
	# Simultaneous loss of both commands leaves the ordinary objectives in play.
	var fallen=[unled(0),unled(1)]
	var open=breached()
	for loser in [side,1-side]:
		var defeated=army.total(loser)<=routed[loser] or Army.Protocol.total(army.split(loser)[-1-loser])==0
		var yield_army=fallen[loser] and not fallen[1-loser]
		if not defeated and not yield_army:continue
		if loser!=army.attacker and not open:
			note=("守将已退" if yield_army else "守军已溃败")+("，进占主城或破墙" if ladder.present else "，仍须破墙")
			continue
		if yield_army and army.total(loser)>0:
			surrendered=true
			end(1-loser,("我方" if loser==0 else "敌方")+"武将全退，余兵 %d 人投降"%army.total(loser))
		else:end(1-loser,"主力溃败")
		return
