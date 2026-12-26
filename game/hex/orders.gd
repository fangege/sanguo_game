extends RefCounted
# Position and target preferences. These decisions issue ordinary board orders.
const LINE=[0,1,2,4,5]
const FIRE=[3,6]

func reserve(b,tier):
	# Keep one fast unit fresh until there is a lane, or the assault needs it.
	var pick=-1
	var strength=-1
	var front=0
	for v in b.units.values():
		if v.s!=b.army.attacker or v.k not in LINE:continue
		if b.column(v.p)>=b.WALL_X+int(tier==2):return -1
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
		if v.id==reserve(b,tier):return 1
		# Move the head of the column first so later units can follow.
		if v.k in LINE:return 20+b.column(v.p)*4+[1,4,3,0,0,2][v.k]
		if b.land[v.p] in [b.bridge_name(),"缺口"]:return 80
	elif v.k in LINE:
		return 30+[1,5,4,0,2,3][v.k]
	return rank

func capture(b):
	if b.phase!=b.army.attacker or not b.breached() or b.hostile(b.city,b.phase):return false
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
	for p in b.platforms:
		var guard=b.occupant(p)
		if guard<0 or b.wall_hp(p)<=0:continue
		var shots=ceili(float(b.wall_hp(p))/maxf(1.,3.8*b.army.count[id]))
		if shots>mini(5,b.limit-b.turn-2):continue
		var value=b.army.count[guard]*(1. if b.units[guard].k==3 else 1.4)/shots
		if value>risk:
			best=p
			risk=value
	return best

func gun_goal(b,tier):
	var main=b.brain.entry(b)
	if tier==0 and not b.breached():
		var gun=b.units.get(b.army.attacker*7+6)
		if gun:return b.at(b.WALL_X,gun.p.y)
	if tier==0:return b.VOID if b.breached() else main
	if tier==1:
		if not b.breached():return main
		var bow=b.units.get((1-b.army.attacker)*7+3)
		if bow and bow.p in b.platforms and b.wall_hp(bow.p)>0 and b.turn+4<b.limit:return bow.p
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
	if tier==0:return 0.
	if kind=="破墙":return 0.
	var target=b.units.get(b.occupant(p))
	if target==null or target.s==u.s:return 0.
	var value=0.
	if b.urban():
		if u.s!=b.army.attacker:
			if target.k in LINE:
				value+=90.
				if b.dist(p,b.city)<=b.MOVE[target.k] and b.column(p)>=b.WALL_X:value+=500.
				if tier==2 and b.land[p] in [b.bridge_name(),"缺口"]:value+=260.
			if tier==2 and target.k==6 and not b.breached():value+=420.
		elif u.k==3 and p in b.platforms and b.wall_hp(p)>0:value+=160. if target.k==3 else 100.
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
	return ["骑兵抢先，破墙后追敌，守军迎击","集中破门，抢占主城，守军堵口","投石压城台，留骑抢城，纵深换防"][tier]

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
