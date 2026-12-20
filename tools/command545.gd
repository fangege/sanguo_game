extends SceneTree
const Board=preload("res://game/hex/board.gd")
const March=preload("res://game/march.gd")

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var e=s.economy
	var c=s.cities[s.home()]
	var hero=s.heroes[c.gov]
	var prev=-1.
	for wit in range(101):
		hero.wit=wit
		var b=e.raw_ledger(s,c).bonus
		assert(is_equal_approx(b,wit*wit/20000.) and b>prev)
		prev=b
	var rich=e.raw_ledger(s,c)
	hero.injury=2
	var plain=e.raw_ledger(s,c)
	assert(absi(rich.coin-roundi(plain.coin*1.5))<=1 and absi(rich.crop-roundi(plain.crop*1.5))<=1)
	c.focus="征兵"
	assert(e.outlook(s,c,rich).rate==2*roundi(c.pop*.0005*1.5))
	assert(e.raw_ledger(s,c).bonus==0.)
	hero.injury=0
	assert(e.governor_bonus(150)==.5)
	var a=s.armies[0].duplicate(true)
	var pace=March.new()
	var next=s.graph.get_point_connections(a.p)[0]
	var times=[]
	var speeds=[]
	for k in [4,5,0,1,2,3,6]:
		a.mix=s.corps.ZERO.duplicate()
		a.mix[k]=a.men
		assert(s.march_score(a)==[60,60,60,60,100,90,40][k])
		speeds.append(s.speed(a))
		times.append(pace.forecast(s,a,[next]).ticks)
	assert(times[0]<=times[1] and times[1]<times[2] and times[2]<times[6])
	a.mix=[0,0,0,0,a.men-1,0,1]
	assert(s.march_score(a)==40)
	a.mix=[0,0,0,0,a.men-1,1,0]
	assert(s.march_score(a)==90)
	print("march ",times," ",speeds)
	var cao=s.heroes["曹操"]
	cao.lead=99
	assert(s.corps.command_types(s,"曹操").size()==7)
	for lead in [49,69,79,84,89,94,95]:
		cao.lead=lead
		assert(s.corps.command_types(s,"曹操").size()==[49,69,79,84,89,94,95].find(lead)+1)
	cao.lead=99
	var spec=s.encounter.build(s,1)
	var b=Board.new(spec)
	var h=b.units[15]
	var u=b.units[0]
	var v=b.units[8]
	print("officer ",h.title,h.war,h.types)
	assert(h.types.has(0) and not h.types.has(6))
	h.war=100
	v.p=u.p+Vector2i.RIGHT
	b.army.count[v.id]=10000
	var before=b.damage(u,v)
	assert(b.move(h,u.p) and b.command_bonus(u)==100)
	var after=b.damage(u,v)
	assert(absi(after-2*before)<=1)
	assert(b.preview(u,v.p)[1]==after)
	h.types=[]
	assert(b.damage(u,v)==before and b.command_bonus(u)==0)
	h.types=[0]
	h.p=b.at(1,2)
	assert(b.command_bonus(u)==0)
	h.s=1
	h.p=u.p
	assert(b.command_bonus(u)==0)
	b=Board.new(s.encounter.build(s,3))
	var cat=b.units[6]
	cat.p=b.city+Vector2i(-2,0)
	b.forts[b.city]=9999
	var base=b.preview(cat,b.city)[1]
	var advisor=b.units[17]
	advisor.war=100
	advisor.p=cat.p
	assert(b.preview(cat,b.city)[1]==2*base)
	print("attack ",before," -> ",after," siege ",base," -> ",2*base)
	var ai=Board.new(spec)
	ai.units[7].p=ai.units[0].p+Vector2i.RIGHT
	ai.brain.step(ai)
	print("move ",ai.note,ai.units[15].p)
	var joined=ai.occupant(ai.units[15].p)
	assert(joined>=0 and ai.command_bonus(ai.units[joined])==ai.units[15].war)
	for year in ["190","196","228"]:
		s.reset("",year,true)
		var counts=[0,0,0,0,0,0,0,0]
		for n in s.heroes:
			var types=s.corps.command_types(s,n)
			assert(types.size()>=1 and types.size()<=7)
			assert(s.heroes[n].lead>=70 or types.size()<=2)
			counts[types.size()]+=1
		print(year," eligible ",counts)
	print("PASS command545")
	quit()
