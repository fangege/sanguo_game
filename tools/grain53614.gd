extends SceneTree
# Optional argument is a read-only campaign path. No campaign data is embedded.
var failures=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func reconcile(e,l):
	var sheet=e.grain_statement(l)
	var total=0
	for i in 8:total+=sheet.values[i]
	check(total==sheet.values.back(),"components")
	return total

func verify_save(s,path):
	var raw=FileAccess.open(path,FileAccess.READ).get_var(false)
	s.reset(raw.player,raw.era,true,false)
	if not s.load_game(path):
		check(false,"read save")
		return
	var e=s.economy
	var books=e.accounts(s,s.player)
	var expected={}
	var net=0
	var all_net=0
	var stock=0
	for p in books:
		var c=s.cities[p]
		var l=books[p]
		if p in raw.cities:check(c.grain==raw.cities[p].grain,"inventory unchanged "+c.title)
		else:check(c.id in s.eras.WEST_PORTS and c.grain==int(e.rules.treasury.baseFood+e.rules.treasury.foodPerLevel*c.level),"new port "+c.title)
		var total=reconcile(e,l)
		if l.stage:continue
		all_net+=total
		check(l.decay==0 and total==l.food,"peacetime forecast "+c.title)
		print("CITY ",[c.title,c.grain,e.grain_statement(l).values,e.forecast(s,c).shortage])
		if c.type!="city":continue
		expected[p]=maxi(0,c.grain+total)
		stock+=c.grain
		net+=total
	var closed=e.close_books(s)
	for c in s.cities.values():e.collect(s,c,closed[c.p])
	s.feed_armies(closed)
	var actual=0
	for p in expected:
		var c=s.cities[p]
		check(c.grain==expected[p],"settled "+c.title)
		actual+=c.grain
	print("SETTLED ",[expected.size(),stock,net,actual,all_net])
	check(s.load_game(path),"reload original")
	s.daily()
	var next_stock=0
	for p in expected:next_stock+=s.cities[p].grain
	print("DAY ",s.state.day," stock ",next_stock," reports ",s.state.bulletins.filter(func(a):return a.day==s.state.day and "全国净收" in a.body))
	check(s.save_game("user://next53614.dat") and s.load_game("user://next53614.dat"),"save after daily")

func siege_cycle(s):
	s.reset("cao","190",true,false)
	var e=s.economy
	var w=s.war
	var c=s.cities[s.by_id.n7]
	c.side="dong"
	c.pop=187000
	c.guard=15895
	c.mix=[15895,0,0,0,0,0,0]
	w.update(c)
	s.state.court={}
	c.grain=s.Works.storage(c)
	var u=s.armies[s.spawn(c.p,["董卓"],15000,"dong","普通步兵",16200)]
	u.mix=[0,15000,0,0,0,0,0]
	s.regent.stand(s,u,c)
	var p=s.links[c.p].filter(func(q):return w.land_edge(s,q,c.p) and q not in s.cities)[0]
	var a=s.armies[s.spawn(p,["曹操"],15000,"cao","普通步兵",16200)]
	a.mix=[0,15000,0,0,0,0,0]
	var l=e.ledger(s,c)
	check(l.decay==0 and reconcile(e,l)==l.food,"unbesieged")
	var prior=c.grain+u.grain
	w.start(s,a,c)
	l=e.ledger(s,c)
	var burn=w.consumption(s,c)
	var rot=int((prior-burn-s.Works.safe_food(c))/4)
	check(rot>0 and l.stage and l.decay==rot and reconcile(e,l)==-burn-rot,"besieged")
	var books=e.close_books(s)
	s.feed_armies(books)
	check(w.stock(s,c)==prior,"no duplicate")
	w.tick(s)
	check(w.stock(s,c)==prior-burn-rot,"paid once")
	print("SIEGE ",[prior,burn,rot,w.stock(s,c)])
	w.clear(s,a)
	l=e.ledger(s,c)
	check(l.decay==0 and not l.stage and w.stock(s,c)==prior-burn-rot,"relief")
	var bags=u.grain
	books=e.close_books(s)
	s.feed_armies(books)
	check(bags==u.grain and c.grain+bags==prior-burn-rot+l.food,"no further decay")
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year,true,false)
		for town in s.cities.values():town.grain=s.Works.storage(town)
		var full=e.accounts(s)
		var overflow=0
		for row in full.values():
			check(row.decay==0 and row.food<=0,"full stock")
			reconcile(e,row)
			if row.spoilage:
				overflow+=1
				check(row.food==0 and row.spoilage==row.crop-row.army-row.mouths,"overflow")
		check(overflow>0,"overflow fixture")

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var args=OS.get_cmdline_user_args()
	if args:verify_save(s,args[0])
	siege_cycle(s)
	print("GRAIN ",checks," checks ",failures," errors")
	quit(int(failures>0))
