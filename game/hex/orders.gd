extends RefCounted
# Position and target preferences. These decisions issue ordinary board orders.
const LINE=[0,1,2,4,5]
const FIRE=[3,6]

# Occupation ends the battle instantly. If enemy line troops can reach the
# keep next turn, secure it before considering any pursuit beyond the breach.
func protect_keep(b):
	if not b.access_open():return false
	var id=b.occupant(b.city)
	if id>=0:return false
	var routes=null
	var urgent=false
	for v in b.units.values():
		if v.s==b.phase or v.k not in LINE:continue
		var pace=b.MOVE[v.k]+b.arts.move_bonus(v)
		if b.dist(v.p,b.city)>pace:continue
		if routes==null:routes=b.brain.distances(b,b.city)
		if routes.get(v.p,99)<=pace:
			urgent=true
			break
	if not urgent:return false
	var pick=null
	var high=0.
	for u in b.units.values():
		if not b.active(u) or u.moved or u.k not in LINE or b.column(u.p)<b.WALL_X:continue
		if b.city not in b.reach(u):continue
		var score=b.army.count[u.id]/b.Army.ARMOR[u.k]
		if u.k in [1,2]:score*=1.5
		if score>high:
			high=score
			pick=u
	if pick and b.move(pick,b.city):
		b.note=pick.title+" 坚守主城"
		return true
	return false

# Compare the current shot with legal wall moves before a nearby decoy consumes
# the archer's action. A catapult never fires after moving. No board mutation
# for hypothetical shots and no changes to range, damage or action points.
func counter_fire(b,tier):
	if invaded(b):return false
	var enemies=threats(b)
	var bow=b.units.get(7*b.phase+3)
	if not bow or not b.active(bow) or bow.moved or bow.mp<=0:return false
	var area=b.reach(bow)
	var best=bow.p
	var top=-INF
	var bow_target=false
	for p in area:
		if p!=bow.p and (not b.on_wall(p) or p in b.arts.fires):continue
		var candidate=bow.duplicate()
		candidate.p=p
		candidate.moved=p!=bow.p
		var score=-2.*area[p]
		if b.on_wall(p):score+=38.
		var hit=0.
		for foe in enemies:
			var row=b.preview(candidate,foe.p)
			if not row or row[0]!="攻击":continue
			var weight=1. if foe.k==3 else 1.15
			if b.dist(p,foe.p)==1:weight*=.6
			hit=maxf(hit,200.+weight*row[1])
		if hit>0.:
			score+=hit
			bow_target=true
		elif not enemies.is_empty():continue
		else:
			# Before contact, cover the enemy approach instead of waiting at
			# the spawn section, even if an enemy is one step beyond range.
			var focus=b.gate.y
			var near=99
			for enemy in b.units.values():
				if enemy.s==b.phase or enemy.k>=7:continue
				var distance=b.WALL_X-b.column(enemy.p)-int(enemy.k in FIRE)*2
				if distance<near:
					near=distance
					focus=enemy.p.y
			score-=absi(p.y-focus)*7.
			if b.breached() or b.turn>2:continue
		if tier==2:score-=danger(b,bow,p)*12.
		if score>top:
			top=score
			best=p
	if best!=bow.p and (bow_target or not b.on_wall(bow.p) or b.turn==1):
		if b.move(bow,best):
			b.note="弓兵登墙 · 压制城外远程" if bow_target else "弓兵登墙 · 控制来路"
			return true
	return false

