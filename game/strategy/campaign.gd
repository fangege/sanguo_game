extends RefCounted
const Works=preload("res://game/strategy/construction.gd")
const Terrain=preload("res://game/shared/terrain.gd")
const STEP=18.0
const DZ=15.588457
var save_path="user://test30.save" if "--test" in OS.get_cmdline_user_args() else "user://campaign30.save"
var map=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
var sight=preload("res://game/strategy/visibility.gd").new()
var armory=preload("res://game/strategy/armory.gd").new()
var growth=preload("res://game/growth.gd").new()
var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
var rows=map.grid.rows
var w=rows[0].length()
var h=rows.size()
var cells=[]
var ground_types=[]
const Frontier=preload("res://game/strategy/frontier.gd")
var frontier={}
# Named obstacles share one rule for commands, routing and save migration.
var lakes={}
var summits={}
var barriers={}
func barrier_notice(p):
	if p in summits:return summits[p]+" · 山峰禁行，请选择周边陆地绕行"
	return lakes[p]+" · 湖面禁行，请选择岸边或对岸陆地"
var links=[]
var roads={}
var crossings={}
var piers={}
var river=preload("res://game/river.gd").new()
var player="wei"
var eras=preload("res://game/strategy/eras.gd").new()
func side_name(side):return eras.label(eras.year_of(state),side)

var by_id={}
var ai=preload("res://game/strategy/ai_registry.gd").new()
var state={}
var save_types={}
class Routes extends AStar2D:
	var weights={}
	var kinds=[]
	var roads={}
	var crossings={}
	var rates=[1.,1.25,1.8,1.6]
	func _compute_cost(u,v):
		if crossings.has(u*10000+v):return crossings[u*10000+v]
		var t=kinds[v]
		return rates[clampi(t,0,3)]*(Terrain.ROAD if roads.has(mini(u,v)*10000+maxi(u,v)) else 1.)
	func _estimate_cost(u,v):return get_point_position(u).distance_to(get_point_position(v))*.012
var graph=Routes.new()
var cities={}
var armies={}
var heroes={}
var event={}
var scouting={}
var note=""
var timer=0.0
# A short-lived map notice, independent of ordinary messages and save data.
var departure_alerts={}
var departure_until=0
var rng=RandomNumberGenerator.new()
var revision=0
var recruits=preload("res://game/strategy/recruitment.gd").new()
var raid=preload("res://game/strategy/raiding.gd").new()
var land=preload("res://game/strategy/districts.gd").new()
var freight=preload("res://game/strategy/freight.gd").new()
var strategy=preload("res://game/strategy/grand_strategy.gd").new()
var regent=preload("res://game/strategy/regent.gd").new()
var economy=preload("res://game/province.gd").new()
var encounter=preload("res://game/strategy/encounter.gd").new()
var muster=preload("res://game/strategy/muster.gd").new()
var corps=economy.corps
var war=economy.war
func idx(a): return int(a[1])*w+int(a[0])
func point(i): return Vector2((i%w+0.5*(int(i/w)%2))*STEP,int(i/w)*DZ)
func nearest(p):
	var r=clampi(roundi(p.y/DZ),0,h-1)
	var best=0
	var dist=INF
	for y in range(maxi(0,r-1),mini(h,r+2)):
		var j=y*w+clampi(roundi(p.x/STEP-0.5*(y%2)),0,w-1)
		var d=p.distance_squared_to(point(j))
		if d<dist:
			best=j
			dist=d
	return best
func edge(a,b): return mini(a,b)*10000+maxi(a,b)
func _init():
	for y in h:
		for x in w:
			var i=y*w+x
			cells.append(rows[y][x])
			var n=[]
			for dx in [-1,1]:
				if x+dx>=0 and x+dx<w:n.append(i+dx)
				if y+dx<0 or y+dx>=h:continue
				n.append(i+dx*w)
				var inset=2*(y%2)-1
				if x+inset>=0 and x+inset<w:n.append(i+dx*w+inset)
			links.append(n)
	for title in map.lakes:
		for xy in map.lakes[title]:lakes[idx(xy)]=title
	for title in map.summits:summits[idx(map.summits[title])]=title
	barriers.merge(lakes)
	barriers.merge(summits)
	for path in map.roads:
		for k in range(1,path.size()):roads[edge(idx(path[k-1]),idx(path[k]))]=true
	for site in map.sites:by_id[site.id]=idx(site.at)
	eras.setup(cfg,map.strategy.owners,map.sites)
	growth.extra_profiles=eras.data.profiles.duplicate()
	growth.extra_profiles.merge(recruits.visitors)
	river.setup(self)
	reset()
	frontier=Frontier.new().limits(self)
	for i in cells.size():
		ground_types.append(5 if i in summits else 4 if i in lakes else Terrain.classify(self,i))
	graph.kinds=ground_types
	graph.roads=roads
	for i in cells.size():
		if legal(i):
			graph.add_point(i,point(i))
			graph.weights[i]={}
	for i in graph.weights:
		for j in links[i]:
			if graph.has_point(j):
				if i<j:graph.connect_points(i,j)
				graph.weights[i][j]=cost(i,j)
	for f in map.walk.crossings:
		var x=idx(f.banks[0])
		var y=idx(f.banks[1])
		crossings[edge(x,y)]=idx(f.water)
		piers[idx(f.water)]=[x,y]
		graph.connect_points(x,y)
		graph.weights[x][y]=4.0
		graph.weights[y][x]=4.0
		graph.crossings[x*10000+y]=4.0
		graph.crossings[y*10000+x]=4.0
	# Only regional links belong in automatic routing. Explicit voyages may go farther.
	for pair in map.walk.sea_links:
		var x=idx(pair[0])
		var y=idx(pair[1])
		var course=river.route(x,y)
		assert(course.size()>=2)
		crossings[edge(x,y)]=course[0]
		graph.connect_points(x,y)
		var weight=2.+course.size()/3.
		graph.weights[x][y]=weight
		graph.weights[y][x]=weight
		graph.crossings[x*10000+y]=weight
		graph.crossings[y*10000+x]=weight
	land.build(self)

func route_steps(origin,route):
	var steps=0
	for p in route:
		steps+=passage(origin,p).size() if origin in river.seaports and p in river.seaports else 1
		origin=p
	return steps

func passage(x,y):
	if x in river.seaports and y in river.seaports:return river.route(x,y)
	return [crossings[edge(x,y)],y]

func reset(side="wei",year="legacy",observe=false,fog=false):
	departure_alerts.clear()
	strategy=preload("res://game/strategy/grand_strategy.gd").new()
	cfg=eras.campaigns[year]
	economy.modern=year!="legacy"
	encounter.cancel()
	player=side
	rng.randomize()
	cities={}
	armies={}
	heroes={}
	state={month_offset=0,era=year,fog=fog,day=0,clock=0.0,next=0,cities=cities,armies=armies,heroes=heroes,log=[],ends="",serial=30,player=player,conquests=0,defeated=[],buildings={},ready=cfg.initial.unrecruited.duplicate(),weather="雪",fallen=[]}
	freight.calendar=state
	for site in map.sites:
		var i=idx(site.at)
		var lv=int(cfg.levels.get(site.id,1))
		var owner=eras.owners[year][site.id]
		var captain=cfg.captains[site.id]
		cities[i]={id=site.id,p=i,title=site.name,type=site.type,side=owner,level=lv,guard=int(cfg.garrison[site.id]),pop=0 if site.type=="gate" else 8000*lv,wall=30+lv*10,gov="",pool=[captain] if captain else [],captives=[],built=[],ships=int(cfg.get("ships",{}).get(site.id,0))}
		if captain:officer(captain)
	for faction in cfg.starts:
		var start=cfg.starts[faction]
		var base=cities[by_id[start.capital]]
		for name in start.reserve:
			base.pool.append(name)
			officer(name)
		for name in start.get("reinforcements",{}):
			officer(name)
			cities[by_id[start.reinforcements[name]]].pool.append(name)
		for group in start.troops:
			var front=cities[by_id[group.get("base",start.capital)]]
			for name in group.names:officer(name)
			if faction==player and not observe:
				spawn(front.p,group.names.duplicate(),int(group.men),player,group.kind,economy.provisions(group.men))
			else:
				front.pool.append_array(group.names)
				front.guard+=int(group.men*.24)
	for name in state.ready:officer(name)
	economy.init(self)

	# Optional records (payroll, reports, etc.) appear as the campaign progresses.
	save_types.clear()
	for k in state:
		if k not in ["grain","fords","era","fog","supply_version","next_cart","month_offset"]:save_types[k]=typeof(state[k])
	recruits.init(self)
	armory.init(self)
	for a in armies.values():
		a.mix=corps.plan(self,cities[a.p],null,a.names,mini(a.men,cities[a.p].guard))
		a.mix=corps.allocate(self,a.names,corps.add(a.mix,[a.men,0,0,0,0,0,0]),a.men)
		a.men=corps.total(a.mix)
		a.grain=grain_base(a)
	if economy.modern and armies and not observe:
		economy.fit_opening(self)
	river.init_owners(self)
	sight.refresh(self)
	for item in cfg.facilities:state.buildings[idx([item[1],item[2]])]=item[0]
	event={}
	revision+=1
	msg("空格切换待命队伍    ·    右键立即行军    ·    回车结束回合")
func home():
	if player=="":return cities.keys()[0]
	var p=by_id[cfg.starts[player].capital]
	if cities[p].side==player:return p
	for c in cities.values():
		if c.side==player:return c.p
	return p
func total(side):
	var count=0
	for c in cities.values():
		if c.side==side:count+=1
	return count
func outcomes():
	raid.clean(self)
	for faction in cfg.starts:
		if faction in state.defeated or total(faction)>0:continue
		state.defeated.append(faction)
		peace.eliminate(self,faction)
		alliance.eliminate(self,faction)
		for uid in armies.keys():
			if armies[uid].side==faction:
				for n in armies[uid].names:recruits.release(self,n)
				armies.erase(uid)
		recruits.available(self,faction).clear()
		msg(side_name(faction)+"势力已失去全部据点")
	if player=="":
		if state.defeated.size()==cfg.starts.size()-1:state.ends="统一"
		return
	if player in state.defeated:state.ends="山河易主 · 败北"
	elif total(player)==cities.size():state.ends=side_name(player)+" · 天下一统"
	elif not armies.values().any(func(x):return x.side==player) and not cities.values().any(func(c):return c.side==player and (c.pool or c.captives or state.ready)):state.ends="军势已尽"
