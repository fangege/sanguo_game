extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
var failures=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():run.call_deferred()

func take(s,side):
	for c in s.cities.values():
		if c.side!=side:continue
		for n in c.pool:
			if s.ruler(n):continue
			c.pool.erase(n)
			s.economy.appoint(s,c)
			return n
	return ""

func capture(s,c,side):
	var n=take(s,side)
	s.heroes[n].loyal=92
	seed_roll(s,15,20)
	s.casualties([n],true,true,side,c.side,c.p,{})
	check(n in c.captives and s.heroes[n].captured_from==side,"capture "+n)
	return n

func seed_roll(s,low,high):
	for k in 2000:
		s.rng.seed=k
		if s.rng.randi_range(0,99) in range(low,high):
			s.rng.seed=k
			return

func fees(s):
	s.reset("wei","228")
	var c=s.cities[s.home()]
	var e=s.economy
	var side=s.player
	e.funds[side]=9000
	var a=take(s,"shu")
	var b=take(s,"wu")
	var base=s.recruits.balance(s,side)
	var other=s.recruits.balance(s,"shu")
	var before=e.ledger(s,c)
	for n in [a,b]:
		s.heroes[n].loyal=90
		seed_roll(s,15,20)
		s.casualties([n],true,true,"shu" if n==a else "wu",side,c.p,{})
	var book=s.recruits.balance(s,side)
	check(e.captive_cost()==20 and book.custody==40,"half pay")
	check(book.salary==base.salary and book.count==base.count and book.net==base.net-40,"not staff")
	check(e.ledger(s,c).gold==before.gold-40 and book.food==base.food,"city ledger")
	check(s.recruits.balance(s,"shu").net==other.net,"only captor pays")
	check(e.funds[side]==9000 and "关押−40" in s.recruits.describe(s),"read only")
	for i in 3:
		var cash=e.funds[side]
		var due=s.recruits.balance(s,side).net
		e.close_books(s)
		check(e.funds[side]==cash+due and due==base.net-40,"one settlement")
	e.funds[side]=500000
	var full=s.recruits.balance(s,side).net
	check(s.manage(c,"释放",b) and s.recruits.balance(s,side).net==full+20,"release full treasury")
	seed_roll(s,90,100)
	check(s.manage(c,"劝降",a) and e.ledger(s,c).custody==20 and s.heroes[a].has("appeal_day"),"refused")
	s.state.day+=1
	seed_roll(s,0,10)
	check(s.manage(c,"劝降",a) and a in c.pool and not s.heroes[a].has("captured_from"),"persuasion")
	check(e.ledger(s,c).custody==0 and e.ledger(s,c).salary==before.salary+40,"normal salary only")
	var dead=capture(s,c,"shu")
	check(s.manage(c,"斩首",dead) and e.ledger(s,c).custody==0 and dead in s.state.fallen,"execution")
	var n=capture(s,c,"wu")
	c.guard=0
	c.mix=s.corps.ZERO.duplicate()
	c.gov=""
	var enemy=s.armies[s.spawn(s.links[c.p][0],[take(s,"shu")],100,"shu","普通步兵",2000)]
	s.encounter.settlement.siege(s,enemy,c)
	check(c.side=="shu" and n in c.captives and e.ledger(s,c).custody>=20,"third party takeover")
	check(a not in s.event.get("rescued",[]) and dead not in c.pool,"no return after surrender or death")
	check(s.recruits.balance(s,"wei").custody==0,"previous captor no charge")

func retake(s):
	s.reset("wei","228")
	var c=s.cities.values().filter(func(t):return t.side==s.player and t.type=="city" and t.p!=s.home() and not s.my_units(t.p))[0]
	var other=s.cities[s.home()]
	other.pool.append_array(c.pool)
	var n=take(s,"wei")
	c.pool=[n]
	c.gov=n
	c.guard=0
	c.mix=s.corps.ZERO.duplicate()
	s.heroes[n].loyal=90
	var enemy=s.armies[s.spawn(s.links[c.p][0],[take(s,"shu")],500,"shu","普通步兵",2000)]
	var rescuer=capture(s,c,"shu")
	seed_roll(s,15,20)
	s.encounter.settlement.siege(s,enemy,c)
	check(c.side=="shu" and n in c.captives and n not in c.pool,"city lost")
	check(rescuer in c.pool and rescuer not in c.captives and rescuer in s.event.get("rescued",[]),"AI rescue")
	s.event={}
	var second=capture(s,c,"wei")
	s.heroes[second].injury=2
	s.heroes[second].appeal_day=s.state.day
	var third=capture(s,c,"wu")
	var different=s.cities.values().filter(func(t):return t.side=="shu" and t.p!=c.p)[0]
	var remote=capture(s,different,"wei")
	var path="user://captives5192_%d.test"%OS.get_process_id()
	check(s.save_game(path) and s.load_game(path),"save during captivity")
	c=s.cities[c.p]
	check(c.captives.has(n) and not c.pool.has(n),"no premature rescue")
	var a=s.armies[0]
	c.guard=50
	c.mix=[50,0,0,0,0,0,0]
	a.p=s.links[c.p][0]
	a.pos=s.point(a.p)
	s.contact(a,c.p,-1,true)
	s.event.chance=100
	check(s.resolve() and s.event.win and c.side==s.player,"player retakes city")
	check(c.pool.count(n)==1 and c.pool.count(second)==1 and not c.captives.has(n),"both rejoin")
	check(s.heroes[n].status=="在役" and s.heroes[n].loyal==90,"loyalty")
	check(s.heroes[second].status=="负伤" and s.heroes[second].injury==2,"preserve injury")
	check(not s.heroes[second].has("appeal_day") and not s.heroes[second].has("captured_from"),"clear flags")
	check(third in c.captives and third not in c.pool and remote in s.cities[different.p].captives,"scope")
	check(s.event.get("rescued",[]).size()==2 and n in s.event.note and second in s.event.note,"report")
	check(s.free_compatriots(c).is_empty() and c.pool.count(n)==1,"repeat safe")
	check(s.economy.ledger(s,c).custody==20*c.captives.size() and s.economy.ledger(s,c).salary>=80,"payroll")
	s.event={}
	check(s.save_game(path) and s.load_game(path) and s.cities[c.p].pool.count(n)==1,"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("retaken ",c.title," recovered ",n," ",second)

func run():
	var s=Campaign.new()
	fees(s)
	retake(s)
	if "--previous" in OS.get_cmdline_user_args():
		s.reset("wei","228")
		check(s.load_game("user://prior_captives5192.test"),"old save")
		var c=s.cities[s.home()]
		check(c.captives.is_empty() and s.economy.ledger(s,c).custody==0 and s.state.bulletins.any(func(row):return "解救俘将" in row.body),"migration")
	print("captives checks=",checks," failures=",failures)
	quit(int(failures>0))
