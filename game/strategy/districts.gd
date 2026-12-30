extends RefCounted
# Geography belongs to the campaign map. Do not serialize factions, sight or routes here.
var owner={}
var districts={}
var distance={}
var isolated=[]
var via_water=[]
const CROSSING=1000000

func later(a,b):
	if a.x!=b.x:return a.x>b.x
	if a.y!=b.y:return a.y>b.y
	return a.z>b.z

func build(s):
	if owner:return
	var queue=[]
	var roots=s.cities.keys().filter(func(p):return s.cities[p].type=="city")
	roots.sort()
	for p in roots:
		districts[p]=[]
		queue.push_front(Vector3i(0,p,p))
	# Integer centi-costs and a stable city index settle exact ties. Prefer a
	# continuous land path. Only use a crossing for land with no city on it.
	while queue:
		var item=queue.pop_back()
		var p=item.z
		if p in owner:continue
		owner[p]=item.y
		distance[p]=item.x
		if item.x>=CROSSING:via_water.append(p)
		for n in s.graph.weights[p]:
			if n in owner:continue
			var fee=roundi(s.graph.weights[p][n]*100.)
			if s.edge(p,n) in s.crossings:fee+=CROSSING
			var next=Vector3i(item.x+fee,item.y,n)
			queue.insert(queue.bsearch_custom(next,later),next)
	# An isolated pocket is a single dependency. Never add a walkable edge.
	for start in s.graph.weights:
		if start in owner:continue
		var pocket=[start]
		var best=INF
		var seat=-1
		var i=0
		while i<pocket.size():
			var p=pocket[i]
			i+=1
			for n in s.graph.weights[p]:
				if n not in pocket:pocket.append(n)
			for c in roots:
				var d=s.point(p).distance_squared_to(s.point(c))
				if d<best or (d==best and c<seat):
					best=d
					seat=c
		for p in pocket:
			owner[p]=seat
			isolated.append(p)
	for p in owner:districts[owner[p]].append(p)

# A fort, port or coastal landing has one administrative seat but its
# defenders keep their own allegiance. Public ferry banks have no garrison.
func control(s,p):
	if p not in owner:return ""
	if p in s.cities:return s.cities[p].side
	if p in s.state.get("fords",{}):return s.state.fords[p].side
	return s.cities[owner[p]].side

func observed(s,p):
	if not s.sight.seen(p) or p not in owner:return ""
	if p in s.cities or p in s.state.get("fords",{}) or s.sight.seen(owner[p]):return control(s,p)
	return ""

func relation(s,x):
	if not x:return ""
	if x==s.player:return "己方"
	if s.alliance.linked(s,s.player,x):return "盟友"
	if s.peace.fighting(s,s.player,x):return "敌方"
	return "中立"

func label(s,p):
	if p not in owner or not s.sight.seen(p):return ""
	var seat=owner[p]
	var county=s.cities[seat].title+"辖区" if s.sight.seen(seat) else "辖区未明"
	var side=observed(s,p)
	if not side:return county
	return county+" · "+relation(s,side)+" "+s.side_name(side)