func officer(n):
	if heroes.has(n):return
	var a=cfg.attributes.get(n,[])
	heroes[n]={loyal=int(a[5]) if a.size()>5 else 85,energy=100,injury=0,status="在役"}
	growth.refresh(n,heroes[n])
func capacity(names):return growth.capacity(self,names)
func spawn(p,names,men,side,kind,grain):
	var uid=state.next
	state.next+=1
	armies[uid]={id=uid,p=p,names=names,men=men,side=side,kind=kind,grain=grain,morale=88,pos=point(p),path=[],queue=[],target=-1,mode="待命",camp=false,dir=Vector2(0,1 if side==player else -1),voyage=[],port=-1,retreat=false}
	return uid
func msg(t):
	note=t
	timer=3.0
	state.log.push_front("第%d回合  "%(state.day+1)+t)
	if state.log.size()>30:state.log.pop_back()
var alliance=preload("res://game/strategy/alliance.gd").new()
var peace=preload("res://game/strategy/peace.gd").new()
func at_peace(x,y):return alliance.linked(self,x,y) or peace.remaining(self,x,y)>0
func borrowed(side,p):return alliance.linked(self,side,river.owner(self,p))
func sealed(side,p):
	return p in cities and (cities[p].side==side or alliance.linked(self,side,cities[p].side)) and war.current(self,cities[p])!=null

func blocked_entry(a,p):
	if not sealed(a.side,p) or a.p==p:return false
	a.pos=point(a.p)
	stop(a)
	if a.side==player:msg(cities[p].title+"已被围，须先击退围城部队")
	return true

func barred(a,p):
	if not protected_at(a.side,p):return false
	return not borrowed(a.side,p) or (a.path and a.path.back()==p and p not in state.fords)
func protected_at(side,p):
	if p<0 or (not state.get("truces",{}) and not state.get("allies",{})):return false
	if at_peace(side,river.owner(self,p)):return true
	for b in armies.values():
		if b.p==p and b.port<0 and at_peace(side,b.side):return true
	return false
func enemy(p):
	for a in armies.values():
		if a.side!=player and a.p==p and a.port<0 and not at_peace(player,a.side) and not muster.posted(self,a):return a.id
	return -1
func known_hostile(p):return sight.seen(p) and hostile(p)
func hostile(p):return enemy(p)>=0 or (p in cities or p in state.fords) and river.owner(self,p)!=player and not at_peace(player,river.owner(self,p))
func legal(p):return p>=0 and p<cells.size() and p not in barriers and not frontier.has(p) and (cities.has(p) or cells[p] not in ["m","F","~"])
func terrain_at(p):return ground_types[p] if p>=0 and p<ground_types.size() else 0
func terrain_name(p):return barriers.get(p,Terrain.NAMES[terrain_at(p)])
func march_mix(a):
	if a.get("men",-1)==0:return corps.ZERO
	if a.has("mix"):return a.mix
	var v=corps.ZERO.duplicate()
	var k=corps.K.find(a.get("kind",""))
	v[k if k>=0 else 4 if a.get("kind","")=="骑兵" else 0]=1
	return v
var closing_month=false
func season():
	return eras.season(eras.month(state,-int(closing_month)))
func march_weather():
	return [.85,1.,.90,1.][season()]
func cost(a,b,army={}):
	var mix=march_mix(army) if army else []
	var base=Terrain.score(mix,0)
	var speed_=Terrain.score(mix,terrain_at(b))
	return base/speed_*(Terrain.ROAD if roads.has(edge(a,b)) else 1.)
func travel_days(origin,route,mix):
	var sec=0.
	var days=0
	for p in route:
		if edge(origin,p) in crossings:
			var prev=origin
			for v in passage(origin,p):
				sec+=point(prev).distance_to(point(v))/(8.8*Terrain.WATER/60.)
				prev=v
			days+=maxi(1,ceili(sec/cfg.initial.daySeconds))
			sec=0.
		else:
			var v=Terrain.score(mix,terrain_at(p))*8.8/60.*march_weather()
			if roads.has(edge(origin,p)):v/=Terrain.ROAD
			sec+=point(origin).distance_to(point(p))/(v*.65)
		origin=p
	return maxi(1,days+ceili(sec/cfg.initial.daySeconds))

func path(src,dest,side="",mix=[],full_intel=false):
	if not side:side=player
	# Player route previews cannot probe hidden blockers. Diplomacy and AI
	# still evaluate the real route, and movement checks actual contact.
	var masked=sight.enabled and side==player and not full_intel
	if not graph.has_point(src) or not graph.has_point(dest) or src==dest:return []
	if (not masked or sight.seen(dest)) and protected_at(side,dest) and not (dest in state.fords and borrowed(side,dest)):return []
	var blocked={}
	for p in state.fords:
		if (not masked or sight.seen(p)) and peace.remaining(self,side,state.fords[p].side)>0:blocked[p]=true
	for c in cities.values():
		if (not masked or sight.seen(c.p)) and ((c.side!=side and not alliance.linked(self,c.side,side)) or sealed(side,c.p)):blocked[c.p]=true
	for a in armies.values():
		if a.side!=side and a.port<0 and (not masked or sight.army(self,a)) and not borrowed(side,a.p):blocked[a.p]=true
	blocked.erase(src)
	blocked.erase(dest)
	for i in blocked:graph.set_point_disabled(i,true)
	for t in 4:graph.rates[t]=60./Terrain.score(mix,t)
	var route=Array(graph.get_id_path(src,dest))
	# Keep friendly crossings intact. Reroute only when the last ferry
	# has no usable landing. Restore the shared graph before returning.
	var removed=[]
	while route.size()>1 and edge(route[-2],dest) in crossings:
		if masked and not sight.seen(dest):break
		if not war.defended_bank(self,side,dest):break
		var bank=route[-2]
		var via=passage(bank,dest)
		if via.size()>1 and war.shore(self,dest,via[-2],masked)>=0:break
		graph.disconnect_points(bank,dest)
		removed.append(bank)
		route=Array(graph.get_id_path(src,dest))
	for bank in removed:graph.connect_points(bank,dest)
	for i in blocked:graph.set_point_disabled(i,false)
	if route:route.pop_front()
	return route
func my_units(city=-1):
	return armies.values().filter(func(a):return a.side==player and (city<0 or (a.p==city and stationed(a))))

func stationed(a):
	return a.get("station",-1)==a.p and a.p in cities and cities[a.p].side==a.side and a.port<0 and not a.retreat and not a.path and not a.voyage and a.pos.distance_to(point(a.p))<.1

func lone(a):
	return a.men==0 and a.names.size()==1

func room_for(c,a):
	if lone(a):return true
	var remaining=economy.team_limit(c)
	for other in armies.values():
		if other.id!=a.id and other.p==c.p and stationed(other):
			remaining-=1
			if remaining<=0:return false
	return true

# Only call on final arrival. A newly dispatched courier shares the city tile.
func settle_officer(a):
	if not lone(a) or a.id not in armies or a.p not in cities:return false
	if a.path or a.queue or a.voyage or a.retreat or a.port>=0 or a.has("block"):return false
	var c=cities[a.p]
	var n=a.names[0]
	if c.side!=a.side or n in c.pool or n not in heroes or (a.side==player and hostile(a.p)):return false
	war.clear(self,a)
	c.pool.append(n)
	var returned=economy.deposit(c,0,a.grain)
	armies.erase(a.id)
	economy.appoint(self,c)
	revision+=1
	if a.side==player:
		msg(n+"已归入"+c.title+"武将，队伍自动解散")
		arrival(c.p,n+"已入驻"+c.title+"，归入驻将"+(" · 仓满未存 %d 粮"%(a.grain-returned) if returned<a.grain else ""))
	return true

func unit_place(a):
	if stationed(a):return cities[a.p].title+" · 驻城"
	if a.port>=0:return "水上待命" if not a.voyage else "航行中"
	if a.retreat:return "撤退中"
	if raid.active(self,a):return "劫掠"+cities[a.raid].title
	if a.camp:return "扎营"
	if a.path:return "前往"+cities[a.path.back()].title if a.path.back() in cities else a.mode
	return cities[a.p].title+"附近" if a.p in cities else a.mode

# The more soldiers kept, the fewer civilians return and the smaller the
# final capacity. Use the largest legal garrison without moving existing men.
func disband_plan(c,a):
	var z=economy.limits(c)
	var space=maxi(0,z.pop-c.pop)
	var kept=mini(a.men,maxi(0,z.guard-c.guard))
	var high=a.men
	while kept<high:
		var n=(kept+high+1)>>1
		var population=c.pop+mini(a.men-n,space)
		if c.guard+n<=corps.total(corps.limits_at(c.id,population,c)):
			kept=n
		else:
			high=n-1
	var retired=a.men-kept
	var gain=mini(retired,space)
	return {kept=kept,retired=retired,gain=gain,overflow=retired-gain,
		pop_limit=z.pop}

func disband(uid):
	var a=armies.get(uid)
	if not a or event or a.side!=player or not stationed(a) or hostile(a.p):return false
	var c=cities[a.p]
	var plan=disband_plan(c,a)
	for n in a.names:
		if n in c.pool:return false
	c.pool.append_array(a.names)
	var back=corps.portion(corps.sync(a),plan.kept)
	if plan.kept:
		corps.receive(c,back)
		corps.refresh(c)
		if a.kind in c.gear:c.gear[a.kind]+=plan.kept
	if plan.gain:
		c.pop+=plan.gain
		if economy.modern and c.type=="city":war.update(c)
	economy.appoint(self,c)
	var returned=economy.deposit(c,0,a.grain)
	armies.erase(uid)
	revision+=1
	var excess=" · 仓满未存 %d 粮"%(a.grain-returned) if returned<a.grain else ""
	if plan.retired and c.type=="gate":
		msg("%s队解散 · 驻军 +%d · 超额遣散 %d 人"%[a.names.front(),plan.kept,plan.retired]+excess)
	elif plan.retired:
		var line="%s队解散 · 驻军 +%d · 归田 %d · 人口 +%d"%[a.names.front(),plan.kept,plan.retired,plan.gain]
		if plan.overflow:line+=" · 人口满，%d 人未计入"%plan.overflow
		msg(line+excess)
	else:
		msg("%s队已解散，%d 将、%d 兵、%d 粮归入%s"%[a.names.front(),a.names.size(),plan.kept,returned,c.title]+excess)
	return true

