extends RefCounted

var water=AStar2D.new()
var docks={}
var opposite={}
var ports={}
var berths={}
var seaports={}
var coasts={}

# Same order as world.json rivers. Keep display strings outside the AStar graph.
const NAMES=["长江","黄河","汉水","珠江","淮河"]
const JUNCTION="夏口 · 长江与汉水合流"
var courses=[]
var junctions=[]

func name_at(pos,radius=10.):
	var closest=radius*radius
	var label=""
	for course in courses:
		if not course.bounds.has_point(pos):continue
		for j in range(1,course.line.size()):
			var point=Geometry2D.get_closest_point_to_segment(pos,course.line[j-1],course.line[j])
			var d=pos.distance_squared_to(point)
			if d<closest:
				closest=d
				label=course.title
	if label!="" and junctions.size()==2:
		var meet=Geometry2D.get_closest_point_to_segment(pos,junctions[0],junctions[1])
		if pos.distance_squared_to(meet)<=minf(closest+3.,radius*radius) and pos.distance_squared_to(meet)<50.:
			return JUNCTION
	return label

func setup(s):
	courses.clear()
	junctions.clear()
	for river in s.map.rivers:
		var line=PackedVector2Array()
		var last=-1
		for xy in river:
			var p=s.idx(xy)
			line.append(s.point(p))
			if courses.size()==2 and courses[0].line.has(s.point(p)):junctions.append(s.point(p))
			if not water.has_point(p):water.add_point(p,s.point(p))
			if last>=0:water.connect_points(last,p)
			last=p
		var bounds=Rect2(line[0],Vector2.ZERO)
		for point in line:bounds=bounds.expand(point)
		courses.append({title=NAMES[courses.size()],line=line,bounds=bounds.grow(11.)})
	for index in s.map.walk.sea_lanes.size():
		var lane=s.map.walk.sea_lanes[index]
		var line=PackedVector2Array()
		var last=-1
		for xy in lane:
			var p=s.idx(xy)
			line.append(s.point(p))
			if not water.has_point(p):water.add_point(p,s.point(p))
			if last>=0:water.connect_points(last,p)
			last=p
		var bounds=Rect2(line[0],Vector2.ZERO)
		for point in line:bounds=bounds.expand(point)
		courses.append({title=s.map.walk.sea_names[index],line=line,bounds=bounds.grow(11.)})
	for f in s.map.walk.crossings:
		var w=s.idx(f.water)
		var x=s.idx(f.banks[0])
		var y=s.idx(f.banks[1])
		opposite[x]=y
		opposite[y]=x
		for xy in f.banks:
			var p=s.idx(xy)
			var delta=s.point(p)-s.point(w)
			var bank=("北岸" if delta.y<0 else "南岸") if delta.y!=0 else ("东岸" if delta.x>0 else "西岸")
			docks[p]=f.name+bank
			berths[p]=[w]
	for site in s.map.sites:
		if site.type!="port":continue
		var p=s.idx(site.at)
		ports[p]=true
		if p not in docks:
			docks[p]=site.name
			berths[p]=[]
		for xy in site.berths:
			if s.idx(xy) not in berths[p]:berths[p].append(s.idx(xy))

	for site in s.map.walk.seaports:
		var p=s.idx(site.at)
		ports[p]=true
		seaports[p]=s.by_id[site.home]
		coasts[p]=site.coast
		docks[p]=site.name
		berths[p]=[s.idx(site.berth)]

func init_owners(s):
	if not s.state.has("fords"):s.state.fords={}
	# Keep the old save key for coastal ports only. A ferry is a link,
	# never a claim, including where its landing shares a settlement.
	for p in s.state.fords.keys():
		if p not in seaports:s.state.fords.erase(p)
	for p in seaports:
		if p not in s.state.fords:
			s.state.fords[p]={side=s.cities[seaports[p]].side,men=300,title=docks[p]}

func public_bank(s,p):
	return p in opposite and p not in s.cities and p not in ports

func bank_label(s,p):
	var info="公共渡口 · 仅渡对岸"
	for a in s.armies.values():
		if a.p==p and a.port<0 and a.men>0 and s.sight.army(s,a):
			return info+" · "+a.names[0]+"部 "+str(a.men)+"人"
	return info