# Reverse distance to an interception tile. The intact gate has a two-step
# ground exit, while rubble and bridges are ordinary terrain. Ignore friendly
# congestion here, then filter every actual destination through movement().
func pursuit_field(b,target):
	var cost={}
	var queue=[]
	for d in b.DIR:
		var p=target.p+d
		if b.land.get(p,"山峰") in ["山峰","护城河"] or b.on_wall(p) or b.hostile(p,b.phase):continue
		cost[p]=0
		queue.append(p)
	while queue:
		var p=queue.pop_front()
		var edges=[]
		for d in b.DIR:edges.append(p+d)
		if b.on_wall(b.gate):edges.append_array(b.door_exits(p))
		for q in edges:
			if b.land.get(q,"山峰") in ["山峰","护城河"] or b.on_wall(q) or b.hostile(q,b.phase):continue
			var step=cost[p]+b.dist(p,q)
			if step>=cost.get(q,99):continue
			cost[q]=step
			queue.append(q)
	return cost

func covered_by_fire(b,target):
	for v in b.units.values():
		if v.s!=b.phase or v.k not in FIRE or b.dist(v.p,target.p)>b.radius(v):continue
		if v.k==3 and not b.clear_shot(v.p,target.p):continue
		if b.screened(v.p,target.p) and not b.bow_cover(v,target.p):continue
		if b.damage(v,target)>=b.army.count[target.id]*.12:return true
	return false

# Once the curtain has a hole, defenders may intercept across several turns.
# Leave a line unit behind and avoid sending the last commander out as bait.
func counter_push(b,tier):
	if invaded(b) or b.raid_turn==b.turn:return false
	var targets=threats(b)
	if not targets:return false
	var count=0
	var outside=0
	var near=false
	var can_capture=false
	var ready=false
	for v in b.units.values():
		if v.k not in LINE:continue
		if v.s==b.phase:
			count+=1
			if b.active(v) and not v.moved and v.mp>0:ready=true
			if b.column(v.p)<=b.WALL_X:outside+=1
		else:
			can_capture=true
			if b.column(v.p)>=b.WALL_X-2:near=true
	var cap=mini(count-int(can_capture or count>1),2 if tier>0 and not near else 1)
	if cap<=0 or not ready:return false
	var best=null
	var score=-INF
	for target in targets:
		var covered=covered_by_fire(b,target)
		if covered and near:continue
		var pikes=tier>0 and near and b.units.values().any(func(v):return v.s!=b.phase and v.k==2 and b.dist(v.p,target.p)<=1)
		var field=pursuit_field(b,target)
		for u in b.units.values():
			if u.k not in LINE or not b.active(u) or u.moved or u.mp<=0 or u.p not in field:continue
			if u.p==b.city and can_capture:continue
			var deployed=b.column(u.p)<=b.WALL_X
			if not deployed and outside>=cap:continue
			var passenger=b.units.get(b.companion(u))
			if passenger and (b.brain.last_officer(b,passenger) or passenger.hp<=50):continue
			if b.army.count[u.id]<maxi(20,ceili(b.army.initial[u.id]*.15)):continue
			if field[u.p]==0:continue
			var area=b.reach(u)
			for p in area:
				if p not in field or field[p]>=field[u.p] or p in b.arts.fires or b.occupant(p,true)>=0:continue
				var immediate=field[p]==0
				if covered and not immediate and not deployed:continue
				if passenger and b.brain.exposure(b,passenger,p,u)+25.>=passenger.hp:continue
				var risk=danger(b,u,p)
				var value=-field[p]*20.-risk*(6.+tier*3.)-area[p]*.3
				if deployed:value+=30.
				if u.k in [4,5]:value+=(-80.*tier if pikes else 16.)
				if target.k==3:value+=10.
				if immediate:
					value+=120.+minf(65.,b.damage(u,target)*.12)
				elif not deployed and near and b.column(p)<b.WALL_X:continue
				if value>score:
					best={unit=u,dest=p,target=target}
					score=value
	if not best or not b.move(best.unit,best.dest):return false
	b.raid_turn=b.turn
	b.note=best.unit.title+" 反击 · 逼近"+best.target.title
	return true