func stop(a):
	raid.cancel(a)
	war.clear(self,a)
	a.path=[]
	a.queue=[]
	a.target=-1
	a.retreat=false
	a.camp=stationed(a)
	a.mode="驻城" if a.camp else "待命"
func check_departure(a):
	if a.side!=player:return
	var now=Time.get_ticks_msec()
	if now>=departure_until:departure_alerts.clear()
	departure_alerts.erase(a.id)
	var warning=economy.departure_warning(a.men,a.get("mix",[]),a.grain,economy.court.rate(self,a.side).rations)
	if not warning:return
	departure_alerts[a.id]={body=a.names.front()+"队 · "+warning,ratio=float(a.grain)/grain_base(a)}
	departure_until=now+5000

func departure_notice():
	if not departure_alerts or Time.get_ticks_msec()>=departure_until:return ""
	var worst=null
	for row in departure_alerts.values():
		if worst==null or row.ratio<worst.ratio:worst=row
	var title="军粮不足" if departure_alerts.size()==1 else "%d 队缺粮 · 最紧急"%departure_alerts.size()
	return title+"  "+worst.body

func supply_departure(a):
	if a.side!=player or a.men<=0 or a.p not in cities or a.pos.distance_to(point(a.p))>=.1:return
	var c=cities[a.p]
	if c.side!=a.side or war.current(self,c):return
	var food=economy.departure_food(c,a.men,a.get("mix",[]),a.grain,economy.court.rate(self,a.side).rations)
	if food>0:
		c.grain-=food
		a.grain+=food
		revision+=1
	check_departure(a)

func command(a,p,append=false,mode="行军",target=-1,remaining=[]):
	if p in barriers:
		msg(barrier_notice(p))
		return false
	if p in frontier:
		msg(Frontier.NOTICE)
		return false
	sight.refresh(self)
	if sight.enabled and target>=0 and (target not in armies or not sight.army(self,armies[target])):return false
	if not sight.seen(p):mode="行军"
	if a.men==0 and (known_hostile(p) or (target in armies and armies[target].side!=a.side)):
		msg("仅武将不能进攻，请先入城补兵")
		return false
	if not event.is_empty() or a.side!=player or a.retreat or a.voyage:return false
	if a.has("block") and (a.port>=0 or p==a.block):return p==a.block
	if (sight.seen(p) and protected_at(a.side,p) and not (p in state.fords and borrowed(a.side,p))) or (target in armies and at_peace(a.side,armies[target].side)):
		msg("盟城仅可借道，不能驻扎" if borrowed(a.side,p) else "和约有效，不能进攻或借道")
		return false
	if p!=a.p and sealed(a.side,p):
		msg("须先解除围城")
		return false
	if mode=="入城" and not remaining and p in cities and cities[p].side==a.side and not room_for(cities[p],a):
		msg(cities[p].title+"驻队已满，可先调出或解散一队")
		return false
	if a.port>=0 or (p>=0 and river.water.has_point(p)) or (not append and a.p!=p and a.p in river.seaports and p in river.seaports and target<0):
		var leaving=a.port<0 and a.p!=p
		if not river.launch(self,a,p):return false
		if leaving:supply_departure(a)
		return true
	if target==a.id:return false
	if mode=="合并":
		msg("互调需要两队同城驻扎，或在相邻陆地停下")
		return false
	if append and not a.path.is_empty():
		a.queue.append([p,mode,target])
		return true
	if sight.seen(p) and legal(p) and p not in cities and mode!="跟随" and not hostile(p) and occupied(a,p,true):
		var choices=links[p].filter(func(q):return legal(q) and q not in cities and not occupied(a,q,true) and not hostile(q) and (a.p==q or path(a.p,q,a.side,march_mix(a))))
		choices.sort_custom(func(x,y):return point(x).distance_squared_to(a.pos)<point(y).distance_squared_to(a.pos))
		if not choices:msg("目标被占，邻格无空位");return false
		p=choices[0]
	if not legal(p):
		msg("地形阻隔，无法到达")
		return false
	var route=path(a.p,p,a.side,march_mix(a))
	if route.is_empty() and p!=a.p:
		msg("沿途有敌军或山河阻断")
		return false
	a.erase("station")
	stop(a)
	a.path=route
	if route and a.p!=p:supply_departure(a)
	a.queue=remaining.duplicate()
	a.target=target
	a.mode=mode
	if p==a.p and a.pos.distance_to(point(p))>.1:a.path=[p]
	if p==a.p and hostile(p):a.path=[p]
	elif a.path.is_empty():arrive(a)
	elif points(a)==0:msg("移动力已用完，已安排下回合续行")
	return true
func arrive(a):
	if a.has("block"):return
	if not stationed(a) and sealed(a.side,a.p):
		stop(a)
		return
	if not a.queue and a.mode in ["入城","行军"] and settle_officer(a):return
	if a.mode=="入城" and not a.queue and cities.has(a.p) and cities[a.p].side==a.side and not hostile(a.p):
		if not room_for(cities[a.p],a):
			a.erase("station")
			stop(a)
			var waiting=a.names[0]+"部抵达"+cities[a.p].title+"，驻位已满，城外待命"
			arrival(a.p,waiting,a.id)
			msg(waiting)
			return
		a.station=a.p
		stop(a)
		arrival(a.p,a.names[0]+"部已入驻"+cities[a.p].title,a.id)
		msg(a.names[0]+"队已入驻"+cities[a.p].title+"，编队保留")
		return
	if a.mode=="合并":
		stop(a)
		return
	if not a.queue.is_empty():
		var q=a.queue.pop_front()
		var rest=a.queue.duplicate()
		if not command(a,q[0],false,q[1],q[2],rest):stop(a)
	elif a.mode!="跟随":
		if a.side==player:arrival(a.p,a.names[0]+"部抵达"+place_name(a.p),a.id)
		stop(a)
func sailing(_a):return 8.8*Terrain.WATER/60.
func march_score(a):
	if a.get("men",-1)==0:return Terrain.OFFICER_PACE
	if a.has("mix"):return corps.pace(corps.sync(a))
	return 100 if a.kind in ["骑兵","轻骑兵"] else 90 if a.kind=="重骑兵" else 40 if a.kind in ["投石兵","炮兵"] else 60

func speed(a):
	var h1=heroes[a.names[0]]
	var march=8.8*march_score(a)/60.*march_weather()
	return march*(0.65+h1.energy*.0035)*(0.75+a.morale*.0025)
# Movement is charged to each commander so regrouping cannot refresh points.
func allowance():
	return ceili((cfg.initial.daySeconds-state.clock)/.125)
func points(a):
	if a.get("landed",-1)==state.day:return 0
	var left=allowance()
	for n in a.names:
		var hero=heroes[n]
		if hero.get("march_day",-1)==state.day:left=mini(left,hero.mp)
	return left
func spend(a):
	var left=maxi(0,points(a)-1)
	for n in a.names:
		heroes[n].march_day=state.day
		heroes[n].mp=left
func moving(a):
	if a.side!=player or points(a)<=0:return false
	if a.has("block"):return false
	if a.path or a.voyage:return true
	if not armies.has(a.target):return false
	var target=armies[a.target]
	return a.mode!="跟随" or (a.p!=target.p and target.p not in links[a.p])
func marching():
	return armies.values().any(moving) or freight.marching(self)
# Only the live turn controller can wait for a human answer.
var interactive_step=false
func play_step(dt,phase):
	interactive_step=true
	run(dt,phase)
	interactive_step=false

func new_conflict(side):
	return side in cfg.starts and side!=player and not at_peace(player,side) and not peace.fighting(self,player,side)

func declare(side,p,incoming):
	if not peace.engage(self,player,side):return
	bulletin(p,"外交",side_name(side)+"向我方宣战" if incoming else "我方向"+side_name(side)+"宣战")

func notify_attack(side,p,id=-1,empty=false):
	if not interactive_step or not new_conflict(side):return
	declare(side,p,true)
	event={kind="宣战",incoming=true,side=side,p=p,id=id,resume=event,empty=empty}

func answer_conflict(accept):
	if event.get("kind")!="宣战":return
	var e=event
	if e.incoming:
		event=e.resume
		if e.empty and e.id in armies:
			if e.p in cities:regent.siege(self,armies[e.id],cities[e.p])
			else:regent.secure(self,armies[e.id],e.p)
		return
	event={}
	if e.id not in armies:return
	var a=armies[e.id]
	if not accept or not new_conflict(e.side):
		if e.get("landing",false):
			a.erase("local_ferry")
			a.voyage=a.outbound.duplicate()
			a.voyage.reverse()
			a.voyage.pop_front()
			a.voyage.append(a.port)
			stop(a)
			a.mode="返航"
		else:stop(a)
		msg("已取消进攻")
		return
	declare(e.side,e.p,false)
	contact(a,e.p)
	if e.get("landing",false) and event:event.landing=true

