extends RefCounted
# One instance per battle. Forecasts are pure; only a committed order draws a counter roll.
const RANGE={"火攻":4,"水淹":4,"雷击":5,"东风":0,"离间":4,"瘟疫":4,"迷阵":4,"救治":3}
const BOOK={
	"诸葛亮":["东风","迷阵"],"司马懿":["迷阵","离间"],"周瑜":["火攻","东风"],
	"庞统":["火攻","离间"],"郭嘉":["离间","迷阵"],"贾诩":["离间","瘟疫"],
	"陆逊":["火攻","迷阵"],"徐庶":["水淹","迷阵"],"张角":["雷击","瘟疫"],
	"华佗":["救治"],"关羽":["水淹"],"曹操":["离间"],"李儒":["瘟疫","离间"]}
const HELP={"火攻":"七格焚军，林地更强，燃烧 2 轮","水淹":"七格减兵减速，近水加倍，可灭火",
	"雷击":"重创一格兵将，可攻击落单武将","东风":"右键友军，全军行动 +2、火攻增强 2 轮",
	"离间":"削弱攻防，停用同格激励 3 轮","瘟疫":"持续 3 轮，可传染相邻敌军",
	"迷阵":"七格减行动和射程 2 轮","救治":"七格恢复兵力与生命，解除瘟疫"}
const COLORS={"火攻":"ff893f","水淹":"48ceff","雷击":"b7aaff","东风":"83ffe7","离间":"fb88e5","瘟疫":"c6ed55","迷阵":"b1d5ff","救治":"72ffa9"}
var rng=RandomNumberGenerator.new()
var last={}
var wind=[0,0]
var fires={}

func _init():
	rng.randomize()

func learn(u,wit):
	u.wit=clampi(wit,0,100)
	if u.title in BOOK:
		u.plans=BOOK[u.title].duplicate()
	elif u.wit>=70:
		var pool=["火攻","水淹","迷阵","离间","救治","瘟疫"]
		var n=u.title.hash()%pool.size()
		u.plans.append(pool[n])
		if u.wit>=85:u.plans.append(pool[(n+2)%pool.size()])

func counter(b,u):
	if u.skill in ["东风","救治"]:return null
	var best=null
	for v in b.units.values():
		if v.s==u.s or v.k!=7 or v.hp<=0 or v.wit<80:continue
		if best==null or v.wit>best.wit:best=v
	return best

func chance(u,v):
	return clampf(30.+1.5*(v.wit-u.wit),5.,80.) if v!=null else 0.

func reach(b,u):
	return RANGE[u.skill]+(1 if b.romance>=75 and u.skill!="东风" else 0)

func power(b,u):
	var w=u.wit
	var base=maxf(.4,1.+(w-80)*(.03 if w>90 else .02)-(.1 if w>90 else 0.))
	var gain=[0.,.15,.35,.6,1.][int(b.romance/25.)]
	return base*(1.+gain*pow(w*.01,3.))/2.025

func cells(b,u,p):
	var out=[p]
	if u.skill in ["火攻","水淹","迷阵","救治"]:
		for d in b.DIR:
			if p+d in b.land and b.land[p+d]!="山峰":out.append(p+d)
	return out

func target(b,u,p):
	if not b.active(u) or u.k!=7 or u.skill not in u.plans or u.skill in u.used:return false
	if p not in b.land or b.land[p]=="山峰":return false
	if u.skill=="东风":
		return wind[u.s]==0 and (p==u.p or b.hostile(p,1-u.s))
	if b.dist(u.p,p)>reach(b,u):return false
	if u.skill=="救治":
		if not b.hostile(p,1-u.s):return false
		for v in b.units.values():
			if v.s!=u.s or b.dist(p,v.p)>1:continue
			if v.k<7 and (b.army.count[v.id]<b.army.initial[v.id] or "瘟疫" in v.effects):return true
			if v.k==7 and v.hp<100:return true
		return false
	if b.protected_site(p,u.s):return false
	if u.skill=="火攻" and b.land[p]=="浅河":return false
	if u.skill=="水淹" and p in fires:return true
	if u.skill=="雷击":return b.hostile(p,u.s)
	var id=b.occupant(p)
	return id>=0 and b.units[id].s!=u.s

func near_water(b,p):
	for d in [Vector2i.ZERO]+b.DIR:
		if b.land.get(p+d,"") in ["浅河","桥梁"]:return true
	return false

