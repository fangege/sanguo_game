extends SceneTree
# Run on 5.26.5 first, then on 5.26.6, with a shared test-only user directory.
var failures=0
var count=0
func _initialize():run.call_deferred()
func check(test,name):
	count+=1
	if not test:
		failures+=1
		print("FAIL ",name)
func run():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var f=s.freight
	var h=s.home()
	var dp=-1
	var old_path="user://convoy-5265.sav"
	var new_path="user://convoy-5266.sav"
	for c in s.cities.values():
		if c.title=="广陵":dp=c.p
	if s.Works.storage(s.cities[h])==40000:
		s.cities[h].material[0]=1000
		s.cities[dp].material[0]=0
		s.economy.funds[s.player]=20000
		var uid=f.dispatch(s,s.player,h,dp,[100,0,0,0,0])
		f.advance(s)
		s.cities[h].grain=39000
		check(uid==1 and s.save_game(old_path),"old fixture")
		print("5.26.5 fixture ",uid)
		quit(1 if failures else 0)
		return
	check(s.load_game(old_path),"load legacy transit")
	check(s.cities[h].grain==39000 and s.Works.storage(s.cities[h])==56000,"preserve stock after expansion")
	var t=f.find(s,1)
	if not t:
		print("FAIL missing convoy")
		quit(1)
		return
	check(t.age==1 and t.paid==13 and f.ap(t)==60,"old values")
	check(f.order(s,1,dp),"give live order")
	s.play_step(.125,"player")
	check(t.progress==1 and t.charged,"partial edge")
	var snap=t.duplicate(true)
	check(s.save_game(new_path) and s.load_game(new_path),"read mid edge")
	t=f.find(s,1)
	check(t==snap and f.ap(t)==60,"same partial edge")
	var fees=t.paid
	var turns=0
	while f.find(s,1) and turns<10:
		var plan=f.leg(t.node,t.path)
		for frame in 240:
			if not f.marching(s):break
			s.play_step(.125,"player")
		check(t.node==plan[0],"predicted endpoint")
		var node=t.node
		var gold=s.economy.funds[s.player]
		f.advance(s)
		check(s.economy.funds[s.player]==gold and t.node==node,"no duplicate move or charge")
		if not turns:check(t.paid==fees,"no payment on reload")
		turns+=1
	print("MIXED turns=",turns+1," cost=",t.paid)
	check(t.paid==40 and turns==3 and s.cities[dp].material[0]==100,"delivery")
	check(not f.find(s,1) and s.cities[h].material[0]==900,"single debit")
	check(not f.redirect(s,1,h) and not f.hold(s,1),"expired ID")
	var id=f.dispatch(s,s.player,h,-1,[100,0,0,0,0])
	t=f.find(s,id)
	check(t and f.order(s,id,dp),"setup")
	s.economy.funds[s.player]=0
	s.play_step(.125,"player")
	check(t.status=="欠费停运" and t.p==h and not f.marching(s),"no infinite turn")
	f.advance(s)
	check(t.paid==0 and t.p==h,"no funds")
	s.economy.funds[s.player]=100
	f.advance(s)
	check(t.paid==13 and t.p!=h,"recovery")
	print("TRANSIT ",count," failed=",failures)
	quit(1 if failures else 0)
