extends RefCounted

# One piece of siege equipment. It has no troop ID, HP, officer slot or
# entry in the survivor ledger. A raised ladder is an edge, never a breach.
const FOOT=[0,1,2,3]
const PRIORITY=[1,2,0,3]
var present=false
var bound=-1
var foot=Vector2i(-99,-99)
var top=Vector2i(-99,-99)
var mp=0
var raised=false
# A climb is one formation order, never a split in the casualty ledger.
const PER_ROUND=1000
# A single outside hex has two consecutive states: climbing and posted.
# top is the connected wall section, never the ladder's own coordinate.
var rider=-1
var climber=-1
var progress=0
var used_turn=-1

static func rounds(men):
	return ceili(maxi(0,men)/float(PER_ROUND))

func remaining(b):
	if climber<0:return 0
	# Losses never teleport the stack during the defender's phase.
	return maxi(0,rounds(b.army.count[climber]-progress))

func status(b):
	if climber<0:return ""
	var men=b.army.count[climber]
	if remaining(b)==0:return "%s · 待登顶"%b.units[climber].title
	return "%s攀梯 %d/%d · 余%d轮"%[b.units[climber].title,mini(men,progress),men,remaining(b)]

func cancel():
	climber=-1
	progress=0

func destroy():
	cancel()
	rider=-1
	present=false
	raised=false

func occupied_by(u):
	return climber>=0 and (u.id==climber or (u.k==7 and u.bound==climber))


func setup(b):
	var team=b.army.attacker
	var engine=team*7+6
	if not b.urban() or not b.units.has(engine) or not b.forts.values().any(func(h):return h>0):return
	present=true
	foot=b.units[engine].p
	for k in PRIORITY:
		var id=team*7+k
		if id in b.units:
			bound=id
			foot=b.units[id].p
			break
	if bound<0:
		# Keep the unescorted cart off the catapult tile.
		for d in b.DIR:
			var p=foot+d
			if b.land.get(p,"山峰") not in ["山峰","护城河"] and b.occupant(p)<0 and not b.hostile(p,team):
				foot=p
				break

func copy_from(other):
	present=other.present
	bound=other.bound
	foot=other.foot
	top=other.top
	raised=other.raised
	mp=other.mp
	rider=other.rider
	climber=other.climber
	progress=other.progress
	used_turn=other.used_turn

func carries(u):
	return present and not raised and bound==u.id and u.k in FOOT

func eligible(b,u):
	return u!=null and u.s==b.army.attacker and u.k in FOOT

func ready(b):
	return present and not raised and b.phase==b.army.attacker and b.winner<0

func start_turn(b):
	if not present or b.phase!=b.army.attacker or b.winner>=0:return
	if climber>=0:
		var troop=b.units.get(climber)
		if not eligible(b,troop) or troop.p!=foot or not usable_section(b,top):
			cancel()
			b.note="登墙中止 · 部队或墙段失效"
		elif used_turn==b.turn:
			lock_order(b,troop)
		else:
			advance(b,troop)
		return
	if not ready(b):return
	mp=b.MOVE[6]
	if bound>=0:
		var u=b.units.get(bound)
		if not eligible(b,u):bound=-1
		else:foot=u.p

func follow(b,u,spent,halt):
	if rider==u.id and u.p!=foot:rider=-1
	if carries(u):
		foot=u.p
		mp=0 if halt else maxi(0,mp-spent)
	elif ready(b) and bound<0 and u.p==foot and eligible(b,u):
		bound=u.id

func drop(u):
	if u.id==rider:rider=-1
	if u.id==climber:cancel()
	if carries(u):
		bound=-1
		foot=u.p

func routes(b):
	if not ready(b) or b.hostile(foot,b.phase):return {}
	var costs={foot:0}
	var cart={s=b.phase,k=6}
	var queue=[foot]
	while queue:
		var a=queue.pop_front()
		if a!=foot and (b.stopped(cart,a) or b.occupant(a)>=0):continue
		for d in b.DIR:
			var p=a+d
			if b.column(p)>=b.WALL_X or b.land.get(p,"山峰") in ["山峰","护城河"] or b.hostile(p,b.phase):continue
			var id=b.occupant(p)
			if id>=0 and not eligible(b,b.units[id]):continue
			var cost=costs[a]+b.step_cost(cart,p)
			if cost>mp or cost>=costs.get(p,99):continue
			costs[p]=cost
			queue.append(p)
	return costs

