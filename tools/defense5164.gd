extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const Board=preload("res://game/hex/board.gd")
var s=Campaign.new()
var c
var a
var teams
var aid
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func scenario(home):
	s.reset("cao","190")
	s.rng.seed=5164
	c=s.cities[s.home()]
	teams=[s.armies[0],s.armies[1]]
	for t in teams:
		t.p=c.p
		t.pos=s.point(c.p)
		t.station=c.p
		s.stop(t)
	var around=s.links[c.p].filter(func(p):return s.legal(p) and not p in s.cities and not s.edge(c.p,p) in s.crossings)
	for n in ["董卓","吕布","华雄","许褚","荀彧","郭嘉","典韦"]:s.officer(n)
	a=s.armies[s.spawn(around[0],["董卓","吕布","华雄"],8000,"dong","普通步兵",100000)]
	aid=s.armies[s.spawn(around[1],["许褚"],900,"cao","普通步兵",2000)]
	if not home:s.player="dong"
	check(s.muster.strength_at(s,c)==9967,"opening guard and two squads")
	check(s.enemy(c.p)<0,"posted formations avoid interception")

func offer(home):
	if home:check(s.regent.offer(s,a,c.p),"defensive encounter")
	else:s.contact(a,c.p,-1,true)
	var e=s.event
	check(e.kind=="提示" and (e.own if home else e.other)==9967,"combined main")
	s.muster.scan(s,e)
	check(e.aids.all(func(r):return r.town or not r.key in [0,1]),"no duplicate")
	for r in e.aids:r.on=not r.town and r.key==aid.id
	var req=s.encounter.build(s)
	var side=int(not home)
	var ns=req.names[side]
	check(ns==["曹操","夏侯惇","夏侯渊","陈宫"],"three posted officers and governor")
	var b=Board.new(req)
	check(req.siege and req.defending==home and b.army.total(side)==10867,"defense includes selected relief")
	check(b.units[21].title=="陈宫" and b.units[21].s==side and b.units[21].p==b.city,"governor at keep")
	check(b.units.values().filter(func(u):return u.k==7).size()==7 and not b.units.values().any(func(u):return u.title=="许褚"),"three attackers, four defenders, no relief hero")
	check(b.units[18].title==req.names[1][0],"no fourth-slot collision")
	return b

func reserve_cases():
	scenario(true)
	c.pool.append_array(["荀彧","典韦","郭嘉"])
	c.leaders=[c.gov,"典韦","荀彧"]
	teams[1].erase("station")
	var post=s.muster.defense(s,c)
	check(post.roster==["曹操","夏侯惇","典韦","陈宫"],"fill vacancy from designated guards")
	teams[0].erase("station")
	post=s.muster.defense(s,c)
	check(post.roster.size()==4 and post.roster.count(c.gov)==1 and post.roster[0]=="典韦","three guards, governor deduped")
	s.heroes[c.gov].injury=1
	post=s.muster.defense(s,c)
	check(post.roster.size()==3 and c.gov not in post.roster,"injured governor")
	c.gov=""
	check(s.muster.defense(s,c).roster.size()==3,"no governor no extra slot")
	check(s.economy.defenders(s,c).size()<=3,"ordinary relief unchanged")
	for town in s.cities.values():
		if town.type!="city":check(is_same(s.muster.defense(s,town),town),"ports and gates unchanged")

func narrative(home,fall):
	scenario(home)
	var b=offer(home)
	var side=int(not home)
	if fall:
		var before=b.morale(side)
		for u in b.units.values():
			if u.s==side and u.k==7 and u.id!=21:b.units.erase(u.id)
		b.check_rout(side)
		check(not b.unled(side) and b.morale(side)==b.units[21].spirit and before!=b.morale(side),"governor still leads")
		b.units.erase(21)
		b.check_rout(side)
		check(b.winner<0 and b.morale(side)==Vector2i.ZERO,"wall still required")
		b.forts[b.city]=0
		b.check_rout(side)
		check(b.winner==1-side and b.surrendered,"capture at breach")
	else:
		for i in 7:
			var id=7*side+i
			if b.army.count[id]:b.hurt(id,int(b.army.count[id]*.3))
		b.lose(1-side,"撤围")
	var answer=b.result()
	var survivors=answer.survivors[-1-side]
	check(s.encounter.accept(s,answer,"hex"),"valid settlement")
	check(not s.encounter.accept(s,answer,"hex"),"single settlement")
	if fall:
		check(c.side=="dong" and not 0 in s.armies and not 1 in s.armies,"defeated teams removed")
		check(s.event.surrender.total==10867,"captured once")
	else:
		var result=c.mix.duplicate()
		for t in teams:
			check(s.stationed(t) and t.men==s.corps.total(t.mix),"stationed survivors")
			result=s.corps.add(result,t.mix)
		check(result==survivors and c.guard==s.corps.total(c.mix),"exact branch conservation")
		check(aid.men==s.corps.total(answer.survivors[0]),"separate relief losses")
		check(c.gov=="陈宫" and c.pool==["陈宫"],"rosters restored")
	print("home=",home," fall=",fall," main=",s.corps.total(survivors)," relief=",aid.men)

func _initialize():
	reserve_cases()
	for home in [true,false]:
		for fall in [false,true]:narrative(home,fall)
		scenario(home)
		offer(home)
		check(s.encounter.resolve_auto(s),"automatic battle")
	scenario(true)
	c.guard=0
	c.mix=s.corps.ZERO.duplicate()
	s.armies.erase(aid.id)
	a.objective=c.p
	a.path=[c.p]
	s.regent.move(s,a,.1)
	check(a.get("block",-1)==c.p and not s.event,"AI besieges stationed force without separate field battle")
	s.war.launch(s,a)
	check(not s.event and a.has("block"),"minimum duration")
	a.elapsed=a.need
	s.war.launch(s,a)
	check(s.event.get("own",0)==7000,"no garrison but two stationed forces")
	print("Defense checks=",checks," failures=",failures)
	quit(1 if failures else 0)