func run(dt,phase="all"):
	if not event.is_empty() or state.ends!="":return
	if sight.enabled:sight.refresh(self)
	war.process_ready(self)
	if event:return
	if state.convoys:
		freight.intercept(self)
		if phase=="player":freight.tick(self)
	var initial_day=state.day
	var expiring=[]
	if phase!="player":
		state.clock+=dt
		while state.clock>=cfg.initial.daySeconds:
			# The final movement tick still belongs to the turn that just ended.
			if state.get("truces",{}):
				for side in cfg.starts:
					if peace.remaining(self,player,side)==1:expiring.append(side)
			state.clock-=cfg.initial.daySeconds
			daily()
	for a in armies.values():
		if not event.is_empty() or state.ends:break
		if not armies.has(a.id):continue
		if a.side!=player:
			if a.side not in expiring and phase!="player" and a.get("landed",-1)!=initial_day and a.get("departure",-1)<=initial_day:regent.move(self,a,dt,state.day!=initial_day)
			continue
		if phase=="ai":continue
		if phase=="player" and points(a)<=0:continue
		if a.has("block"):continue
		if a.voyage:
			if phase=="player":spend(a)
			var pier=a.voyage.front()
			if protected_at(a.side,pier) and not borrowed(a.side,pier):peace.cancel(self,a);continue
			if sealed(a.side,pier):
				a.voyage=[]
				a.erase("local_ferry")
				a.mode="水上待命"
				a.path=[]
				a.queue=[]
				var water=nearest(a.pos)
				if river.water.has_point(water):
					a.p=water
					a.pos=point(water)
				else:
					a.p=a.port
					a.pos=point(a.p)
					river.land(self,a)
					stop(a)
				msg("港口被围，已停止进港")
				continue
			if a.mode!="返航" and war.beach(self,a,pier,dt,state.day!=initial_day):continue
			var v=point(pier)
			a.dir=(v-a.pos).normalized()
			a.pos=a.pos.move_toward(v,dt*sailing(a))
			if a.pos.distance_to(v)<.01:
				a.voyage.pop_front()
				if river.water.has_point(pier):
					if not a.has("trail"):a.trail=[]
					a.trail.append(pier)
					if not a.voyage:
						a.p=pier
						a.mode="水上待命"
						if a.side==player and not a.queue:arrival(pier,a.names[0]+"部抵达水面"+place_name(pier),a.id)
					continue
				if not a.voyage:
					if pier not in river.docks:
						a.voyage=[a.port]
						continue
					if occupied(a,pier):
						a.pos=point(a.p)
						a.voyage=[]
						a.erase("local_ferry")
						if a.p==a.port:river.land(self,a)
						stop(a)
					elif hostile(pier):
						contact(a,pier)
						if event:event.landing=true
					else:
						a.p=pier
						var onward=a.get("local_ferry",false)
						river.land(self,a)
						if onward:
							a.erase("local_ferry")
							for name in a.names:heroes[name].energy=maxi(mini(20,heroes[name].energy),heroes[name].energy-2)
							if not a.path:arrive(a)
						elif not settle_officer(a):
							if a.side==player and not a.queue:arrival(pier,a.names[0]+"部已在"+place_name(pier)+"上岸",a.id)
							stop(a)
			continue
		if a.get("landed",-1)==state.day:continue
		if a.target>=0 and (not armies.has(a.target) or armies[a.target].port>=0 or not sight.army(self,armies[a.target])):stop(a)
		if a.target>=0 and a.mode=="合并" and a.p==armies[a.target].p:
			arrive(a)
			continue
		if a.target>=0:
			var to=armies[a.target].p
			if a.mode=="跟随" and (a.p==to or to in links[a.p]):
				a.path=[]
				continue
			if a.p!=to and (a.path.is_empty() or a.path.back()!=to):a.path=path(a.p,to,a.side,march_mix(a))
			if a.p==to and hostile(to):a.path=[to]
		if a.path.is_empty():
			if a.target>=0:stop(a)
			continue
		if phase=="player":spend(a)
		var n=a.path.front()
		if blocked_entry(a,n):continue
		if barred(a,n):peace.cancel(self,a);continue
		if edge(a.p,n) in crossings:
			if hostile(a.p):
				contact(a,a.p)
				break
			a.port=a.p
			a.trail=[]
			a.outbound=passage(a.p,n)
			a.voyage=a.outbound.duplicate()
			a.path.pop_front()
			a.local_ferry=true
			continue
		if hostile(n) and not a.retreat and (n==a.p or n in links[a.p]):
			contact(a,n)
			break
		if occupied(a,n):
			if a.path.size()==1 or occupied(a,a.path[1]) or hostile(a.path[1]) or edge(n,a.path[1]) in crossings:
				a.pos=point(a.p)
				stop(a)
				msg("前方已被占据，原地待命")
				continue
			if phase=="player" and points(a)<=0:
				a.pos=point(a.p)
				continue
			if a.pos.distance_to(point(n))<.01:
				a.path.pop_front()
				n=a.path.front()
				if blocked_entry(a,n):continue
				if barred(a,n):peace.cancel(self,a);continue
		var diff=point(n)-a.pos
		a.dir=diff.normalized()
		a.pos=a.pos.move_toward(point(n),dt*minf(sailing(a)*.99,speed(a)/cost(a.p,n,a)*(1.75 if a.retreat else 1.0)))
		if a.pos.distance_to(point(n))>.001:continue
		if occupied(a,n):continue
		var old=a.p
		a.p=n
		a.path.pop_front()
		for name in a.names:heroes[name].energy=maxi(mini(20,heroes[name].energy),heroes[name].energy-2)
		if a.retreat:
			stop(a)
			settle_officer(a)
			continue
		if a.mode=="入城" and a.path.is_empty():
			arrive(a)
			continue
		var candidates=links[n].duplicate() if a.men else []
		if a.men and not a.path.is_empty() and a.path.front() in links[n] and hostile(a.path.front()):candidates.push_front(a.path.front())
		for q in candidates:
			if economy.modern and q in cities and enemy(q)<0 and (not a.path or q!=a.path.front()):continue
			if q in state.fords and enemy(q)<0 and (not a.path or q!=a.path.front()):continue
			var other_id=enemy(q)
			var opponent=armies[other_id].side if other_id>=0 else river.owner(self,q)
			if (not a.path or q!=a.path.front()) and not peace.fighting(self,a.side,opponent):continue
			if hostile(q) and (q not in links[old] or a.path.is_empty() or q==a.path.front()):
				contact(a,q)
				break
		if event.is_empty() and a.path.is_empty() and not a.has("block"):arrive(a)
	if state.convoys and not event:freight.intercept(self)
func daily_income(c):
	return economy.income(self,c)
func recover_in_city(c,u):
	u.energy=mini(u.max_energy,u.energy+12)
	if u.injury>0:
		u.injury=maxi(0,u.injury-1)
		if u.injury==0:u.status="在役"

func daily():
	closing_month=true
	state.day+=1
	var shipping=freight.advance(self)
	peace.expire(self)
	strategy.daily(self)
	if economy.modern:raid.plan(self)
	state.weather=["雪","晴","雨","晴"][eras.season(eras.month(state))]
	for c in cities.values():
		economy.appoint(self,c)
		for n in c.pool:
			if not heroes[n].injury:Works.teach(self,c,n,8 if c.gov==n else 2)
	economy.court.clean(self)
	var books=economy.close_books(self)
	var net_gold=-shipping
	var net_food=0
	var added=0
	for c in cities.values():
		var old=c.guard
		economy.collect(self,c,books[c.p])
		if c.side==player:
			gate_warning(c,books[c.p])
			net_gold+=books[c.p].gold
			net_food+=books[c.p].food
			added+=maxi(0,c.guard-old)
		for hero in c.pool:recover_in_city(c,heroes[hero])
		economy.appoint(self,c)
	bulletin(home(),"内政","全国净收 %+d 金 %+d 粮 · 预备兵补充 %d 人"%[net_gold,net_food,added]+(" · 已扣运费 %d 金"%shipping if shipping else ""))
	recruits.refresh(self)
	armory.daily(self)
	alliance.daily(self)
	Works.tick(self)
	corps.Drill.tick(self)
	if economy.modern:
		trim_armies()
		feed_armies(books)
		war.tick(self)
		closing_month=false
		freight.supply.plan(self)
		raid.respond(self)
		regent.convoy_orders(self)
		regent.plan(self)
	else:
		regent.plan(self)
		feed_armies(books)

	closing_month=false
	if not state.ends:Works.automate(self,books)

func gate_warning(c,book):
	if c.type!="gate" or c.side!=player or book.stage:return
	var left=economy.gate_turns(c,book)
	if left<0 or left>8:
		c.erase("grain_warning")
		return
	if c.get("grain_warning","")==player:return
	c.grain_warning=player
	var note=c.title+("余粮可供 %d 回合，请调运粮食"%left if left else "余粮不足一回合，请尽快补给")
	bulletin(c.p,"缺粮",note)
	state.gate_warning_day=state.day
	state.gate_warning_note=note

func grain_base(a):
	if a.men==0:return 0
	return maxi(1,economy.provisions(a.men,a.get("mix",[]),economy.court.rate(self,a.side).rations))

func grain_room(a):
	return maxi(0,grain_base(a)-a.grain) if economy.modern else 2147483647

func trim_grain(a):
	if economy.modern:a.grain=mini(a.grain,grain_base(a))

func trim_armies(side=""):
	if not economy.modern:return
	for a in armies.values():
		if not side or a.side==side:trim_grain(a)

func supply_alarm(a):
	if stationed(a) and war.current(self,cities[a.p]):return war.stock(self,cities[a.p])<=2*war.consumption(self,cities[a.p])
	if a.men==0:return false
	if stationed(a):
		if a.grain>2*economy.ration(a,self):return false
		var c=cities[a.p]
		return a.id in economy.posted_warnings(self,c,economy.ledger(self,c))
	if a.get("empty_days",0)>0:return true
	return a.grain<=economy.ration(a,self)*2 or (a.grain-economy.ration(a,self))*5<grain_base(a)
func supply_hint(a):
	if stationed(a) and war.current(self,cities[a.p]):return "驻城吃守粮 · 余 %d 粮"%war.stock(self,cities[a.p])
	if lone(a):return "单将调动免军粮，入城自动转为驻将"
	if a.men==0:return "多将调动免军粮，入城保留编制，可解散或补兵"
	var base=grain_base(a)
	var cost=economy.ration(a,self)
	var days=a.get("empty_days",0)
	var alert=" · 断粮 %d/3"%days if days else ""
	if stationed(a):
		var c=cities[a.p]
		return "%s · 每轮耗 %d，先用城粮 %d，不足用携粮 %d / %d"%[c.title,cost,c.grain,a.grain,base]+alert
	if days==2:alert+="，本轮仍为零将解散"
	var remark="，本轮将有逃兵" if (a.grain-cost)*5<base and days<2 else ""
	return "携粮 %d / 上限 %d，每轮耗 %d"%[a.grain,base,cost]+alert+remark
