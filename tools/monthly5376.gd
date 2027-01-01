extends SceneTree
# Run with "write" against the quarterly release, then "read" against the
# monthly release using the same isolated user directory. Optional 2nd arg is read-only.
var checks=0
var failures=0
var s
var f
var c
var road
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures+=1

func fresh():
	s.reset("wei","228",true,false)
	c=s.cities[s.home()]
	c.grain=12000
	s.economy.funds[c.side]=200000
	road=s.links[c.p].filter(func(p):return p not in s.cities and s.graph.has_point(p) and s.war.land_edge(s,p,c.p))

func unit(town,p,men,food):
	var n=town.pool.pop_back()
	town.leaders.erase(n)
	if town.gov==n:town.gov=""
	var a=s.armies[s.spawn(p,[n],men,town.side,"普通步兵",food)]
	a.mix=[men,0,0,0,0,0,0]
	return a

func cart(p,food):
	var id=f.dispatch(s,c.side,c.p,-1,[0,0,0,0,food],false)
	var t=f.find(s,id)
	t.node=p
	t.p=p
	return t

func fixtures(write):
	for year in ["legacy","190","196","228"]:
		s.reset("wei" if year in ["legacy","228"] else "cao",year,true,false)
		var path="user://calendar-"+year+".save"
		for i in 4:
			if write:
				if i:s.daily()
				check(s.save_game(path+str(i)),"write "+year+str(i))
				continue
			check(s.load_game(path+str(i)),"migrate "+year+str(i))
			var st=s.state
			check(st.day==i and s.eras.month(st)==3+3*i and s.eras.calendar_year(st)==s.eras.year_number(st),"calendar preserved")
			var copy="user://again.dat"
			check(s.save_game(copy) and s.load_game(copy) and s.eras.month(s.state)==3+3*i,"no second migration")
			s.daily()
			check(s.eras.month(s.state)==(3+3*i)%12+1 and s.state.day==i+1,"next month")

func migration(path):
	var hash_before=FileAccess.get_sha256(path)
	var raw=FileAccess.open(path,FileAccess.READ).get_var(false)
	s.reset(raw.player,raw.era,true)
	check(s.load_game(path),"read external")
	check(s.state.day==raw.day and s.eras.month(s.state)==3+3*(raw.day%4),"old season")
	check(s.eras.calendar_year(s.state)==int(raw.era)+int(raw.day/4),"old year")
	for p in raw.cities:
		var old=raw.cities[p]
		var now=s.cities[p]
		check([now.pop,now.guard,now.grain,now.side]==[old.pop,old.guard,old.grain,old.side],"old city "+str(p))
	check(s.state.funds==raw.funds and s.state.convoys.size()==raw.convoys.size(),"balances")
	var y=s.eras.calendar_year(s.state)
	var m=s.eras.month(s.state)
	for i in 12:
		s.daily()
		while s.alliance.pending(s):s.alliance.answer(s,false)
		check(s.save_game("user://month-copy.sav") and s.load_game("user://month-copy.sav"),"resave month "+str(i))
	check(s.eras.calendar_year(s.state)==y+1 and s.eras.month(s.state)==m,"one year")
	check(FileAccess.get_sha256(path)==hash_before,"external unchanged")
	print("MIGRATED ",raw.day," to ",s.state.day," ",s.eras.date_label(s.state))

func calendar():
	fresh()
	check(s.peace.LENGTH==12 and s.alliance.TERM==12,"treaty term")
	var output=[]
	var a=unit(c,road[0],1000,800)
	var pace=[]
	var burn=[]
	for i in 12:
		s.state.day=i
		check(s.eras.month(s.state)==i+1 and s.eras.calendar_year(s.state)==228,"month")
		check(f.loss(1000)==(70 if i in [5,6,7] else 50),"cart season")
		check(s.grain_base(a)==900,"six turns constant")
		output.append(s.economy.raw_ledger(s,c).harvest)
		pace.append(s.speed(a))
		burn.append(s.economy.ration(a,s))
	check(output[8]>output[2] and output[2]>output[5] and output[5]>output[0],"annual harvest curve")
	check(pace[8]>pace[5] and pace[5]>pace[0] and burn[0]>burn[8],"travel")
	s.state.day=4
	check(f.remaining(10000,2)==8835,"May to June")
	s.state.day=12
	check(s.eras.calendar_year(s.state)==229 and s.eras.month(s.state)==1,"new year")
	s.reset("cao","190",true,false)
	for n in s.state.pending_debuts:
		var due=s.recruits.due(s.state,n)
		var row=s.recruits.schedule[n]
		check(due==12*(maxi(row.year,row.get("birth",0)+17)-190)+row.season*3+2,"debut "+n)

