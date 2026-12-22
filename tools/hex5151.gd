extends SceneTree
# Run against the shipped pack using Godot 4.8. No campaign state or user files are changed.
var checks=0
var errors=0
var spec
var board

func check(ok,what):
	checks+=1
	if not ok:
		errors+=1
		push_error(what)

func field(w=90):
	var b=board.new(spec)
	b.romance=50
	for p in b.land:b.land[p]="平原"
	b.arts.rng.seed=45
	for id in [18,19,20]:b.units[id].wit=60
	b.units[15].wit=w
	b.units[15].plans=b.arts.RANGE.keys()
	b.units[15].p=b.at(3,4)
	b.units[7].p=b.at(6,4)
	for i in 6:b.units[8+i].p=b.units[7].p+b.DIR[i]
	return b

func growth():
	var b=field()
	var a=b.arts
	var u=b.units[15]
	for degree in [0,25,50,75,100]:
		b.romance=degree
		var previous=0.
		for wit in range(60,101):
			u.wit=wit
			check(a.power(b,u)>=previous,"decreasing power")
			previous=a.power(b,u)
	for pair in [[70,.70],[75,.775],[80,.85],[85,.925],[90,1.],[93,1.12],[95,1.2],[100,1.2]]:
		b.romance=50
		u.wit=pair[0]
		check(is_equal_approx(a.power(b,u),pair[1]),"anchor")
	for stats in [[65,1,1],[70,1,1],[79,1,1],[80,3,2],[89,3,2],[90,5,2],[94,5,2],[95,7,3],[100,7,3]]:
		for name in a.RANGE:
			var v=field(stats[0])
			var h=v.units[15]
			var p=v.units[7].p
			h.skill=name
			if name=="东风":p=h.p
			if name=="救治":
				h.hp=40
				p=h.p
			if name=="雷击":v.units[18].p=p
			var rng_before=v.arts.rng.state
			var r=v.arts.forecast(v,h,p)
			var count=stats[1] if name in a.AREA else 1
			check(r.tiles.size()==count and r.duration==stats[2],"shape and time "+name)
			check(r.odds==0 and not h.used and rng_before==v.arts.rng.state,"pure preview")
			if name in ["火攻","水淹","迷阵"]:check(r.rows.size()==count,"coverage")
			check(v.arts.summary(r)!="" and v.arts.detail(v,h,name)!="","display")
			var before=v.army.count.duplicate()
			check(v.attack(h,p) and h.done and name in h.used,"commit")
			h.done=false
			check(not v.attack(h,p),"single use")
			for hit in r.rows:
				if hit.id<14:check(v.army.count[hit.id]==before[hit.id]-hit.amount,"soldiers")
				else:check(v.units[hit.id].hp==(40 if name=="救治" else 100)-hit.amount,"hero")
				if hit.effect:check(v.units[hit.id].effects[name].left==stats[2],"status duration")
			for i in stats[2]:
				if name=="火攻":check(v.arts.fires[p].left==stats[2]-i,"fire time")
				if name=="东风":check(v.arts.wind[0]==stats[2]-i,"wind time")
				v.arts.tick(v,0 if name=="东风" else 1)
			check(not v.arts.fires and not v.arts.wind[0] and v.units[7].effects.is_empty(),"expiry "+name)
	b=field(70)
	u=b.units[15]
	u.skill="救治"
	b.units[16].p=u.p+b.DIR[0]
	b.units[16].hp=30
	check(not b.attack(u,u.p) and not u.used,"out of area heal")
	u.wit=80
	check(b.attack(u,u.p) and b.units[16].hp>30,"in area heal")
	b=field(95)
	u=b.units[15]
	u.skill="火攻"
	var center=b.units[7].p
	b.forts[b.units[8].p]=80
	b.land[b.units[9].p]="山峰"
	b.land[b.units[10].p]="浅河"
	b.units[18].wit=100
	var hot=b.arts.forecast(b,u,center)
	var half=b.arts.forecast(b,u,center,true)
	check(hot.tiles.size()==4 and hot.odds==37.5 and half.duration==hot.duration and half.loss<hot.loss,"blocked area")
	check(not b.attack(u,b.units[8].p) and not u.used,"protected fort")
	check(b.attack(u,center) and b.arts.last.loss==(half.loss if b.arts.last.blocked else hot.loss),"counter result")
	check(b.army.count[8]==b.army.initial[8] and b.forts[b.units[8].p]==80,"garrison")

func planning():
	for row in [[300,10,7,7],[400,7,7,10]]:
		for tier in 3:
			var b=field()
			b.spec.difficulty=tier
			for id in b.units.keys():
				if id not in [3,7,10]:b.units.erase(id)
			for id in 14:
				if not b.units.has(id):b.army.count[id]=0
			b.units[3].p=b.at(5,4)
			b.units[7].p=b.at(6,4)
			b.units[10].p=b.at(7,4)
			b.army.count[7]=row[0]
			var before=b.army.count.duplicate()
			b.brain.step(b)
			var expected=row[1+tier]
			check(b.army.count[expected]<before[expected],"target choice "+str(row)+" tier "+str(tier))
	var b=field()
	for raw in [0,1,2,3,99,-1,"bad"]:
		b.spec.difficulty=raw
		check(b.brain.level(b)==(mini(2,raw) if raw is int and raw in [0,1,2,3] else 1),"tier fallback")
	b.units[18].wit=100
	var u=b.units[15]
	u.plans=["火攻"]
	b.units[16].plans=["东风"]
	b.units[17].plans=[]
	b.units[16].p=b.at(2,3)
	for v in b.units.values():
		if v.k<7 and v.s==0:v.done=true
	var orders=b.brain.attacks(b,1)
	check(b.brain.choose(b,orders,1).skill=="东风","wind precedes allied fire")
	var before=var_to_bytes([b.units,b.army.count,b.forts,b.arts.wind,b.arts.rng.state,b.trace,b.phase])
	var pick=b.brain.choose(b,b.brain.attacks(b,2),2)
	check(before==var_to_bytes([b.units,b.army.count,b.forts,b.arts.wind,b.arts.rng.state,b.trace,b.phase]),"simulation isolated")
	b.arts.rng.seed=991
	check(pick==b.brain.choose(b,b.brain.attacks(b,2),2),"no RNG peek")

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	board=load("res://game/hex/board.gd")
	spec=s.encounter.build(s,1)
	growth()
	planning()
	for tier in 3:
		for t in [1,2,3,4]:
			var req=s.encounter.build(s,t)
			req.difficulty=tier
			var b=board.new(req)
			b.arts.rng.seed=72
			var start=Time.get_ticks_usec()
			var n=0
			while b.winner<0 and n<1450:
				b.brain.step(b)
				n+=1
			check(b.winner>=0 and not b.result().is_empty(),"AI completion")
			print("tier=",tier," trial=",t," rounds=",b.turn," steps=",n," avg_us=",(Time.get_ticks_usec()-start)/n)
	print("Hex checks=",checks," failures=",errors)
	quit(1 if errors else 0)