func owner(s,p):
	if p in s.cities:return s.cities[p].side
	return s.state.fords[p].side if p in seaports and p in s.state.fords else ""

func route(src,dest):
	var best=[]
	if src==dest or src<0 or dest<0:return best
	if (src in opposite and src not in ports) or (dest in opposite and dest not in ports):return best
	for x in berths.get(src,[src]):
		if not water.has_point(x):continue
		for y in berths.get(dest,[dest]):
			if not water.has_point(y):continue
			var path=Array(water.get_id_path(x,y))
			if not path:continue
			if src==x:path.pop_front()
			if dest!=y:path.append(dest)
			if not best or path.size()<best.size():best=path
	return best

func launch(s,a,dest):
	if s.protected_at(a.side,dest) and not s.borrowed(a.side,dest):return false
	if a.side!=s.player or s.event or a.voyage or a.retreat:return false
	if dest not in ports and not water.has_point(dest):
		s.msg("远航须在港口上岸，普通渡口只通对岸")
		return false
	if a.port<0:
		if a.p not in ports or owner(s,a.p)!=a.side or a.pos.distance_to(s.point(a.p))>.1:
			s.msg("渡口只能到对岸，远航须从己方港口出发")
			return false
		if s.hostile(a.p) or (a.p in s.cities and s.war.current(s,s.cities[a.p])):
			s.msg("港口受阻，无法启航")
			return false
		if a.p in s.cities and s.cities[a.p].ships<=0:
			s.msg("请先在港口造船")
			return false
	if s.occupied(a,dest,true):s.msg("水路终点已有友军");return false
	var course=route(a.p,dest)
	if not course:
		s.msg("没有连通的航道")
		return false
	if not s.points(a):
		s.msg("本回合行动点已用尽")
		return false
	a.erase("station")
	s.stop(a)
	if a.port<0:
		if a.p in s.cities:s.cities[a.p].ships-=1
		a.port=a.p
		a.trail=[]
	a.outbound=a.get("trail",[]).duplicate()+course
	a.voyage=course
	a.mode="水上行军"
	return true

func land(s,a):
	a.port=-1
	a.erase("trail")
	a.erase("local_ferry")
	a.landed=s.state.day
	for n in a.names:
		s.heroes[n].march_day=s.state.day
		s.heroes[n].mp=0
	if a.side==s.player:s.msg("已上岸，本回合行动点归零")

func contest(s,a,p):
	if s.protected_at(a.side,p):return false
	var post=s.state.fords[p]
	var guard=post.men
	s.event={kind="提示",id=a.id,p=p,f=-2,left=a.names.duplicate(),right=[],title=post.title,own=a.men,other=guard,force_left=s.economy.army_force(s,a),force_right=guard,enemy_plan=0,rank=s.growth.rank(s,a.names)}
	s.growth.forecast(s.event,s.growth.best(s,a.names))
	a.erase("station")
	s.stop(a)

func capture(s,p,side):
	if s.protected_at(side,p):return false
	var post=s.state.fords[p]
	var announce=s.sight.seen(p) or side==s.player or post.side==s.player
	post.side=side
	post.men=300
	s.revision+=1
	if announce:s.bulletin(p,"海港",s.cfg.factions[side]+"军占领"+post.title)

# An AI crossing reaches the defender's tile before field combat. Clear
# the landing without converting survivors into a permanent garrison.
func free_shore(s,a):
	for q in s.links[a.p]:
		if q in s.cities or q in docks or not s.war.land_edge(s,q,a.p):continue
		if s.armies.values().any(func(b):return b.p==q and b.port<0):continue
		return q
	return -1

func separate(s,winner,loser):
	if winner.p!=loser.p or not public_bank(s,loser.p) or loser.men<=0:return
	var q=free_shore(s,loser)
	if q<0:
		# No safe adjacent hex. The landing cannot be completed this turn.
		q=winner.get("bank",-1)
		if opposite.get(winner.p,-2)!=q:return
		winner.p=q
		winner.pos=s.point(q)
		s.regent.withdraw(s,winner)
		return
	s.stop(loser)
	loser.p=q
	loser.pos=s.point(q)
	s.revision+=1