func feed_armies(books={}):
	# A closed ledger distinguishes an exact payment from an empty store.
	for a in armies.values():
		if a.men==0:
			a.empty_days=0
			continue
		var inside=stationed(a)
		if inside and war.current(self,cities[a.p]):
			a.empty_days=0
			continue
		var empty=false
		if inside:
			var due=books[a.p].get("posted_draw",{}).get(a.id,0) if a.p in books else (0 if cities[a.p].grain else economy.ration(a,self))
			empty=a.grain<due
			a.grain=maxi(0,a.grain-due)
		else:
			var carried=a.grain
			a.grain=maxi(0,a.grain-economy.ration(a,self))
			if carried and not a.grain:state.dry=state.get("dry",0)+1
			empty=a.grain==0
		a.empty_days=a.get("empty_days",0)+1 if empty else 0
		var hungry=empty if inside else a.grain*5<grain_base(a)
		if a.empty_days>=3:
			var note="%s队连续三回合断粮，余兵 %d 人溃散，武将撤回"%[a.names.front(),a.men]
			regent.resettle(self,a.side,a.names,0,0,a.p)
			armies.erase(a.id)
			revision+=1
			if a.side==player:
				msg(note)
				bulletin(a.p,"解散",note)
			continue
		if hungry:
			var loss=mini(a.men-1,ceili(a.men*.025))
			a.men-=loss
			corps.sync(a)
			trim_grain(a)
			if a.side==player:
				var why=("城粮与携粮不足" if inside else "随军粮耗尽")+" %d/3"%a.empty_days if empty else "携粮低于两成"
				if a.empty_days==2:why+="，下回合再断粮将解散"
				bulletin(a.p,"缺粮","%s队%s，逃兵 %d 人"%[a.names.front(),why,loss],a.id)
		a.morale=clampi(a.morale+(-9 if hungry else 4 if a.camp and not economy.payroll(self,a.side).days else 0),10,100)
		for n in a.names:
			var u=heroes[n]
			if not u.injury and not hungry:
				if inside:Works.teach(self,cities[a.p],n,5)
				else:growth.award(self,n,5)
			if inside:recover_in_city(cities[a.p],u)
func pay(c,g,f=0):
	if c==null or g<0 or f<0:return false
	if economy.funds[c.side]<g or c.grain<f:
		msg("国库还差 %d 金"%(g-economy.funds[c.side]) if economy.funds[c.side]<g else "本城还差 %d 粮"%(f-c.grain))
		return false
	economy.funds[c.side]-=g
	c.grain-=f
	return true
# Only current prisoners held here may return. A surrender ends captivity.
func free_compatriots(c):
	var rescued=[]
	for n in c.captives.duplicate():
		var u=heroes.get(n)
		if not u or u.get("captured_from","")!=c.side or u.get("status","")!="被俘":continue
		if n in state.fallen or n in rescued:continue
		c.captives.erase(n)
		u.erase("captured_from")
		u.erase("appeal_day")
		u.status="负伤" if u.injury>0 else "在役"
		if n not in c.pool:c.pool.append(n)
		rescued.append(n)
	if rescued:
		revision+=1
		if c.side==player:bulletin(c.p,"内政",c.title+"解救俘将，"+"、".join(rescued)+"已归队")
	return rescued

func prisoners():
	var hosts={}
	for c in cities.values():
		if c.side==player:
			for n in c.captives:hosts[n]=c
	return hosts

func appeal_chance(c,n):
	var bonus=heroes[c.gov].charm if heroes.has(c.gov) else 55
	return clampi(bonus+40-heroes[n].loyal,15,90)

const APPEAL_COST=200

# Snapshot the displayed order before successful recruits leave the list.
func appeal_plan(names,city=null):
	var hosts=prisoners()
	var targets={}
	for n in names:
		if n not in hosts or (city!=null and hosts[n].p!=city.p):continue
		if n in heroes and heroes[n].get("appeal_day",-1)!=state.day:
			targets[n]=hosts[n]
	var count=mini(targets.size(),maxi(0,int(economy.funds[player]/APPEAL_COST)))
	return {targets=targets,count=count,cost=count*APPEAL_COST}

func appeal_all(names,city=null):
	var plan=appeal_plan(names,city)
	var joined=0
	var tried=0
	for n in plan.targets:
		if tried>=plan.count:break
		var c=plan.targets[n]
		if manage(c,"劝降",n,true):
			tried+=1
			if n in c.pool:joined+=1
	var left=plan.targets.size()-tried
	if not tried:
		msg("国库不足 200 金" if left else "本回合已无可劝降的俘将")
		return
	var summary="归降 %d 人 · 拒降 %d 人 · 花费 %d 金"%[joined,tried-joined,tried*APPEAL_COST]
	if left:summary+=" · 金不足，未劝 %d 人"%left
	msg(summary)
	bulletin(city.p if city!=null else home(),"招降",summary)

func manage(c,act,prisoner="",batch=false):
	if c.side!=player:return false
	match act:
		"招募":
			return recruits.hire(self,c,prisoner)
		"劝降","释放","斩首":
			if not c.captives:return false
			var n=prisoner if prisoner else c.captives[0]
			if n not in c.captives or not heroes.has(n):return false
			if act=="斩首" and ruler(n):return false
			var u=heroes[n]
			var result=""
			if act=="劝降":
				if u.get("appeal_day",-1)==state.day:
					msg(n+"本回合已拒降")
					return false
				if not pay(c,APPEAL_COST):return false
				if rng.randi_range(0,99)>=appeal_chance(c,n):
					u.appeal_day=state.day
					u.loyal=maxi(0,u.loyal-8)
					if batch:return true
					msg(n+"拒降，忠诚降至%d，下回合可再劝"%u.loyal)
					bulletin(c.p,"劝降",note)
					return true
				c.pool.append(n)
				u.status="投降"
				u.loyal=60
				result=n+"在"+c.title+"归降我军"
			elif act=="释放":
				var home=refuge(u.get("captured_from",""),c.p)
				if home:
					home.pool.append(n)
					u.status="在役"
					result=n+"获释，返回"+home.title
				else:
					u.status="在野"
					if n not in state.ready:state.ready.append(n)
					result=n+"获释，成为在野武将"
			else:
				u.status="阵亡"
				state.fallen.append(n)
				result=n+"在"+c.title+"被斩首"
			economy.court.revoke(self,n)
			c.captives.erase(n)
			u.erase("captured_from")
			u.erase("appeal_day")
			revision+=1
			economy.appoint(self,c)
			if batch:return true
			bulletin(c.p,act,result)
			msg(result)
			return true
		_:
			return false
func dispatch(c,group,count,kind,chosen=[]):
	if war.current(self,c):
		msg("围城中请使用出城迎战")
		return -1
	if c.side!=player or group.is_empty() or group.size()>3 or count<0 or count>c.guard:
		msg("请选一至三将，确认兵力不超过驻军")
		return -1
	var unique=[]
	var cap=0
	for n in group:
		if n not in c.pool or n in unique or heroes[n].injury>0:
			msg("该武将不在城内或正在养伤")
			return -1
		unique.append(n)
		cap+=growth.troop_limit(heroes[n])
	if count>cap:
		msg("统率不足，最多可带 %d 兵"%cap)
		return -1
	var mix=chosen if chosen else corps.plan(self,c,null,group,count)
	var grain=economy.departure_food(c,count,mix,0,economy.court.rate(self,c.side).rations)
	var shortage=corps.conflict(c,mix)
	if shortage:
		msg(shortage)
		return -1
	var why=corps.issue(self,group,mix,corps.stock(self,c))
	if corps.total(mix)!=count or why:
		msg(why if why else "兵数不符，请打开分兵调配")
		return -1
	if not kind in economy.scale.units or not pay(c,war.equipment(mix) if economy.modern else 0,grain):return -1
	corps.equip(c,mix)
	economy.take(c,kind,count)
	corps.refresh(c)
	for n in group:
		c.pool.erase(n)
		c.leaders.erase(n)
	economy.appoint(self,c)
	var uid=spawn(c.p,group.duplicate(),count,player,kind,grain)
	armies[uid].mix=mix.duplicate()
	departure_alerts.clear()
	check_departure(armies[uid])
	msg(group[0]+("率部出征" if count else "出发调动，右键己方城市入驻"))
	return uid
func officer_factor(names,with_lead=true):
	var bonus=0.0
	for n in names:
		var u=heroes[n]
		bonus+=(u.war+(u.lead if with_lead else 0)+u.wit)*.00085*(.55+u.energy*.0045)*(.5 if u.injury else 1.0)
	return 1.+bonus
func power(names,men,morale):
	return men*officer_factor(names)*(.55+morale*.005)
func contact(a,p,foe_id=-1,prepared=false):
	if a.men==0:
		a.pos=point(a.p)
		stop(a)
		msg("前方有敌军，仅武将无法交战")
		return
	var f=enemy(p) if foe_id<0 else foe_id
	if f<0 and p not in cities and p not in state.fords:return
	if protected_at(a.side,p) or (f in armies and at_peace(a.side,armies[f].side)):return
	if interactive_step and foe_id<0 and not prepared:
		var side=armies[f].side if f>=0 else river.owner(self,p)
		if new_conflict(side):
			if f<0 and p in cities and war.required(self,cities[p]):
				var c=cities[p]
				if war.current(self,c) or a.men<war.minimum(c) or a.grain<=0:
					war.start(self,a,c,a.port>=0)
					return
			event={kind="宣战",incoming=false,side=side,p=p,id=a.id,goal=armies[f].names[0]+"部" if f>=0 else ""}
			return
	if f<0 and p in state.fords:
		river.contest(self,a,p)
		return
	var foe=armies[f] if f>=0 else cities[p]
	if f<0 and not prepared and war.required(self,foe):
		war.start(self,a,foe,a.port>=0)
		return
	if f<0:foe=muster.defense(self,foe)
	var line=economy.line(self,foe) if f<0 else {}
	var ns=foe.names if f>=0 else line.names
	var men=foe.men if f>=0 else line.men
	var own=economy.army_force(self,a,foe if f<0 else null)
	var other=economy.army_force(self,foe) if f>=0 else line.power
	var defense=growth.best(self,ns)
	event={kind="提示",id=a.id,p=p,f=f,left=a.names.duplicate(),right=ns.duplicate(),title=ns[0]+"军" if f>=0 else foe.title,own=a.men,other=men,force_left=own,force_right=other*growth.factor(defense),enemy_plan=defense,rank=growth.rank(self,a.names)}
	if f<0:
		event.reserve=foe.guard-men
		event.full_defense=economy.modern
		event.bench=foe.pool.filter(func(n):return n not in ns)
	growth.forecast(event,growth.best(self,a.names))
	if f>=0 and a.has("block"):event.hold_block=true
	else:stop(a)
	if foe_id>=0:
		if river.public_bank(self,a.p):event.hold_bank=true
		notify_attack(foe.side,p,a.id)