func reserve(b,tier):
	# Keep one fast unit fresh until there is a lane, or the assault needs it.
	var pick=-1
	var strength=-1
	var front=0
	for v in b.units.values():
		if v.s!=b.army.attacker or v.k not in LINE:continue
		if b.column(v.p)>=b.WALL_X or (tier==2 and b.breached()):return -1
		front+=1
		if v.k not in [4,5]:continue
		var score=b.army.count[v.id]*b.MOVE[v.k]
		if score>strength:
			pick=v.id
			strength=score
	return pick if front>=3 and b.turn+4<b.limit else -1

func priority(b,v,tier):
	var rank=[4,6,5,7,3,3,8,2,9][v.k]
	if v.k==7 and not v.moved:return 100
	if v.k>=7:return rank
	if b.city==b.VOID:
		if tier==0:return [4,6,5,3,9,8,7][v.k]
		return [6,9,8,7,4,5,3][v.k]
	if not b.urban():return rank
	if tier==0:return [6,5,4,3,9,8,7][v.k]
	if v.s==b.army.attacker:
		if not b.breached() and v.k==6:return 90
		if b.breached() and tier==2 and v.k in LINE and b.column(v.p)<b.WALL_X and b.dist(v.p,b.city)<=v.mp+2:return 68
		if v.id==reserve(b,tier):return 1
		# Move the head of the column first so later units can follow.
		if v.k in LINE:return 20+b.column(v.p)*4+[1,4,3,0,0,2][v.k]
		if b.land[v.p] in [b.bridge_name(),"缺口"]:return 80
	elif v.k in LINE:
		return 30+[1,5,4,0,2,3][v.k]
	return rank

func capture(b):
	if b.phase!=b.army.attacker or not b.access_open() or b.hostile(b.city,b.phase):return false
	for v in b.units.values():
		if not b.active(v) or v.k not in LINE or b.dist(v.p,b.city)>v.mp:continue
		if b.city in b.reach(v) and b.move(v,b.city):return true
	return false

func rotate(b):
	# Exchange a depleted unit with an adjacent fresh one before either acts.
	# Both units pay MP. A moved unit cannot trigger a second rotation.
	for front in b.units.values():
		if not b.active(front) or front.k not in LINE or front.moved:continue
		if b.land[front.p] not in ["缺口",b.bridge_name()] and b.dist(front.p,b.city)>2:continue
		if b.army.count[front.id]*2>b.army.initial[front.id]:continue
		var best=null
		var power=0.
		for back in b.units.values():
			if not b.active(back) or back.k not in LINE or back.moved:continue
			if back.p==b.city or b.dist(front.p,back.p)!=1:continue
			if b.dist(back.p,b.city)<=b.dist(front.p,b.city) and front.s==b.army.attacker:continue
			if b.column(back.p)<b.column(front.p) and front.s!=b.army.attacker:continue
			if b.army.count[back.id]<=b.army.count[front.id]*1.6:continue
			var value=b.army.count[back.id]/b.Army.ARMOR[back.k]
			if value<=power or not b.swap_plan(front,back.p).has("other"):continue
			var rider=b.units.get(b.companion(back))
			if rider and rider.hp<=45:continue
			best=back
			power=value
		if best and b.move(front,best.p):
			b.note="换防 · "+best.title+" 接替 "+front.title
			return true
	return false

func battery(b):
	# A protected firing deck can be worth opening even after the gate falls.
	var id=b.army.attacker*7+6
	if not b.units.has(id) or b.turn+4>=b.limit:return b.VOID
	var best=b.VOID
	var risk=0.
	for p in b.forts:
		var guard=b.occupant(p)
		if guard<0 or b.wall_hp(p)<=0 or b.units[guard].k not in FIRE:continue
		var shots=ceili(float(b.wall_hp(p))/maxf(1.,3.8*b.army.count[id]))
		if shots>mini(5,b.limit-b.turn-2):continue
		var value=b.army.count[guard]*(1. if b.units[guard].k==3 else 1.4)/shots
		if value>risk:
			best=p
			risk=value
	return best

