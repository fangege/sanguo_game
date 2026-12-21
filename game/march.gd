extends RefCounted
const DT=.125
var key=[]
var reach={}
var hover_key=[]
var preview=[]
# Movement points are simulation ticks, rounded up at each cell as in run().
func points(s,a=null):
	return s.points(a) if a else s.allowance()
func forecast(s,a,route,ship=false,full_intel=false):
	var p=a.p
	var pos=a.pos
	var ticks=0
	var energy=s.heroes[a.names[0]].energy
	var pace=s.speed(a)/(.65+energy*.0035)
	var water=ship or a.port>=0
	var budget=points(s,a)
	var turn_ticks=ceili(s.cfg.initial.daySeconds/DT)
	var costs=[]
	for n in route:
		if not water and s.edge(p,n) in s.crossings:
			var step=s.sailing(a)*DT
			ticks+=1
			for waypoint in s.passage(p,n):
				ticks+=maxi(1,ceili((pos.distance_to(s.point(waypoint))-.01)/step))
				pos=s.point(waypoint)
			costs.append(ticks)
			if (full_intel or s.sight.seen(n)) and s.hostile(n):break
			if n!=route.back():
				ticks=budget+maxi(0,ceili(float(ticks-budget)/turn_ticks))*turn_ticks
			energy=maxi(mini(20,energy),energy-2)
			pos=s.point(n)
			p=n
			continue
		if not water and not a.retreat and (full_intel or s.sight.seen(n)) and s.hostile(n):
			ticks=maxi(ticks,1)
			costs.append(ticks)
			break
		var rate=s.sailing(a) if water else minf(s.sailing(a)*.99,pace*(.65+energy*.0035)*(1.75 if a.retreat else 1.)/s.cost(p,n,a))
		ticks+=maxi(1,ceili((pos.distance_to(s.point(n))-.001)/(rate*DT)))
		costs.append(ticks)
		energy=maxi(mini(20,energy),energy-2)
		pos=s.point(n)
		p=n
	var days=1+ceili(maxi(0,ticks-points(s,a))*DT/s.cfg.initial.daySeconds)
	return {days=days,ticks=ticks,costs=costs}
func refresh(s,a):
	var now=[s.revision,s.sight.revision,s.state.day,a.id,a.p,a.pos,s.speed(a),s.march_mix(a).duplicate(),a.port,a.retreat,points(s,a)]
	if now==key:return
	key=now
	hover_key=[]
	reach={}
	if a.port>=0 or a.retreat:return
	var left=points(s,a)
	if left<=0:return
	var radius=s.speed(a)*DT*left/.68+20
	var seen={a.p:true}
	var todo=[a.p]
	while todo:
		var p=todo.pop_back()
		for n in s.graph.get_point_connections(p):
			if seen.has(n):continue
			seen[n]=true
			if not s.legal(n) or a.pos.distance_to(s.point(n))>radius:continue
			var route=s.path(a.p,n,a.side,s.march_mix(a))
			if not route:continue
			var cost=forecast(s,a,route).ticks
			if cost<=left:
				reach[n]=cost
				if not s.known_hostile(n):todo.append(n)
func hover(s,a,p):
	if hover_key!=[key,p]:
		hover_key=[key,p]
		preview=s.path(a.p,p,a.side,s.march_mix(a))
	return preview
