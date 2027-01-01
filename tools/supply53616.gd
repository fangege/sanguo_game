extends SceneTree
# No writes to the input campaign. All test saves use a separate user profile.
var s
var e
var f
var court
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func cart(c,grain,uid=-1,horse=0):
	c.grain=maxi(c.grain,grain)
	var id=f.dispatch(s,c.side,c.p,-1,[horse,0,0,0,grain],false,uid)
	check(id>0,"dispatch")
	return f.find(s,id)

func cargo():
	s.reset("wei","228",true)
	var c=s.cities[s.home()]
	var side=c.side
	e.funds[side]=90000
	c.grain=12000
	var t=cart(c,10000)
	f.advance(s)
	check(c.grain==11500 and not f.find(s,t.id),"parked manual grain returned")
	c.material[0]=100
	t=cart(c,1000,-1,100)
	var cap=s.Works.storage(c)
	c.grain=cap-200
	f.advance(s)
	check(t.cargo==[100,0,0,0,750] and c.grain==cap,"only grain, capacity")
	c.grain-=100
	f.advance(s)
	check(t.cargo[4]==612 and c.grain==cap,"next gap and rounding")
	check(s.save_game("user://residue.sav") and s.load_game("user://residue.sav"),"partial reload")
	t=f.find(s,t.id)
	c=s.cities[c.p]
	check(t.cargo[4]==612,"no loss on load")
	e.funds[side]=0
	f.advance(s)
	check(t.status=="欠费停运" and t.cargo[4]==581,"unpaid")
	t.cargo[4]=1
	f.advance(s)
	check(t.cargo==[100,0,0,0,0],"last grain does not erase horses")
	e.funds[side]=90000
	f.transfer(s,t.id,[100,0,0,0,0],false)
	var a=s.armies[s.spawn(c.p,[c.pool.pop_back()],1000,side,"普通步兵",800)]
	a.mix=[1000,0,0,0,0,0,0]
	var b=s.armies[s.spawn(c.p,[c.pool.pop_back()],1000,side,"普通步兵",20)]
	b.mix=a.mix.duplicate()
	t=cart(c,1000)
	c.grain=cap-100
	f.advance(s)
	check(c.grain==cap and b.grain==870 and a.grain==800 and not f.find(s,t.id),"city then lowest army")
	t=cart(c,2000,a.id)
	check(a.grain==900 and t.cargo[4]==1900 and t.recipient==a.id,"assigned immediate")
	for i in 12:f.tick(s)
	check(t.cargo[4]==1900,"no per-frame loss")
	a.grain-=200
	f.advance(s)
	check(t.cargo[4]==1605 and a.grain==900 and b.grain==870,"repeat assigned only")
	var road=s.links[c.p].filter(func(p):return s.legal(p) and p not in s.cities and f.route(s,side,c.p,p,false,true).size()==1)
	a.p=road[0]
	a.pos=s.point(a.p)
	a.grain=400
	f.advance(s)
	check(a.grain==900 and t.cargo[4]==1024 and t.node==a.p,"follow")
	f.hold(s,t.id)
	c.grain=cap # Isolate field sharing from the newly adjacent depot.
	a.grain=300
	f.advance(s)
	check(a.grain==900 and b.grain==900 and t.cargo[4]==342 and not t.has("recipient"),"unassigned field")
	a.grain=0
	f.advance(s)
	check(a.grain==324 and not f.find(s,t.id),"last delivery retires")
	t=cart(c,1000)
	# Choose an actual remote tile outside the new one-hex radius.
	for q in s.graph.get_point_ids():
		t.node=q
		t.p=q
		if not f.in_reach(s,t,a.p) and not f.in_reach(s,t,b.p) and q not in s.cities and s.cities.values().all(func(city):return city.side!=side or not f.in_reach(s,t,city.p)):break
	var old=a.grain
	for i in 2:f.advance(s)
	check(t.cargo[4]==902 and a.grain==old,"no remote grain")
	t.cargo[4]=1
	t.partial=true
	f.advance(s)
	check(not f.find(s,t.id),"empty retirement")
	check(f.loss(0)==0 and f.loss(1)==1 and f.loss(20)==1 and f.loss(21)==2,"loss rounding")