# Use the same legal damage preview as the player. Never count a shot
# after movement or use a tower as an obstacle once its wall has fallen.
func battery_target(b,tier,main):
	if not b.tower_ready():return b.VOID
	var gun=b.units.get(b.army.attacker*7+6)
	if not gun or not b.active(gun) or gun.moved:return b.VOID
	var hit=b.preview(gun,b.tower)
	if not hit or hit[0]!="破墙":return b.VOID
	var rounds=ceili(float(b.wall_hp(b.tower))/hit[1])
	var left=b.limit-b.turn+1
	if b.breached():
		if tier==0 or left<=rounds+1:return b.VOID
		if rounds==1:return b.tower
		if tier==2 and rounds<=3 and not b.units.values().any(func(v):return v.s==b.army.attacker and v.k in LINE and b.column(v.p)>b.WALL_X):
			return b.tower
		return b.VOID
	if main==b.tower:return main
	var door=b.preview(gun,main)
	if not door:return b.tower if rounds+2<=left else b.VOID
	var push=ceili(float(b.wall_hp(main))/door[1])
	if push==1:return main
	if rounds==1:return b.tower
	if tier==0 or rounds+3>left:return b.VOID
	if rounds<=push:return b.tower
	# Trade at most one extra salvo for ending sustained fire. Do not
	# abandon a partially breached gate or split fire with nearby infantry.
	if tier==2 and rounds==push+1 and b.wall_hp(main)==b.wall_max[main] and b.tower_level>=2:
		for friend in b.units.values():
			if friend.s==gun.s and friend.k in [0,1,2] and b.dist(friend.p,main)==1:return main
		return b.tower
	return b.VOID

func gun_goal(b,tier):
	var main=b.brain.entry(b)
	var pick=battery_target(b,tier,main)
	if pick!=b.VOID:return pick
	if tier==0 and not b.breached():
		var gun=b.units.get(b.army.attacker*7+6)
		if gun:return b.at(b.WALL_X,gun.p.y)
	if tier==0:return b.VOID if b.breached() else main
	if tier==1:
		if not b.breached():return main
		var bow=b.units.get((1-b.army.attacker)*7+3)
		if bow and b.on_wall(bow.p) and b.turn+4<b.limit:return bow.p
		return b.VOID
	# Archers can suppress the crew. Keep the engine on the shortest line to
	# the gate rather than diverting into the extended fire of a manned tower.
	var archers=b.units.get(7*b.army.attacker+3)
	if not b.breached() and archers!=null:return main
	var deck=battery(b)
	if deck!=b.VOID:
		# Prefer taking out the bow tower. Finish a partly broken gate first.
		if b.wall_hp(b.gate)>0 and b.wall_hp(b.gate)<b.wall_max[b.gate]:return b.gate
		if b.breached() or b.units[b.occupant(deck)].k==3:return deck
	if not b.breached():return main
	# Open a second lane next to a blocked passage, never a third.
	if b.turn+3<b.limit and b.forts.values().count(0)==1 and b.hostile(main,b.army.attacker):
		for y in [main.y-1,main.y+1]:
			var p=b.at(b.WALL_X,y)
			if b.wall_hp(p)>0:return p
	return b.VOID

func post(b,u,tier,gap):
	var keep=b.city
	if tier==2:
		# Defend the inner court and meet troops that have entered it.
		return [b.at(10,3),b.at(10,4),b.at(10,5),keep,b.at(11,2),b.at(11,6)][u.k]
	var y=clampi(gap.y,1,7)
	if tier==1:
		return [b.at(9,y-1),b.at(9,y),b.at(9,y+1),keep,b.at(10,y-2 if y>1 else 0),b.at(10,mini(8,y+2))][u.k]
	return [b.at(10,y),b.at(9,y),b.at(9,y+1),keep,b.at(10,y-1),b.at(9,y-1)][u.k]