func transfer(b,p):
	var costs=routes(b)
	if not costs.has(p):return false
	var id=b.occupant(p)
	if p==foot and bound>=0:
		bound=-1
		b.note="卸下云梯 · 留在原地"
		return true
	if p==foot and id<0:return false
	mp-=costs[p]
	if b.stopped({s=b.phase,k=6},p):mp=0
	foot=p
	bound=id
	b.note="云梯 · "+("随"+b.units[id].title if id>=0 else "已就位")
	return true

func usable_section(b,p):
	return p!=b.gate and p!=b.tower and b.on_wall(p)

# Only an ally already standing on the landing prevents a new order.
# A defending formation or officer is a legal target, never a passenger.
func clear_section(b,p):
	return usable_section(b,p) and not b.hostile(p,1-b.army.attacker)

func posted(p):
	return raised and rider>=0 and p==foot

func aboard(u):
	return posted(u.p) and (u.id==rider or (u.k==7 and u.bound==rider))

func at_lip(u,p):
	return aboard(u) or (raised and u.id==climber and p==top)

func can_climb(b,u,p):
	if rider>=0 or climber>=0 or used_turn==b.turn:return false
	if not present or not eligible(b,u) or not b.active(u) or u.mp<1:return false
	if u.p!=foot or b.column(foot)!=b.WALL_X-1 or b.dist(foot,p)!=1:return false
	if raised:
		return p==top and usable_section(b,p)
	elif not carries(u) or mp<1:return false
	return clear_section(b,p)

func climb(b,u,p):
	if not can_climb(b,u,p):return false
	raised=true
	top=p
	bound=-1
	mp=0
	climber=u.id
	progress=0
	advance(b,u)
	return true

func lock_order(b,u):
	u.mp=0
	u.moved=true
	u.guard=false
	u.climb_turn=b.turn
	var officer=b.companion(u)
	if officer>=0:b.hold(b.units[officer],false)

func advance(b,u):
	used_turn=b.turn
	progress=mini(progress+PER_ROUND,b.army.count[u.id])
	lock_order(b,u)
	b.trace=[]
	b.trace_actor=-1
	if remaining(b)>0:
		b.note=status(b)
		return
	rider=u.id
	cancel()
	# Vertical animation in place. Do not write to the wall's occupant.
	b.prev={}
	b.trace=[foot,foot]
	b.trace_actor=u.id
	b.note=u.title+"驻守梯顶 · 可攻击，下轮可移上城墙"

func approach(b,u):
	# A single bridge may be the only route. Find a reachable outside
	# staging tile rather than trying to walk straight through the moat.
	var queue=[u.p]
	var via={u.p:u.p}
	var destination=b.VOID
	while queue:
		var a=queue.pop_front()
		if b.column(a)==b.WALL_X-1:
			for d in b.DIR:
				if clear_section(b,a+d):
					destination=a
					break
		if destination!=b.VOID:break
		for d in b.DIR:
			var p=a+d
			if via.has(p) or b.column(p)>=b.WALL_X or not b.can_enter(u,p,a) or b.occupant(p)>=0:continue
			if b.companion(u)>=0 and b.occupant(p,true)>=0:continue
			via[p]=a
			queue.append(p)
	if destination==b.VOID:return false
	var area=b.reach(u)
	while destination!=u.p:
		if destination in area:return b.move(u,destination)
		destination=via[destination]
	return false

func think(b):
	if not present or climber>=0 or b.phase!=b.army.attacker:return false
	if rider>=0:
		var posted_unit=b.units.get(rider)
		if not posted_unit or not b.active(posted_unit):return false
		if b.hostile(top,posted_unit.s):return b.attack(posted_unit,top)
		# AI issues a separate normal movement order only on its own turn.
		if posted_unit.mp>0 and b.occupant(top)<0 and b.occupant(top,true)<0:
			return b.move(posted_unit,top)
		return false
	if raised:
		var next=b.units.get(b.occupant(foot))
		if next and climb(b,next,top):return true
		return false
	if mp<1 or b.column(foot)>=b.WALL_X:return false
	if bound<0:
		var area=routes(b)
		for kind in PRIORITY:
			var friend=b.units.get(b.phase*7+kind)
			if friend and b.active(friend) and friend.p in area:return transfer(b,friend.p)
		return false
	var u=b.units.get(bound)
	if not u or not b.active(u):return false
	for d in b.DIR:
		if climb(b,u,u.p+d):return true
	if u.moved or u.mp<1:return false
	# Use an uncontested gap first. If there is a blocking garrison, seek
	# a second entrance on its flank while the rest of the army attacks.
	if b.breached():
		for p in b.forts:
			if b.wall_hp(p)>0:continue
			var guarded=b.hostile(p,b.phase)
			for d in b.DIR:
				if b.hostile(p+d,b.phase):guarded=true
			if not guarded:return false
	return approach(b,u)
