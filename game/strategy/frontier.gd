extends RefCounted

# The map is an 80 x 50 odd-row grid. The western wilderness used to
# connect Liangzhou to Nanzhong by an unintended route around the plateau.
const WEST_COLUMNS=34
const SOUTH_ROW=39
const SOUTH_COLUMNS=40
const SITE_RADIUS=4
const ROAD_RADIUS=2
const NOTICE="西部边境 · 禁止行军"
# Keep the existing land passage from Jianning towards Jiaozhi open.
# These waypoints are not roads and confer no movement discount.
const SOUTH_PASS=[[29,35],[31,35],[33,36],[34,38]]

func flood(s,starts,limit):
	var queue=starts.duplicate()
	var depth={}
	for p in starts:depth[p]=0
	var head=0
	while head<queue.size():
		var p=queue[head]
		head+=1
		if depth[p]>=limit:continue
		for n in s.links[p]:
			if n in depth or not s.legal(n):continue
			depth[n]=depth[p]+1
			queue.append(n)
	return depth

# Preserve only the south-bank strip between Jianwei and the Yufu ferry.
# No radius expansion, new road bonuses or exceptions for impassable terrain.
const YANGTZE_BANK=[[31,29],[32,29],[33,28]]

func limits(s):
	# Preserve old western approaches, including tiles occupied by saved convoys.
	var seats=s.cities.keys()
	for xy in s.PRE_SPACING.values():
		var p=s.idx(xy)
		if p%s.w<WEST_COLUMNS:seats.append(p)
	var reach=flood(s,seats,SITE_RADIUS)
	var anchors=s.river.docks.duplicate()
	for route in s.map.roads:
		for xy in route:anchors[s.idx(xy)]=true
	for xy in SOUTH_PASS:anchors[s.idx(xy)]=true
	reach.merge(flood(s,anchors.keys(),ROAD_RADIUS))
	for xy in YANGTZE_BANK:reach[s.idx(xy)]=0
	var blocked={}
	for p in s.cells.size():
		var limit=SOUTH_COLUMNS if int(p/s.w)>=SOUTH_ROW else WEST_COLUMNS
		if p%s.w<limit and p not in reach and s.legal(p):blocked[p]=true
	return blocked

# Older saves may have units outside the new frontier. Follow the old
# land surface to the nearest open slot, avoiding occupied bases and units.
func relocate(s,a):
	var taken={}
	for b in s.armies.values():
		if b.id!=a.id:
			taken[b.p]=true
			if b.path:taken[b.path.back()]=true
	var queue=[a.p]
	var seen={a.p:true}
	var head=0
	while head<queue.size():
		var p=queue[head]
		head+=1
		if s.legal(p) and p not in taken and p not in s.cities and p not in s.river.docks:return p
		for n in s.links[p]:
			if n in seen or (not s.legal(n) and n not in s.frontier and n not in s.barriers):continue
			seen[n]=true
			queue.append(n)
	var fallback=s.graph.get_closest_point(a.pos)
	var best=INF
	for p in s.cities:
		if s.cities[p].side!=a.side:continue
		var d=s.point(p).distance_squared_to(a.pos)
		if d<best:
			fallback=p
			best=d
	return fallback