func attack_score(b,u,p,kind,tier):
	if kind=="破墙":return 0.
	var target=b.units.get(b.occupant(p))
	if target==null or target.s==u.s:return 0.
	var value=0.
	if b.urban() and u.s!=b.army.attacker and target.k in FIRE and b.column(target.p)<b.WALL_X and not invaded(b):
		if u.k in FIRE or u.k in LINE:value+=300.+tier*65.
	if tier==0:return value
	if b.urban():
		if u.s!=b.army.attacker:
			if target.k in LINE:
				value+=90.
				if b.dist(p,b.city)<=b.MOVE[target.k] and b.column(p)>=b.WALL_X:value+=500.
				if tier==2 and b.land[p] in [b.bridge_name(),"缺口"]:value+=260.
			if tier==2 and target.k==6 and not b.breached():value+=420.
		elif u.k==3 and b.on_wall(p):value+=160. if target.k==3 else 100.
		elif p==b.city:value+=1200.
		elif b.land[p]=="缺口":value+=380.
	elif tier==2 and target.k in FIRE:value+=130.
	return value

# Estimate immediate response to a candidate step. Only adjacent or ranged
# enemies with a clear line contribute, never give the AI extra movement.
func danger(b,u,p):
	var loss=0.
	for foe in b.units.values():
		if foe.s==u.s or foe.k>=7:continue
		var d=b.dist(foe.p,p)
		if d>b.radius(foe) or (b.screened(foe.p,p) and not b.bow_cover(foe,p)):continue
		if foe.k==3 and d>=2 and not b.clear_shot(foe.p,p):continue
		loss+=b.army.count[foe.id]*b.Army.MATCH[b.attack_type(foe,p)][u.k]*.0035*b.Army.ARMOR[u.k]*(1.-b.bow_cover(foe,p)*.01)
	return minf(1.5,loss/maxi(1,b.army.count[u.id]))

func description(b):
	var tier=b.brain.level(b)
	if not b.urban():
		return ["就近追击，骑兵先行","步兵掩护，远程保持射距","骑兵寻侧翼，预判反击后集火"][tier]
	return ["骑兵抢先，守军登墙还击","集中破门，守军追击城外射手","压制墙头，守军截击与换防"][tier]

func nearest(b,u,origin):
	var best=origin
	var distance=99
	for v in b.units.values():
		if v.s==u.s or v.k>=8 or b.wall_hp(v.p)>0:continue
		var d=b.dist(v.p,u.p)
		if d<distance:
			best=v.p
			distance=d
	return best

# Field movement. Prefer a reachable exposed back line over simply chasing
# the closest regiment. A blocked route retains the ordinary nearest goal.
func flank(b,u,area,goal):
	var best=goal
	var high=-INF
	for enemy in b.units.values():
		if enemy.s==u.s or enemy.k not in FIRE:continue
		for d in b.DIR:
			var p=enemy.p+d
			if p not in area:continue
			var gain=b.damage(u,enemy)-danger(b,u,p)*b.army.count[u.id]*.55-area[p]
			if gain>high and gain>0.:
				high=gain
				best=enemy.p
	return best

func formation_cost(b,u,p,goal,tier):
	var distance=b.dist(p,goal)
	var cost=0.
	if u.k in FIRE:
		var reach=b.radius(u,p)
		if distance<=reach:
			cost-=16.*(distance-1)
			if u.k==3 and distance>=2 and not b.clear_shot(p,goal):cost+=22.
	if u.k in [4,5] and distance>1 and b.turn<=3:
		var support=99
		for ally in b.units.values():
			if ally.s==u.s and ally.k in [1,2]:support=mini(support,b.dist(p,ally.p))
		if support<99:cost+=maxi(0,support-2)*13.
	if tier==2:
		cost+=danger(b,u,p)*(8. if u.k in [1,2] else 17.)
		if b.land[p] in ["树林","丘陵"]:cost-=2.
	return cost