func retreat():
	if event.get("forced_assault",false) or event.get("sortie",false):return
	encounter.cancel()
	if event.get("kind")!="提示" or event.get("protect",false):return
	var a=armies[event.id]
	a.erase("rush")
	war.clear(self,a)
	if event.get("landing",false):
		a.erase("local_ferry")
		var course=a.outbound.duplicate()
		course.reverse()
		course.pop_front()
		course.append(a.port)
		a.voyage=course
		a.mode="返航"
		event={}
		return
	if event.get("hold_bank",false) and event.p==a.p:
		var shore=river.free_shore(self,a)
		if shore<0:
			msg("岸边没有退路，请迎战")
			return
		a.p=shore
		a.pos=point(shore)
		stop(a)
		revision+=1
		event={}
		return
	var away=(point(a.p)-point(event.p)).normalized()
	var best=-1
	var score=0.0
	for q in links[a.p]:
		if not legal(q) or hostile(q) or armies.values().any(func(b):return b.p==q):continue
		var dot=(point(q)-point(a.p)).dot(away)
		if dot>score:
			best=q
			score=dot
	if best>=0:
		a.erase("station")
		a.camp=false
		a.path=[best]
		a.retreat=true
		a.mode="撤退"
		msg("向后撤离一格")
	else:msg("退路受阻，原地停军")
	event={}
func refuge(side,p):
	var best=null
	for c in cities.values():
		if c.side==side and (best==null or point(c.p).distance_squared_to(point(p))<point(best.p).distance_squared_to(point(p))):
			best=c
	return best

func ruler(n):
	for side in cfg.starts:
		if side not in state.defeated and recruits.lord(self,side)==n:return true
	return false

func fate(n,roll,defeat,removed,can_die):
	if ruler(n):return "负伤" if removed or roll<23 else "平安"
	var rates=economy.rules.fates
	# A battlefield defeat can still lead to captivity. Execution is a separate command.
	var famous=n in economy.rules.renowned
	var rate=rates.renowned if famous else rates.ordinary
	if can_die and not famous and roll<(rate.deathLoss if defeat else rate.deathWin):return "阵亡"
	if removed:return "逃脱" if roll>=100-rate.escape-armory.bonus(heroes.get(n,{})).get("escape",0) else "被俘"
	return "负伤" if roll<23 else "平安"

func casualties(ns,defeat,removed,side,victor,p,fates):
	for n in ns.duplicate():
		var hero=heroes[n]
		var roll=rng.randi_range(0,99)
		var outcome=fate(n,roll,defeat,removed,removed or ns.size()>1)
		if outcome in ["阵亡","被俘"]:economy.court.revoke(self,n)
		if removed and outcome=="负伤":
			hero.injury=3
			hero.status="负伤"
			var safe=refuge(side,p)
			ns.erase(n)
			regent.resettle(self,side,[n],0,0,p)
			fates[n]={status="负伤",where=safe.title if safe else "在野"}
		elif outcome=="阵亡":
			hero.status="阵亡"
			state.fallen.append(n)
			ns.erase(n)
		elif removed:
			var host=refuge(victor,p) if outcome=="被俘" else null
			if host:
				if hero.loyal<50:
					hero.status="投降"
					hero.loyal=60
					host.pool.append(n)
				else:
					hero.status="被俘"
					hero.captured_from=side
					host.captives.append(n)
				revision+=1
				fates[n]={status=hero.status,where=host.title}
			else:
				hero.status="逃脱"
				regent.resettle(self,side,[n],0,0,p)
			ns.erase(n)
		elif outcome=="负伤":
			hero.status="负伤"
			hero.injury=3
		else:continue
		if not fates.has(n):fates[n]={status=hero.status,where=""}

# Archive the final roster before another day, transfer or persuasion changes it.
func chronicle(e,side,other_side):
	armory.settle(self,e,side,other_side)
	peace.record(self,side,other_side,e)
	sight.refresh(self)
	if player not in [side,other_side] and not sight.seen(e.p):return
	e.sides=[side_name(side)+"军",side_name(other_side)+"军"]
	e.day=state.day
	e.roster={}
	e.totals=[]
	e.list_page=0
	e.kind="战报"
	if e.has("manual") and e.manual.has("aids"):e.aids=e.manual.aids
	if e.has("manual"):e.battle_mode=e.manual.mode
	if e.get("manual",{}).get("automatic",false):e.erase("manual")
	var fates=e.get("fates",{})
	for group in [e.left+e.get("left_bench",[]),e.right+e.get("bench",[])]:
		var counts={"阵亡":0,"负伤":0,"被俘":0,"投降":0}
		for n in group:
			var u=heroes[n].duplicate(true)
			u.status=fates.get(n,{}).get("status","未参战" if n in e.get("bench",[]) or n in e.get("left_bench",[]) else "平安")
			if u.status in counts:counts[u.status]+=1
			e.roster[n]=u
		e.totals.append(counts)
	var loc=cities[e.p].title if e.p in cities else state.fords[e.p].title if e.p in state.fords else river.docks.get(e.p,"野战")
	e.note="%s · %s胜   %s损%d  %s损%d"%[loc,e.sides[0 if e.win else 1],e.sides[0],e.lost,e.sides[1],e.kill]
	if e.has("surrender"):
		var row=e.surrender
		e.note="%s · %s胜   胜方战损%d  败方战损%d"%[loc,e.sides[0 if e.win else 1],row.winner_loss,row.loss]
		if row.has("recovered"):
			e.note+="  胜方救回%d（%.1f%%），阵亡%d  败方阵亡%d"%[row.recovered,row.winner_rate*100.,row.winner_dead,row.dead]
			if row.get("winner_routed",0)+row.get("loser_routed",0):
				e.note+="  溃兵归队%d、被俘%d"%[row.winner_routed,row.loser_routed]
		e.note+="  俘兵%d"%row.total
		e.note+="（余兵%d，伤俘%d"%[row.alive,row.wounded]
		if row.loss:e.note+="，伤俘率%.1f%%"%(100.*row.rate)
		e.note+="）"
		e.note+="  补队%d  入预备%d"%[row.joined,row.reserve]
		if row.get("sent",0):e.note+="  押送%d → %s（运输队%03d）"%[row.sent,row.destination,row.convoy_id]
		if row.dismissed:e.note+="  解散%d"%row.dismissed
	if e.get("rescued",[]):e.note+="  解救俘将 "+"、".join(e.rescued)
	if e.has("escape_result"):e.note+="  "+e.escape_result
	if e.get("impact",""):e.note+="  "+e.impact
	bulletin(e.p,"战报",e.note,e.get("id",-1))
	state.bulletins[0].report=e.duplicate(true)

func resolve():
	if event.get("kind")!="提示":return false
	var spec=encounter.build(self)
	var answer=preload("res://game/battle/automatic.gd").simulate(spec,rng)
	return encounter.accept(self,answer)

func destinations(p):
	var result=[]
	for f in map.walk.ferries:
		if cities[p].id in f.ports:
			for c in cities.values():
				if c.id in f.ports and c.p!=p:result.append(c.p)
	return result
func ferry(p,dest=-1):
	if not cities.has(p):return []
	for f in map.walk.ferries:
		if cities[p].id not in f.ports or (dest>=0 and (dest==p or cities[dest].id not in f.ports)):continue
		var via=[]
		var end=f.ports[1]
		for q in f.via:via.append(idx(q))
		if cities[p].id==end:
			via.reverse()
			end=f.ports[0]
		for c in cities.values():
			if c.id==end:
				via.append(c.p)
				return via
	return []
func travel(selection,p,append=false,mode="行军",target=-1,sent=[]):
	if not selection:
		msg("请先左键选择我军")
		return false
	if p in cities and target<0 and (cities[p].side==player or alliance.linked(self,player,cities[p].side)):
		var foe=war.current(self,cities[p])
		if foe and (cities[p].side==player or peace.fighting(self,player,foe.side)):
			target=foe.id
			p=foe.p
			mode="解围"
	if p in cities and cities[p].side==player and mode=="行军" and target<0:mode="入城"
	if not append and target<0 and p in cities and cities[p].type=="port":
		for uid in selection.duplicate():
			if uid not in armies:continue
			var origin=armies[uid].p
			if origin in cities and cities[origin].side==player and p in destinations(origin):
				if not port_action(cities[origin],"启航",selection,p):return false
				sent.append(selection.front())
				return true
	departure_alerts.clear()
	var issued=false
	for uid in selection.duplicate():
		if uid in armies and uid!=target and command(armies[uid],p,append,mode,target):
			issued=true
			sent.append(uid)
	return issued
func port_action(c,key,selection,dest=-1):
	if c.type!="port" or c.side!=player:return false
	if war.current(self,c):msg("港口被围，须先解围");return false
	if key=="造船":
		if not pay(c,economy.ship(c)):return false
		c.ships+=1
		msg("渡船已备妥")
		return true
	var route=ferry(c.p,dest)
	if route and protected_at(c.side,route.back()):return false
	if not route or not c.ships:
		msg("请先在港口造船")
		return false
	for uid in selection.duplicate():
		if not armies.has(uid):continue
		var a=armies[uid]
		if a.p==c.p and a.port<0 and not hostile(c.p) and points(a)>0 and a.side==player and not a.voyage and not a.retreat and a.pos.distance_to(point(c.p))<.1:
			a.erase("station")
			stop(a)
			a.port=c.p
			a.outbound=route.duplicate()
			a.voyage=route
			a.mode="渡江"
			selection.erase(uid)
			selection.push_front(uid)
			c.ships-=1
			departure_alerts.clear()
			supply_departure(a)
			msg("启航前往"+cities[route.back()].title)
			return true
	msg("先选中港口内已出征的部队")
	return false
func save_game(path=save_path):
	if event:return false
	trim_armies()
	state.seed_state=rng.state
	state.map_sites=cities.size()
	var temp=path+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return false
	f.store_var(state,false)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or read_campaign(temp).is_empty():return false
	return DirAccess.rename_absolute(temp,path)==OK

# Older archives have 74 sites. Inherit the current nearby owner, not the
# opening faction, and never remove an officer from an existing army or pool.
const HETAO={"sf":"n0","mj":"n5","ls":"n15"}
func extend_hetao(saved,year):
	var towns=saved.cities
	var before_ports=cities.size()-eras.WEST_PORTS.size()
	if towns.size() in [cities.size(),before_ports]:return true
	if saved.has("map_sites") or towns.size()!=before_ports-HETAO.size():return false
	for id in HETAO:
		if by_id[id] in towns:return false
		var old=towns.get(by_id[HETAO[id]])
		if not old is Dictionary or old.get("id")!=HETAO[id] or not old.has("side"):return false
	for id in HETAO:
		var p=by_id[id]
		var side=towns[by_id[HETAO[id]]].side
		var c={id=id,p=p,title=economy.sites[id].name,type="city",side=side,level=2,
			guard=int(eras.campaigns[year].garrison[id]),pop=roundi(corps.db.cities[id].population*.68),
			wall=60,gov="",pool=[],captives=[],built=[],ships=0}
		if year!="legacy":
			c.native_level=2
			war.update(c,true)
		economy.setup(c)
		corps.sync(c)
		towns[p]=c
	return true

