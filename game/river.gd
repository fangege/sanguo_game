extends RefCounted

var water=AStar2D.new()
var docks={}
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
		for xy in f.banks:
			var p=s.idx(xy)
			var delta=s.point(p)-s.point(w)
			var bank=("北岸" if delta.y<0 else "南岸") if delta.y!=0 else ("东岸" if delta.x>0 else "西岸")
			docks[p]=f.name+bank
			berths[p]=[w]
	for site in s.map.sites:
		if site.type!="port":continue
		var p=s.idx(site.at)
		if p not in docks:
			docks[p]=site.name
			berths[p]=[]
		for xy in site.berths:
			if s.idx(xy) not in berths[p]:berths[p].append(s.idx(xy))

	for site in s.map.walk.seaports:
		var p=s.idx(site.at)
		seaports[p]=s.by_id[site.home]
		coasts[p]=site.coast
		docks[p]=site.name
		berths[p]=[s.idx(site.berth)]

func init_owners(s):
	if not s.state.has("fords"):s.state.fords={}
	for p in docks:
		if p in s.cities or p in s.state.fords:continue
		var closest=null
		for c in s.cities.values():
			if closest==null or s.point(c.p).distance_to(s.point(p))<s.point(closest.p).distance_to(s.point(p)):closest=c
		if p in seaports:closest=s.cities[seaports[p]]
		s.state.fords[p]={side=closest.side,men=300,title=docks[p]}
	for a in s.armies.values():
		if a.port<0 and a.p in s.state.fords:s.state.fords[a.p].side=a.side

func owner(s,p):
	if p in s.cities:return s.cities[p].side
	return s.state.fords[p].side if p in s.state.fords else ""

func route(src,dest):
	var best=[]
	if src==dest or src<0 or dest<0:return best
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
	if a.port<0:
		if a.p not in docks or (owner(s,a.p)!=a.side and not s.borrowed(a.side,a.p)) or a.pos.distance_to(s.point(a.p))>.1:
			s.msg("请先率军抵达己方渡口，再右键河道下水")
			return false
		if s.hostile(a.p):
			s.msg("须先击退渡口敌军")
			return false
	elif dest not in docks and not water.has_point(dest):
		s.msg("请右键港口或渡口上岸")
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
	if announce:s.bulletin(p,"渡口",s.cfg.factions[side]+"军占领"+post.title)