# Only threats close enough to shoot the perimeter matter. The defender
# uses the same range, terrain and intact-wall checks as the battle board.
func threats(b):
	var result=[]
	for v in b.units.values():
		if v.s==b.phase or v.k not in FIRE or b.column(v.p)>=b.WALL_X:continue
		if b.WALL_X-b.column(v.p)>b.radius(v):continue
		result.append(v)
	return result

func fire_risk(b,p,enemies):
	var risk=0.
	for v in enemies:
		if b.dist(v.p,p)>b.radius(v):continue
		if v.k==3 and not b.clear_shot(v.p,p):continue
		var cover=b.bow_cover(v,p)
		if not cover and b.screened(v.p,p):continue
		risk+=b.army.count[v.id]*(1.-cover*.01)
	return risk

func invaded(b):
	for v in b.units.values():
		if v.s!=b.phase and b.column(v.p)>=b.WALL_X and v.k<8:return true
	return false

# Retreat only as far as necessary, preserving a blocking line within reach
# of the gate. Do not return to a threatened post just because it is empty.
func take_cover(b,u,passenger,clear_door=false):
	if b.column(u.p)<=b.WALL_X or invaded(b):return false
	var enemies=threats(b)
	if not enemies:return false
	var best=u.p
	var cost=INF
	var area=b.reach(u)
	for p in area:
		if b.column(p)<=b.WALL_X or (clear_door and p==b.inner_door()):continue
		if p in b.arts.fires and p!=u.p:continue
		if p!=u.p and b.occupant(p,true)>=0:continue
		var distance=b.dist(b.gate,p)
		var value=fire_risk(b,p,enemies)+area[p]*1.4+distance*2.
		if u.k in [4,5]:value+=abs(p.y-b.gate.y)*.65
		if b.breached() and p==b.city:value-=15.
		if passenger and p!=u.p and b.brain.exposure(b,passenger,p,u)+b.brain.reserve_hp(b,passenger)>=passenger.hp:continue
		if value<cost:
			cost=value
			best=p
	if clear_door and best==u.p:return false
	if best==u.p:
		b.hold(u,true)
	else:
		if not b.move(u,best):return false
		b.note=u.title+(" 让出门道" if clear_door else " 调整防线 · 避开射程")
	return true

# Estimate the nearest supporting troops. A hard defender looks farther
# for a second line or a pike formation. No difficulty changes damage.
func safe_target(b,u,target,tier):
	if b.army.count[u.id]<maxi(40,ceili(b.army.initial[u.id]*.3)):return false
	var support=0.
	for v in b.units.values():
		if v.s==u.s or v.k>=7 or v.id==target.id:continue
		var d=b.dist(v.p,target.p)
		if v.k in LINE and d<=tier+1:
			var weight=1.5 if u.k in [4,5] and v.k==2 else 1.
			support+=b.army.count[v.id]*weight*(1. if d<=2 else .6)
		elif tier>0 and v.k in FIRE and d<=b.radius(v):support+=b.army.count[v.id]*.35
	var strength=b.army.count[u.id]*(1.35 if u.k in [4,5] else 1.)
	return strength>=support*[.7,1.,1.25][tier]+b.army.count[target.id]*.28

func reserve_count(b,side):
	var n=0
	for v in b.units.values():
		if v.s==side and v.k in LINE and b.column(v.p)>b.WALL_X:n+=1
	return n