# Upgrade only complete 77-site saves, after the optional Hetao migration.
# Do not clone a port from the running game, which may have changed hands.
func extend_ports(saved,year):
	var towns=saved.cities
	if towns.size()==cities.size():return true
	var previous=cities.size()-eras.WEST_PORTS.size()
	if towns.size()!=previous or saved.get("map_sites",previous)!=previous:return false
	var scenario=eras.campaigns[year]
	for id in eras.WEST_PORTS:
		var p=by_id[id]
		var home=eras.WEST_PORTS[id]
		var source=towns.get(by_id[home])
		if p in towns or not source is Dictionary or source.get("id")!=home or not source.has("side"):return false
		var lv=int(scenario.levels[id])
		var c={id=id,p=p,title=economy.sites[id].name,type="port",side=source.side,level=lv,
			guard=int(scenario.garrison[id]),pop=roundi(corps.db.cities[id].population*.68),
			wall=30+10*lv,gov="",pool=[],captives=[],built=[],ships=int(scenario.ships[id]),
			grain=int(economy.rules.treasury.baseFood+economy.rules.treasury.foodPerLevel*lv)}
		if year!="legacy":
			c.native_level=lv
			c.wall=war.WALL[war.tier(c)]
		economy.setup(c)
		corps.prepare(c)
		corps.Drill.init(c)
		towns[p]=c
		# A formerly open hex can have a hostile army sitting on it.
		for a in saved.armies.values():
			if a is Dictionary and a.get("p")==p and a.get("port",-1)<0 and a.get("side")!=c.side:
				a.leave_new_port=true
	saved.map_sites=towns.size()
	return true

# M4.9.12 stored sites by tile. Only move formations attached to the old gate.
func migrate_pass(saved):
	var old=idx([44,15])
	var gate=by_id.hl
	if old not in saved.cities or not saved.cities[old] is Dictionary or saved.cities[old].get("id")!="hl" or gate in saved.cities:return
	var city=saved.cities[old]
	saved.cities.erase(old)
	city.p=gate
	saved.cities[gate]=city
	for a in saved.armies.values():
		if not a is Dictionary:continue
		var moved=a.get("p")==old or a.get("block")==old
		if moved:
			a.p=gate if a.get("p")==old else idx([43,17])
			a.pos=point(a.p)
		for k in ["station","block","origin","objective","bank"]:
			if a.get(k)==old:a[k]=gate
		for order in a.get("queue",[]):
			if order[0]==old:order[0]=gate
		if a.get("path",[]) and (moved or old in a.path or gate in a.path):
			if a.path.back()==old:a.path[-1]=gate
			a.repath_pass=true

# Saves index cities by cell. Move the old garrison with its city, exchange
# the vacated field and its facilities, and recalculate affected land orders.
const OLD_SEATS={"n7":[42,17],"cd":[26,26],"jy":[56,25],"n10":[50,17]}
const PRE_SPACING={
	"cd":[25,26],"yf":[35,23],"nz":[27,31],"xy":[42,22],"wc":[43,19],"xn":[48,23],
	"hf":[55,21],"gl":[59,21],"wl":[40,28],"cc":[51,26],"wj":[62,26],"kj":[59,27],
	"dy":[55,27],"n8":[46,18],"n9":[49,20],"n11":[51,15],"n14":[47,13],"n30":[61,29]
}

func migrate_seats(saved):
	var swaps={}
	# Chengdu has two historic positions. Only a matching city id may move.
	for seats in [OLD_SEATS,PRE_SPACING]:
		for id in seats:
			var old=idx(seats[id])
			var dst=by_id[id]
			var seat=saved.cities.get(old)
			if not seat is Dictionary or seat.get("id")!=id or dst in saved.cities:continue
			saved.cities.erase(old)
			seat.p=dst
			saved.cities[dst]=seat
			swaps[old]=dst
			swaps[dst]=old
			if dst in saved.buildings:
				saved.buildings[old]=saved.buildings[dst]
				saved.buildings.erase(dst)
	if not swaps:return
	if saved.get("bulletins",[]) is Array:
		for row in saved.get("bulletins",[]):
			if row is Dictionary and row.get("p") in swaps:row.p=swaps[row.p]
	if saved.get("plans32",{}) is Dictionary:
		for plan in saved.get("plans32",{}).values():
			if not plan is Dictionary or not plan.get("bases") is Array or not plan.get("jobs") is Dictionary:continue
			for key in ["target","avoid"]:
				if plan.get(key) in swaps:plan[key]=swaps[plan[key]]
			for i in plan.bases.size():plan.bases[i]=swaps.get(plan.bases[i],plan.bases[i])
			var jobs={}
			for p in plan.jobs:jobs[swaps.get(p,p)]=plan.jobs[p]
			plan.jobs=jobs
	# Only endpoints move. Keep intermediate road cells and all water nodes
	# in place. Rebuild changed legs once the saved ownership has been restored.
	if saved.get("convoys",[]) is Array:
		for t in saved.get("convoys",[]):
			if not t is Dictionary or not t.get("path") is Array:continue
			var replan=t.get("node") in swaps or t.get("dest") in swaps or t.path.any(func(p):return p in swaps)
			for key in ["origin","dest","node","escort_from"]:
				if t.get(key) in swaps:t[key]=swaps[t[key]]
			if replan and t.has("node"):
				t.p=t.node%freight.SEA
				t.path=[]
				t.progress=0
				t.repath_seat=true
	var taken={}
	for a in saved.armies.values():
		if not a is Dictionary or not a.has_all(["p","path","queue"]):continue
		if not a.queue is Array or not a.path is Array:continue
		var moved=a.p in swaps
		if moved:
			a.p=swaps[a.p]
			a.pos=point(a.p)
		taken[a.p]=true
		for k in ["station","block","origin","objective","op32","post32","move32","raid","raid_goal","raid_hex"]:
			if a.get(k) in swaps:a[k]=swaps[a[k]]
		for order in a.queue:
			if order is Array and order.size() and order[0] in swaps:order[0]=swaps[order[0]]
		if a.path and (moved or a.path.any(func(p):return p in swaps)):
			if a.path.back() in swaps:a.path[-1]=swaps[a.path.back()]
			a.repath_pass=true
	# A vacated seat can now be two steps away. Prefer the closest free
	# approach instead of stacking besiegers on top of a city or another army.
	for a in saved.armies.values():
		if not a is Dictionary or a.get("block") not in swaps or not a.has("p") or a.get("port",-1)>=0:continue
		if a.block not in saved.cities or war.land_edge(self,a.p,a.block):continue
		var options=links[a.block].filter(func(p):return p not in taken and p not in saved.cities and p not in river.docks and war.land_edge(self,p,a.block))
		if not options:continue
		var src=point(a.p)
		options.sort_custom(func(x,y):return point(x).distance_squared_to(src)<point(y).distance_squared_to(src))
		a.p=options[0]
		taken[a.p]=true
		a.pos=point(a.p)
		if a.has("raid_hex"):a.raid_hex=a.p

func read_campaign(path):
	if not FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<4:return {}
	var size=f.get_32()
	if size!=f.get_length()-4:return {}
	f.seek(0)
	var s=f.get_var(false)
	if not s is Dictionary or s.get("serial")!=30:return {}
	for key in save_types:
		if not s.has(key) or typeof(s[key])!=save_types[key]:return {}
	if not eras.migrate(s):return {}
	if s.has("grain") and not s.grain is Dictionary:return {}
	if typeof(s.get("fog",false))!=TYPE_BOOL:return {}
	if s.has("fords") and not s.fords is Dictionary:return {}
	var year=eras.year_of(s)
	if year not in eras.campaigns:return {}
	var starts=eras.campaigns[year].starts
	if s.get("player","") not in starts:return {}
	if not economy.court.valid(s,starts):return {}
	if not s.get("truces",{}) is Dictionary:return {}
	for pair in s.get("truces",{}):
		if not pair is String or typeof(s.truces[pair])!=TYPE_INT:return {}
		var sides=pair.split("|")
		if sides.size()!=2 or sides[0] not in starts or sides[1] not in starts or sides[0]>=sides[1]:return {}
		if s.truces[pair]<=s.day or s.truces[pair]>s.day+peace.LENGTH:return {}
	if not armory.valid(s,starts) or not recruits.valid(s,starts):return {}
	if not alliance.valid(s,starts) or not peace.valid_fronts(s,starts):return {}
	migrate_pass(s)
	migrate_seats(s)
	if not s.has("seed_state") or not extend_hetao(s,year) or not extend_ports(s,year):return {}
	for a in s.armies.values():
		if a is Dictionary and a.has("block"):
			if not a.has_all(["need","elapsed","landing_siege"]) or a.block not in s.cities or not s.cities[a.block] is Dictionary or s.cities[a.block].get("besieger")!=a.get("id"):return {}
			if typeof(a.need)!=TYPE_INT or typeof(a.elapsed)!=TYPE_INT or a.need<1 or a.need>5 or a.elapsed<0:return {}
			if typeof(a.get("arrival",false))!=TYPE_BOOL or (a.get("arrival",false) and a.elapsed!=0):return {}
			if typeof(a.get("siege_notice",false))!=TYPE_BOOL or (a.get("siege_notice",false) and a.elapsed<a.need):return {}
		if not a is Dictionary or not a.has_all(["p","id","names","pos","path","queue","mode","men"]):return {}
		if a.get("side") not in starts:return {}
		if a.has("raid") and (typeof(a.raid)!=TYPE_INT or a.raid not in cities or a.get("raid_enemy") not in starts or a.get("raid_hex")!=a.p):return {}
		if a.has("cart_order") and (typeof(a.cart_order)!=TYPE_INT or typeof(a.get("cart_until"))!=TYPE_INT or typeof(a.get("cart_guard"))!=TYPE_BOOL or typeof(a.get("objective"))!=TYPE_INT):return {}
		if a.has("chase_raid") and (typeof(a.chase_raid)!=TYPE_INT or typeof(a.get("chase_until"))!=TYPE_INT or typeof(a.get("objective"))!=TYPE_INT):return {}
		if a.has("raid_goal") and (a.raid_goal not in cities or a.get("raid_owner") not in starts or typeof(a.get("raid_until"))!=TYPE_INT):return {}
		if a.has("mix") and not corps.valid_mix(a.mix):return {}
		if a.names.size()<1 or a.names.size()>3 or a.p<0 or a.p>=cells.size():return {}
		for n in a.names:
			if not s.heroes.has(n):return {}
	for p in cities:
		var c=s.cities.get(p)
		if not c is Dictionary or c.get("side") not in starts or c.get("id")!=cities[p].id or not Works.valid(c) or not corps.Drill.valid(c,corps):return {}
		if c.has("famine"):
			if not c.famine is Dictionary or cities[p].type!="city":return {}
			for k in ["days","guard","pop","spirit","wall"]:
				if typeof(c.famine.get(k))!=TYPE_INT or c.famine[k]<0:return {}
			if c.famine.days<1:return {}
	migrate_jianwei(s)
	if not freight.valid(self,s) or not strategy.valid(s,starts):return {}
	return s