func offices():
	s.reset("shu","228",true)
	var c=s.cities[s.home()]
	for n in court.TALENTS:
		if not s.heroes.has(n):s.officer(n)
		var u=s.heroes[n]
		for k in ["politics","wit","lead","war","charm"]:u[k]=100
		var posts={"丞相":n}
		var r=court.rate(s,"shu",posts)
		var base=e.raw_ledger(s,c,court.rate(s,"shu",{}))
		var l=e.raw_ledger(s,c,r)
		match n:
			"诸葛亮":check(is_equal_approx(r.crop,.22) and is_equal_approx(r.freight,.30),"logistics")
			"司马懿":check(is_equal_approx(r.civil,.26) and l.pay==roundi(base.pay*.9),"strategy")
			"荀彧":check(is_equal_approx(r.civil,.24) and is_equal_approx(r.birth,.2),"recruit")
			"张昭":check(l.coin>roundi(base.coin*1.16),"commercial revenue")
			"蒋琬":check(is_equal_approx(r.crop,.17) and is_equal_approx(r.birth,.15),"recovery")
			"陈群":check(court.pay(s,n,"",posts)==800 and court.pay(s,"甲","",posts)==32,"payroll")
		check(court.effect("丞相",100,n).contains(court.TALENTS[n]),"trait")
		u.injury=1
		var paused=court.rate(s,"shu",posts)
		check(paused.civil+paused.crop+paused.birth+paused.commerce+paused.military+paused.freight==0. and court.pay(s,n,"",posts)==1000,"injury")
		u.injury=0
	for k in ["politics","wit","lead","war","charm"]:s.heroes["法正"][k]=100
	for role in court.JOBS:
		var previous=0.
		for p in [60,70,80,90,100,101,110,120,125,140,200]:
			var n="法正"
			for k in ["politics","wit","lead","war","charm"]:s.heroes[n][k]=p
			var posts={}
			posts[role]=n
			var score=court.strength(s,n,role)
			var r=court.rate(s,"shu",posts)
			var main={"丞相":r.civil,"太尉":r.military,"司空":r.build,"司徒":r.birth}[role]
			check(main>previous and main<1. and is_equal_approx(main*100.,absf(court.headline(role,score,n))),role+" "+str(p))
			previous=main
	for entry in [[60,2,1],[70,4,3],[80,7,5],[90,11,8],[100,16,12],[110,22,17],[120,30,23]]:
		var values=court.policy(entry[0],"")
		check(is_equal_approx(values[0],entry[1]) and is_equal_approx(values[1],entry[2]),"curve "+str(entry))
	court.commit(s,"shu",{"丞相":"诸葛亮"})
	check(f.fee([0,0,0,0,30000],false,court.rebate(s,"shu"))==49,"freight discount")
	e.funds.shu=100000
	var t=cart(c,2000)
	f.advance(s)
	check(t.last_fee==10,"actual transport discount")
	check(s.save_game("user://court16.sav") and s.load_game("user://court16.sav") and court.rebate(s,"shu")==.3,"court reload")

func payroll():
	s.reset("wei","228",true)
	var name="陈群"
	var side="wei"
	var local=court.governors(s,side)
	var before=s.recruits.balance(s,side).salary
	var extra=court.extra(s,"丞相",name,"",local,side)
	check(court.appoint(s,side,"丞相",name),"appoint Chen")
	check(s.recruits.balance(s,side).salary==before+extra,"all wages forecast")
	var other=s.cities[s.home()].pool.front()
	var diff=court.extra(s,"丞相",other,name,local,side)
	check(court.appoint(s,side,"丞相",other),"replace Chen")
	check(s.recruits.balance(s,side).salary==before+extra+diff,"undo discount")
	s.reset("shu","228",true)
	var adviser="诸葛亮"
	court.commit(s,"shu",{"丞相":adviser})
	s.heroes[adviser].injury=1
	check(court.rebate(s,"shu")==0.,"injured rebate")
	s.heroes[adviser].injury=0
	court.revoke(s,adviser)
	check(court.rebate(s,"shu")==0.,"removed rebate")

func player_save(path):
	var old=FileAccess.open(path,FileAccess.READ).get_var(false)
	for n in ["张松","法正","蒋琬","黄权"]:
		check(s.load_game(path) and old.day==s.state.day,"old campaign")
		if not n in court.available(s,s.player):continue
		check(court.appoint(s,s.player,"丞相",n),"appoint "+n)
		var rate=court.rate(s,s.player)
		var books=e.accounts(s,s.player)
		var food=0
		for p in books:food+=books[p].food
		print("MINISTER ",n," ",court.strength(s,n,"丞相")," ",rate.civil," ",rate.crop," ",e.governor_net(s,s.player,books)," ",food)
		s.daily()
		check(s.state.day==old.day+1 and s.save_game("user://next16.sav") and s.load_game("user://next16.sav"),"next day")
	check(FileAccess.open(path,FileAccess.READ).get_var(false).day==old.day,"input intact")

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	e=s.economy
	f=s.freight
	court=e.court
	cargo()
	offices()
	payroll()
	var args=OS.get_cmdline_user_args()
	if args:player_save(args[0])
	print("SUPPLY AND COURT ",checks," checks ",failures," failures")
	quit(int(failures>0))