# A detached unit must have an escape plan. Once the artillery withdraws,
# a second line appears or a wall fails, break contact before taking shots.
func recall(b,tier):
	for u in b.units.values():
		if u.k not in LINE or not b.active(u) or u.moved or b.column(u.p)>=b.WALL_X:continue
		# Keep pressure after breaching while shooters remain within siege range.
		if b.breached() and not invaded(b) and threats(b) and (reserve_count(b,u.s)>0 or not b.units.values().any(func(v):return v.s!=u.s and v.k in LINE)) and b.army.count[u.id]*5>=b.army.initial[u.id]:
			if b.companion(u)<0:continue
		var retreat=b.breached() or invaded(b) or reserve_count(b,u.s)==0
		if not retreat:
			retreat=true
			for enemy in threats(b):
				if b.dist(u.p,enemy.p)==1 and safe_target(b,u,enemy,tier):
					retreat=false
					break
		if not retreat:continue
		var best=u.p
		var cost=INF
		var area=b.reach(u)
		for p in area:
			if p in b.arts.fires or (p!=u.p and b.occupant(p,true)>=0):continue
			var value=b.dist(p,b.city)*4.+area[p]*.3+danger(b,u,p)*10.
			if b.column(p)>b.WALL_X:value-=100.
			if value<cost:
				cost=value
				best=p
		if best!=u.p and b.move(u,best):
			b.raid_turn=b.turn
			b.note=u.title+" 撤回城防"
			return true
	return false

func sortie(b,tier):
	if b.breached():return counter_push(b,tier)
	if b.raid_turn==b.turn or invaded(b) or reserve_count(b,b.phase)<2:return false
	for v in b.units.values():
		if v.s==b.phase and v.k in LINE and b.column(v.p)<b.WALL_X:return false
	var plans=[]
	for target in threats(b):
		var covered=false
		for v in b.units.values():
			if v.s!=b.phase or v.k not in FIRE or b.dist(v.p,target.p)>b.radius(v):continue
			if v.k==3 and not b.clear_shot(v.p,target.p):continue
			if not b.screened(v.p,target.p) or b.bow_cover(v,target.p):
				covered=true
				break
		if covered:continue
		for u in b.units.values():
			if not b.active(u) or u.moved or u.k not in LINE or u.mp<=0 or b.companion(u)>=0:continue
			if not safe_target(b,u,target,tier):continue
			# Crossing the doorway costs two steps, including the exit.
			# Only launch if the unit can engage on its crossing turn.
			var exit_cost=99
			for p in b.door_exits(b.inner_door()):
				if b.occupant(p)>=0 or b.occupant(p,true)>=0:continue
				exit_cost=mini(exit_cost,2+maxi(0,b.dist(p,target.p)-1))
			if exit_cost>b.MOVE[u.k]:continue
			var score=(100. if u.k in [4,5] else 0.)+b.army.count[u.id]*.04
			score-=b.dist(u.p,b.inner_door())*4.+exit_cost*3.
			if target.k==6:score+=12.
			if u.p==b.inner_door():score+=35.
			plans.append({unit=u,target=target,score=score})
	plans.sort_custom(func(a,c):return a.score>c.score)
	for plan in plans:
		var u=plan.unit
		var target=plan.target
		var mouth=b.inner_door()
		var blocker=b.units.get(b.occupant(mouth))
		if blocker!=null and blocker.id!=u.id:
			if blocker.k in LINE and b.active(blocker) and not blocker.moved and take_cover(b,blocker,b.units.get(b.companion(blocker)),true):return true
			continue
		var area=b.reach(u)
		var best=u.p
		var cost=INF
		for p in area:
			if p in b.arts.fires or b.occupant(p,true)>=0:continue
			var value=area[p]*.3
			if b.column(p)<b.WALL_X:
				if b.dist(p,target.p)!=1:continue
				value+=danger(b,u,p)*tier*6.-100.
			else:
				var approach=b.dist(p,mouth)
				value+=approach*8.
				if tier>0:
					# Prepare on the safe side of the enemy range ring if
					# the remaining distance can be covered next turn.
					value+=minf(32.,fire_risk(b,p,[target])*.08)
					if approach>b.MOVE[u.k]-2:value+=50.
			if value<cost:
				cost=value
				best=p
		if best==u.p:continue
		if b.move(u,best):
			b.raid_turn=b.turn
			b.note=u.title+(" 出城截击 · "+target.title if b.column(best)<b.WALL_X else " 向城门集结")
			return true
	return false
