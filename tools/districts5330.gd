extends SceneTree
var checks=0
var failed=0
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		if failed<12:print("FAIL ",label)

func _initialize():run.call_deferred()

func run():
	var s=load("res://game/strategy/campaign.gd").new()
	var owners=s.land.owner.duplicate()
	var world={w=s.w,h=s.h,rows=s.rows,land=owners,sites={},rivers=s.map.rivers,isolated=s.land.isolated,via=s.land.via_water,shore=s.river.seaports.keys(),lakes=s.map.lakes,peaks=s.map.summits,roads=s.map.roads,years={}}
	for c in s.cities.values():world.sites[c.p]=[c.title,c.type]
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year)
		var d=load("res://game/strategy/districts.gd").new()
		d.build(s)
		check(d.owner==owners and d.districts.size()==61,"same seats "+year)
		var count={}
		var control={}
		var seen={}
		for seat in d.districts:
			check(s.cities[seat].type=="city" and d.owner[seat]==seat,"root")
			for p in d.districts[seat]:
				check(p not in seen and d.owner[p]==seat,"unique")
				seen[p]=seat
				control[p]=d.control(s,p)
			count[s.cities[seat].title]=d.districts[seat].size()
		for p in s.cells.size():
			check(s.legal(p)==seen.has(p),"coverage "+str(p))
			if not seen.has(p):continue
			check(not s.river.water.has_point(p) and d.observed(s,p)!="","water or no side")
			if p in d.distance and d.distance[p]:
				check(s.graph.weights[p].keys().any(func(n):return d.owner[n]==d.owner[p] and d.distance.get(n,99999999)<d.distance[p]),"path "+str(p))
		check(seen.size()==1214 and d.isolated.size()==4 and d.via_water.is_empty(),"components")
		var names={}
		for x in s.cfg.starts:names[x]=s.side_name(x)
		world.years[year]={sides=control,names=names}
		print(year," coverage=",seen.size()," seats=",count.size()," isolated=",d.isolated," via=",d.via_water)
		if year=="190":print(count," ",names)
		for site in s.cities:
			var c=s.cities[site]
			if c.type=="city":continue
			var admin=d.owner[site]
			var a=s.cities[admin]
			var old=a.side
			var held=c.side
			a.side=s.cfg.starts.keys().filter(func(x):return x!=held)[0]
			check(d.control(s,site)==held and d.owner[site]==admin,"independent "+c.title)
			for p in d.districts[admin]:
				if p not in s.cities and p not in s.state.fords:check(d.control(s,p)==a.side,"turnover")
			a.side=old
		s.state.fog=true
		s.sight.refresh(s)
		for p in seen:
			if not s.sight.seen(p):check(d.label(s,p)=="" and d.observed(s,p)=="","hidden")
			elif not s.sight.seen(seen[p]) and p not in s.cities and p not in s.state.fords:
				check(d.observed(s,p)=="" and d.label(s,p)=="辖区未明","hidden seat")
	if OS.get_cmdline_user_args():
		var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(world))
		file.close()
	print("DISTRICTS checks=",checks," failed=",failed)
	quit(int(failed>0))