# Old orders crossed directly between the north dock and Jianwei city.
# Replace that one edge with ferry + land, including routes already at sea.
func migrate_jianwei(saved):
	var north=idx([27,26])
	var city=by_id.ja
	var south=idx([28,28])
	var old_water=idx([26,27])
	var water=idx([27,27])
	for a in saved.armies.values():
		if not a.path is Array:continue
		var prev=a.p
		if a.get("port",-1)>=0 and a.get("voyage",[]):
			var dest=a.voyage.back()
			if (a.port==north and dest==city) or (a.port==city and dest==north):
				# Resume an unfinished crossing at the last secure bank. No free
				# landing, loss of cargo, or duplicate destination in AI orders.
				prev=a.port
				a.p=prev
				a.pos=point(prev)
				a.port=-1
				a.voyage=[]
				for key in ["bank","trail","outbound","local_ferry"]:a.erase(key)
				if saved.player==a.side:a.path.push_front(dest)
			elif a.side==saved.player:prev=dest
		var route=[]
		for p in a.path:
			if (prev==north and p==city) or (prev==city and p==north):
				route.append(south)
			route.append(p)
			prev=p
		a.path=route
	# Ordinary river traffic stays on the channel. The shuttle node belongs
	# solely to this ferry and needs both a new coordinate and a land leg.
	if not saved.get("convoys",[]) is Array:return
	var old_node=2*freight.SEA+old_water
	var new_node=2*freight.SEA+water
	for t in saved.get("convoys",[]):
		if not t is Dictionary or not t.get("path") is Array:continue
		if t.get("node")!=old_node and old_node not in t.path and t.get("dest")!=old_node:continue
		var prev=t.get("node")
		if prev==old_node and t.get("p")==old_water:
			t.node=new_node
			t.p=water
		if t.get("dest")==old_node:t.dest=new_node
		var route=[]
		for p in t.path:
			if (prev==city and p==old_node) or (prev==old_node and p==city):route.append(south)
			route.append(new_node if p==old_node else p)
			prev=p
		t.path=route
		t.progress=0

# Resolve all newly blocked positions before routing. A blocked enemy still on a
# removed node would otherwise be passed to AStar during another army's replan.
func migrate_barriers():
	for a in armies.values():
		a.queue=a.queue.filter(func(order):return order[0] not in barriers)
		if (a.erase("leave_new_port") or a.p in barriers) and a.port<0:
			a.p=Frontier.new().relocate(self,a)
			raid.cancel(a)
			a.pos=point(a.p)
			a.erase("station")
			if a.has("block") and a.p not in links[a.block]:war.clear(self,a)
			if a.path:a.repath_pass=true
		if a.get("objective",-1) in barriers:
			a.erase("objective")
			a.erase("relief")
			a.erase("reinforce")
	# Preserve an in-progress crossing. AI includes the arrival bank in its
	# path, while a player's local ferry has already popped that step.
	for a in armies.values():
		if a.port<0 or (not a.get("repath_pass",false) and not a.path.any(func(p):return p in barriers)):continue
		var bank=a.voyage.back() if a.voyage else -1
		var dest=a.path.back()
		a.path=([bank] if bank in graph.weights and a.side!=player else [])
		if bank in graph.weights:a.path.append_array(path(bank,dest,a.side,march_mix(a)))
		if a.side!=player and a.path.size()==1:
			# A ford can be the fallback landing, never a reinforcement city.
			a.erase("reinforce")
			a.erase("relief")
			a.objective=bank

func load_game(path=save_path):
	var s=read_campaign(path)
	if not s:return false
	encounter.cancel()
	departure_alerts.clear()
	strategy=preload("res://game/strategy/grand_strategy.gd").new()
	state=s
	closing_month=false
	freight.calendar=state
	cfg=eras.campaigns[eras.year_of(s)]
	economy.funds=state.funds
	player=s.player
	cities=s.cities
	heroes=s.heroes
	armies=s.armies
	# Old saves may still list a defeated faction, or only have a live siege.
	for side in state.defeated:peace.eliminate(self,side)
	for a in armies.values():
		if a.has("block"):peace.engage(self,a.side,cities[a.block].side)
	river.init_owners(self)
	freight.replan_legacy(self)
	migrate_barriers()
	for i in state.buildings.keys():
		if state.buildings[i]=="桥梁":state.buildings.erase(i)
	for a in armies.values():
		if a.port>=0:
			var former=[idx([30,20]),idx([31,20])]
			if a.p in former or a.voyage.any(func(p):return p in former):
				if a.p in former:a.p=idx([32,20])
				a.pos=point(a.p)
				var end=a.voyage.back() if a.voyage else a.p
				a.voyage=river.route(a.p,idx([32,20]) if end in former else end)
			for k in ["trail","outbound"]:
				if a.has(k):a[k]=a[k].filter(func(p):return p not in former)
			a.erase("repath_pass")
			continue
		a.queue=a.queue.filter(func(order):return order[0] not in frontier)
		if a.p in frontier:
			a.p=Frontier.new().relocate(self,a)
			a.pos=point(a.p)
			stop(a)
			a.erase("station")
			a.erase("objective")
			a.erase("repath_pass")
			continue
		if a.erase("repath_pass") or not legal(a.p) or a.path.any(func(i):return not legal(i)):
			if not legal(a.p):a.p=graph.get_closest_point(a.pos)
			a.pos=point(a.p)
			var dest=a.path.back() if a.path else a.p
			a.path=path(a.p,dest,a.side,march_mix(a))
			if not a.path:
				stop(a)
				a.erase("objective")
				a.erase("reinforce")
				a.erase("relief")
	# M5.27.4 and earlier could save a cross-river blockade, including
	# ready assaults. Clear before settlement or any pending combat prompt.
	for a in armies.values():
		if a.has("block") and not war.positioned(self,a,a.block):
			var c=cities[a.block]
			war.cancel(self,a)
			if player in [a.side,c.side]:bulletin(c.p,"围城",c.title+"围军未在相邻陆地，已解除围城")
	# Earlier versions could leave friendly prisoners behind after recapture.
	for town in cities.values():free_compatriots(town)
	economy.restore(self)
	for c in cities.values():
		# Legacy national stock has now been divided and building tiers restored.
		if war.current(self,c):war.reserve(self,c)
		else:war.release_reserve(c)
	raid.clean(self)
	for t in state.get("convoys",[]):
		if t.erase("repath_seat") and t.dest>=0:freight.prepare_leg(self,t)
	economy.court.clean(self)
	for n in heroes:growth.refresh(n,heroes[n])
	for n in state.get("pending_debuts",{}):growth.refresh(n,state.pending_debuts[n])
	for a in armies.values():growth.reconcile(self,a,true)
	# Recompute from the restored roster and court. Old excess is not city stock.
	trim_armies()
	rng.state=s.seed_state
	recruits.init(self)
	armory.init(self)
	sight.refresh(self)
	revision+=1
	event={}
	return true

func reinforce(a):
	if a.side!=player or a.retreat or a.port>=0 or event:return false
	var c=economy.nearest(self,a.p)
	if not c or a.pos.distance_to(point(c.p))>STEP+.1:
		msg("靠近己方据点可补粮，补兵须先入城")
		return false
	if war.current(self,c):return false
	var food=mini(maxi(0,economy.provisions(a.men,a.get("mix",[]),economy.court.rate(self,a.side).rations)-a.grain),c.grain)
	if food==0:
		msg("携粮已足或城内余粮不足，补兵须入城调配")
		return false
	c.grain-=food
	a.grain+=food
	msg("%s拨付 %d 粮，补兵须入城调配"%[c.title,food])
	return true

func place_name(p):
	if p in cities:return cities[p].title
	if p in river.docks:return river.docks[p]
	return "（%d，%d）"%[p%w+1,int(p/w)+1]

# Player movement occurs before daily(), scheduled freight after day advances.
# Keep both visible through the next decision phase. No extra save root keys.
func arrival(p,body,uid=-1,cart=-1,settled=false,category="抵达"):
	bulletin(p,category,body,uid)
	var row=state.bulletins[0]
	row.arrival_until=state.day+int(not settled)
	if cart>=0:row.cart_id=cart

func arrivals(unread=true):
	var rows=[]
	for row in state.get("bulletins",[]):
		if not row.has("arrival_until"):
			if not unread and row.category=="抵达":rows.append(row)
			continue
		if not unread or row.arrival_until>=state.day:rows.append(row)
	return rows

func read_arrivals():
	for row in arrivals():row.arrival_until=-1

func bulletin(p,category,body,uid=-1):
	if not state.has("bulletins"):state.bulletins=[]
	state.bulletins.push_front({p=p,category=category,body=body,id=uid,day=state.day})
	if state.bulletins.size()>300:
		var last=state.bulletins.size()-1
		if state.bulletins[last].category!="内政" and state.bulletins.slice(200).any(func(r):return r.category=="内政"):
			while state.bulletins[last].category!="内政":last-=1
		state.bulletins.remove_at(last)

func occupied(a,p,reserve=false):
	if p in cities:return false
	for b in armies.values():
		if b.id==a.id:continue
		if b.side!=a.side and not river.water.has_point(p):continue
		if b.p==p:return true
		if reserve and ((b.path and b.path.back()==p) or (b.voyage and b.voyage.back()==p)):return true
	return false