func supply():
	fresh()
	var a=unit(c,road[0],1000,0)
	var b=unit(c,road[1],1000,0)
	var t=cart(c.p,1000)
	c.grain=s.Works.storage(c)
	f.advance(s)
	check(a.grain>0 and b.grain>0 and a.grain+b.grain==950,"one cart shares across hexes")
	check(not f.find(s,t.id),"empty retired")
	a.grain=0
	b.grain=0
	t=cart(c.p,2000)
	f.advance(s)
	check(a.grain==2*s.economy.ration(a,s) and b.grain==2*s.economy.ration(b,s) and a.grain+b.grain+c.grain==s.Works.storage(c)-100,"rescue then depot")
	fresh()
	t=cart(road[0],3000)
	var stock=c.grain
	f.advance(s)
	check(c.grain==stock+2850 and not f.find(s,t.id),"adjacent depot")
	fresh()
	t=cart(road[0],10000)
	var cap=s.Works.storage(c)
	c.grain=cap-500
	s.state.day=5
	s.recruits.refresh(s)
	f.advance(s)
	check(t.cargo[4]==8800 and c.grain==cap,"summer and cap")
	c.grain-=500
	f.advance(s)
	check(t.cargo[4]==7684 and c.grain==cap,"repeat")
	check(s.save_game("user://supply.sav") and s.load_game("user://supply.sav") and f.find(s,t.id).cargo[4]==7684,"residual reload")

func capture():
	fresh()
	var other=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var t=cart(road[0],3000)
	t.side=other.side
	t.dest=other.p
	t.recipient=55555
	t.left=13
	t.path=[c.p]
	var a=unit(c,t.node,499,100)
	var b=unit(other,t.node,500,500)
	s.peace.engage(s,c.side,other.side)
	f.intercept(s)
	check(t.side==other.side,"guarded")
	b.p=other.p
	b.pos=s.point(other.p)
	f.intercept(s)
	check(t.side==other.side,"too few")
	a.mix[0]=500
	a.men=500
	var stock=c.grain
	f.intercept(s)
	check(t.side==c.side and f.find(s,t.id)==t and t.p==a.p and t.cargo[4]==3000 and c.grain==stock,"capture in place")
	check(t.left==13 and t.path.is_empty() and not t.has("recipient") and t.dest==-1,"cancel old order")
	check(s.save_game("user://capture.sav") and s.load_game("user://capture.sav"),"captured reload")
	check(f.food_order(s,t.id,a.id) and s.armies[a.id].grain==450,"use captured stock")
	check(s.load_game("user://capture.sav") and f.redirect(s,t.id,c.p),"return")
	check(s.load_game("user://capture.sav") and f.destroy(s,t.id) and not f.find(s,t.id),"scuttle")

func siege():
	fresh()
	var other=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var p=road.filter(func(q):return s.land.owner.get(q,-1)==c.p)[0]
	var enemy=unit(other,p,18000,9000)
	var q=road.filter(func(x):return x!=p)[0]
	var a=unit(c,q,1000,900)
	var def=unit(c,c.p,1000,0)
	s.regent.stand(s,def,c)
	s.peace.engage(s,c.side,other.side)
	check(s.raid.start(s,enemy) and f.open(s,c,c.side) and s.raid.active(s,enemy),"raid open")
	var t=cart(q,2000)
	var stock=c.grain
	f.advance(s)
	check(c.grain>stock and def.grain>0,"raid receives supply")
	check(s.command(a,c.p,false,"入城"),"raid admits reinforcements")
	t=cart(q,3000)
	s.war.start(s,enemy,c)
	check(s.war.current(s,c)==enemy and not f.open(s,c,c.side),"siege closes")
	var reserve=s.war.stock(s,c)
	# The road is also adjacent to a friendly pass. Fill it to isolate the siege.
	for town in s.cities.values():
		if town.side==t.side and town.p!=c.p and f.in_reach(s,t,town.p):town.grain=s.Works.storage(town)
	f.advance(s)
	check(t.cargo[4]==2850 and s.war.stock(s,c)==reserve and f.supply_node(s,def)<0,"no crossing")
	check(not f.food_order(s,t.id,def.id),"explicit denial")
	s.run(.125,"player")
	check(a.p==q and a.path.is_empty() and not s.stationed(a),"stale order")
	s.war.clear(s,enemy)
	check(f.open(s,c,c.side) and s.command(a,c.p,false,"入城"),"relief")
	f.advance(s)
	check(c.grain>reserve and not f.find(s,t.id),"resume")

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	f=s.freight
	var args=OS.get_cmdline_user_args()
	var write=args.has("write")
	fixtures(write)
	if not write:
		calendar()
		supply()
		capture()
		siege()
		if args.size()>1:migration(args[1])
	print("MONTHLY ",checks," checks ",failures," failures")
	quit(int(failures>0))