func forecast(b,u,p,blocked=false):
	if not target(b,u,p):return {}
	var name=u.skill
	var scale=.5 if blocked else 1.
	var factor=power(b,u)*scale
	var tiles=cells(b,u,p)
	var wet=name=="水淹" and near_water(b,p)
	var r={name=name,tiles=tiles,rows=[],loss=0,hp=0,value=0.,burn={},blocked=blocked,
		power=factor,source=u.title,reader=counter(b,u),side=u.s,at=p}
	r.odds=chance(u,r.reader)
	if name=="东风":
		r.value=135. if b.turn>1 else 45.
		return r
	for tile in tiles:
		if name!="救治" and b.protected_site(tile,u.s):continue
		if name=="火攻" and b.land[tile]!="浅河":
			var mult=(1.5 if b.land[tile]=="树林" else 1.)*(1.5 if wind[u.s]>0 else 1.)
			r.burn[tile]=factor*mult
		for hero in [false,true]:
			var id=b.occupant(tile,hero)
			if id<0:continue
			var v=b.units[id]
			if (v.s==u.s)!=(name=="救治") or (hero and name not in ["雷击","救治"]):continue
			var n=v.hp if hero else b.army.count[id]
			var amount=0
			var effect={}
			match name:
				"火攻":
					if not r.burn.has(tile):continue
					amount=roundi(n*(.30 if tile==p else .15)*r.burn[tile])
				"水淹":
					amount=roundi(n*(.25 if wet else .125)*factor)
					effect={left=1,move=roundi(2*scale)}
				"雷击":
					amount=roundi((30. if hero else n*.4)*factor)
				"离间":
					effect={left=3,penalty=.5*scale}
					r.value+=n*.32*scale
				"瘟疫":
					effect={left=3,rate=.10*factor}
					r.value+=n*.3*factor
				"迷阵":
					effect={left=2,move=roundi(3*scale),range_loss=0 if blocked else 1}
					r.value+=90.*scale
				"救治":
					var missing=(100 if hero else b.army.initial[id])-n
					if not missing and "瘟疫" not in v.effects:continue
					if missing:amount=-mini(missing,maxi(1,roundi(missing*.4*factor)))
					if "瘟疫" in v.effects:r.value+=80.
			if name in ["火攻","水淹","雷击"]:amount=clampi(amount,1,n)
			if hero:r.hp+=amount
			else:r.loss+=amount
			r.rows.append({id=id,amount=amount,effect=effect})
	r.value+=absf(r.loss)+absf(r.hp)*3.
	return r

func summary(r):
	var cut=.5 if r.blocked else 1.
	match r.name:
		"东风":return "全军行动 +2 · 火攻 +50%"
		"迷阵":return "行动 −%d · 射程 −%d"%[roundi(3*cut),0 if r.blocked else 1]
		"离间":return "攻防 −%d%% · 禁激励"%roundi(50*cut)
		"瘟疫":return "每轮 −%.1f%% · 3 轮"%(10.*r.power)
		"救治":return "兵 +%d · 将 +%d · 解疫"%[-r.loss,-r.hp]
		"雷击":return "兵 −%d · 将 −%d"%[r.loss,r.hp]
		"水淹":return "兵 −%d · 行动 −%d"%[r.loss,roundi(2*cut)] if r.rows else "扑灭火焰"
	return "兵 −%d · 燃烧 2 轮"%r.loss

func cast(b,u,p):
	var r=forecast(b,u,p)
	if not r:return false
	if r.odds>0 and rng.randf()*100.<r.odds:r=forecast(b,u,p,true)
	u.used[r.name]=true
	b.trace=[u.p,p]
	b.trace_actor=u.id
	b.charge_path=[]
	b.hold(u,false)
	if r.name=="东风":
		wind[u.s]=2
		for v in b.units.values():
			if v.s==u.s and v.k<8 and not v.done:v.mp+=2
	if r.name=="水淹":
		for tile in r.tiles:fires.erase(tile)
	for tile in r.burn:fires[tile]={left=2,side=1-u.s,rate=.05*r.burn[tile]}
	for row in r.rows:
		var v=b.units[row.id]
		if r.name=="救治":v.effects.erase("瘟疫")
		if row.effect:v.effects[r.name]=row.effect
		if v.k==7:
			v.hp-=row.amount
			if v.hp<=0:b.units.erase(v.id)
		elif row.amount:b.hurt(v.id,row.amount)
	last=r
	b.note=u.title+" · "+r.name+"  "+summary(r)
	if r.blocked:b.note+=" · "+r.reader.title+"识破"
	b.check_rout(1-u.s)
	return true

func move_bonus(u):
	var change=2 if wind[u.s] else 0
	for e in u.effects.values():change-=e.get("move",0)
	return change

func tick(b,side):
	# A status ticks once at the end of the affected side's phase.
	var spread={}
	var losses=0
	for v in b.units.values():
		if v.s!=side or v.k>=7:continue
		var rate=0.
		if v.p in fires and fires[v.p].side==side:rate+=fires[v.p].rate
		for key in v.effects.keys():
			var e=v.effects[key]
			e.left-=1
			if key=="瘟疫":
				rate+=e.rate
				if e.left>0:
					for d in b.DIR:
						var id=b.occupant(v.p+d)
						if id>=0 and b.units[id].s==side and not b.protected_site(v.p+d,1-side) and key not in b.units[id].effects and rng.randf()<.30:
							spread[id]=e.duplicate()
			if e.left<=0:v.effects.erase(key)
		if rate>0:
			var n=clampi(roundi(b.army.count[v.id]*rate),1,b.army.count[v.id])
			losses+=n
			b.hurt(v.id,n)
	for id in spread:
		if id in b.units:b.units[id].effects["瘟疫"]=spread[id]
	for p in fires.keys():
		if fires[p].side==side:
			fires[p].left-=1
			if fires[p].left<=0:fires.erase(p)
	if wind[side]:wind[side]-=1
	if losses:b.note="回合结束 · 火势与疫病损失 %d 人"%losses
	if losses:b.check_rout(side)
