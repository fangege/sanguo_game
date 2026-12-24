extends RefCounted
# One instance per battle. Forecasts are pure; only a committed order draws a counter roll.
const RANGE={"火箭":0,"火攻":4,"水淹":4,"雷击":5,"东风":0,"离间":4,"瘟疫":4,"迷阵":4,"救治":3}
const BOOK={
	"诸葛亮":["东风","迷阵"],"司马懿":["迷阵","离间"],"周瑜":["火攻","东风"],
	"庞统":["火攻","离间"],"郭嘉":["离间","迷阵"],"贾诩":["离间","瘟疫"],
	"陆逊":["火攻","迷阵"],"徐庶":["水淹","迷阵"],"张角":["雷击","瘟疫"],
	"华佗":["救治"],"关羽":["水淹"],"曹操":["离间"],"李儒":["瘟疫","离间"]}
const AREA=["火攻","水淹","迷阵","救治"]
const HELP={"火箭":"弓兵可射击城门，无法识破","火攻":"焚军，林地更强","水淹":"减兵减速，近水加倍","雷击":"重创兵将",
	"东风":"全军行动 +2，增强火攻","离间":"削弱攻防，禁激励","瘟疫":"伤兵，可传染",
	"迷阵":"减行动、射程和攻防","救治":"恢复兵将，解疫"}
const COLORS={"火箭":"ffab39","火攻":"ff893f","水淹":"48ceff","雷击":"b7aaff","东风":"83ffe7","离间":"fb88e5","瘟疫":"c6ed55","迷阵":"b1d5ff","救治":"72ffa9"}
var rng=RandomNumberGenerator.new()
var last={}
var wind=[0,0]
var wind_bonus=[.5,.5]
var fires={}

func _init():
	rng.randomize()

func learn(u,wit):
	u.wit=clampi(wit,0,110)
	if u.title in BOOK:
		u.plans=BOOK[u.title].duplicate()
	elif u.wit>=70:
		var pool=["火攻","水淹","迷阵","离间","救治","瘟疫"]
		var n=u.title.hash()%pool.size()
		u.plans.append(pool[n])
		if u.wit>=85:u.plans.append(pool[(n+2)%pool.size()])

func counter(b,u):
	if u.skill in ["东风","救治","火箭"]:return null
	var best=null
	for v in b.units.values():
		if v.s==u.s or v.k!=7 or v.hp<=0 or v.wit<80:continue
		if best==null or chance(u,v)>chance(u,best) or (chance(u,v)==chance(u,best) and v.wit>best.wit):best=v
	return best

func chance(u,v):
	return clampf(30.+1.5*(v.wit-u.wit)+v.get("gear",{}).get("read",0),5.,80.) if v!=null else 0.

func reach(b,u):
	return RANGE[u.skill]+(1 if b.romance>=75 and u.skill not in ["东风","火箭"] else 0)

# Area and duration are discrete. Magnitude interpolates between the same anchors.
func power(b,u):
	var w=clampi(u.wit,70,95)
	var base=.7+.015*(w-70) if w<=90 else 1.+.04*(w-90)
	var gain=[0.,.15,.35,.6,1.][int(b.romance/25.)]
	var gear=u.get("gear",{})
	base*=1.+.01*(gear.get("plan",0)+mini(gear.get("wit",0),maxi(0,u.wit-95)))
	return base*(1.+(gain-.35)*pow(w*.01,3.))

func span(w):
	return 7 if w>=95 else 5 if w>=90 else 3 if w>=80 else 1

func rounds(w):
	return 3 if w>=95 else 2 if w>=80 else 1

func fire_arrow_issue(b,u):
	if not b.urban() or u.s!=b.army.attacker or b.wall_hp(b.gate)<=0:return "需要尚未攻破的城门"
	var bow=b.units.get(7*u.s+3)
	if bow==null or b.army.count[bow.id]<=0:return "己方已无弓兵"
	if "火箭" in bow.effects:return "火箭生效中，不能叠加"
	if bow.done:return "弓兵已行动，请下轮使用"
	return ""

func detail(b,u,key):
	if key=="火箭":
		var why=fire_arrow_issue(b,u)
		return why if why else "右键己方弓兵 · 可射城门 %d 轮 · 免识破"%rounds(u.wit)
	var area="全军" if key=="东风" else "%d格"%(span(u.wit) if key in AREA else 1)
	var time="" if key in ["救治","雷击"] else " %d轮"%rounds(u.wit)
	return "%s%s · 威力%d%% · %s"%[area,time,roundi(100.*power(b,u)),HELP[key]]

func cells(b,u,p):
	var out=[p]
	if u.skill in AREA:
		# Opposite pairs keep the pattern symmetric for both armies.
		for i in span(u.wit)-1:
			var tile=p+b.DIR[[0,3,1,4,2,5][i]]
			if tile not in b.land or b.land[tile] in ["山峰","护城河"]:continue
			if u.skill!="救治" and (b.protected_site(tile,u.s) or b.screened(u.p,tile)):continue
			if u.skill=="火攻" and b.land[tile]=="浅河":continue
			out.append(tile)
	return out

func target(b,u,p):
	if not b.active(u) or u.k!=7 or u.skill not in u.plans or u.skill in u.used:return false
	if p not in b.land or b.land[p] in ["山峰","护城河"]:return false
	if u.skill=="火箭":
		return fire_arrow_issue(b,u)=="" and p==b.units[7*u.s+3].p
	if u.skill=="东风":
		return wind[u.s]==0 and (p==u.p or b.hostile(p,1-u.s))
	if b.dist(u.p,p)>reach(b,u):return false
	if u.skill=="救治":
		if not b.hostile(p,1-u.s):return false
		var covered=cells(b,u,p)
		for v in b.units.values():
			if v.s!=u.s or v.p not in covered:continue
			if v.k<7 and (b.army.count[v.id]<b.army.initial[v.id] or "瘟疫" in v.effects):return true
			if v.k==7 and v.hp<100:return true
		return false
	if b.protected_site(p,u.s) or b.screened(u.p,p):return false
	if u.skill=="火攻":
		if b.land[p]=="浅河":return false
		var officer=b.occupant(p,true)
		if officer>=0 and b.units[officer].s!=u.s and b.units[officer].get("gear",{}).has("flammable"):return true
	if u.skill=="水淹" and p in fires:return true
	if u.skill=="雷击":return b.hostile(p,u.s)
	var id=b.occupant(p)
	return id>=0 and b.units[id].s!=u.s

func near_water(b,p):
	for d in [Vector2i.ZERO]+b.DIR:
		if b.land.get(p+d,"") in ["浅河","桥梁","木吊桥","石拱桥","护城河"]:return true
	return false

func forecast(b,u,p,blocked=false):
	if not target(b,u,p):return {}
	if u.skill=="火箭":blocked=false
	var name=u.skill
	var scale=.5 if blocked else 1.
	var factor=power(b,u)*scale
	var tiles=cells(b,u,p)
	var wet=name=="水淹" and near_water(b,p)
	var r={name=name,tiles=tiles,rows=[],loss=0,hp=0,value=0.,burn={},blocked=blocked,
		duration=rounds(u.wit),power=factor,source=u.title,reader=counter(b,u),side=u.s,at=p}
	r.odds=chance(u,r.reader)
	var movement=3 if name=="迷阵" else 2
	r.slow=maxi(1,roundi(minf(4.,movement*power(b,u))*scale))
	if name=="火箭":
		var bow=b.units[7*u.s+3]
		r.rows.append({id=bow.id,amount=0,effect={left=r.duration}})
		r.value=minf(b.wall_hp(b.gate),mini(3000,b.army.count[bow.id])*b.FIRE_ARROW_RATE*r.duration)
		return r
	if name=="东风":
		r.value=45.*r.duration*factor
		return r
	for tile in tiles:
		if name!="救治" and (b.protected_site(tile,u.s) or b.screened(u.p,tile)):continue
		if name=="火攻" and b.land[tile]!="浅河":
			var mult=(1.5 if b.land[tile]=="树林" else 1.)*(1.+wind_bonus[u.s] if wind[u.s]>0 else 1.)
			r.burn[tile]=factor*mult
		for hero in [false,true]:
			var id=b.occupant(tile,hero)
			if id<0:continue
			var v=b.units[id]
			if (v.s==u.s)!=(name=="救治"):continue
			if hero and name not in ["雷击","救治"] and not (name=="火攻" and v.get("gear",{}).has("flammable")):continue
			var n=v.hp if hero else b.army.count[id]
			var amount=0
			var effect={}
			match name:
				"火攻":
					if not r.burn.has(tile):continue
					amount=roundi(n*(.30 if tile==p else .15)*r.burn[tile])
				"水淹":
					amount=roundi(n*(.25 if wet else .125)*factor)
					effect={left=r.duration,move=r.slow}
				"雷击":
					amount=roundi((30. if hero else n*.4)*factor)
				"离间":
					effect={left=r.duration,penalty=minf(.8,.5*power(b,u))*scale}
					r.value+=n*.32*effect.penalty*2.
				"瘟疫":
					effect={left=r.duration,rate=.10*factor}
					r.value+=n*.10*r.duration*factor
				"迷阵":
					effect={left=r.duration,move=r.slow,range_loss=0 if blocked else 1,penalty=minf(.8,.75*power(b,u))*scale}
					r.value+=(5.*r.slow+n*.32*effect.penalty)*r.duration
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
	var time=" %d轮"%r.duration
	match r.name:
		"火箭":return "弓兵可射城门"+time
		"东风":return "行动+2 火攻+%d%%"%roundi(50.*r.power)+time
		"迷阵":return "攻防−%d%% 行动−%d 射程−%d"%[roundi(100.*r.rows[0].effect.penalty),r.slow,0 if r.blocked else 1]+time
		"离间":return "攻防−%d%% 禁激励"%roundi(100.*r.rows[0].effect.penalty)+time
		"瘟疫":return "每轮−%.1f%%"%(10.*r.power)+time
		"救治":return "兵+%d 将+%d 解疫"%[-r.loss,-r.hp]
		"雷击":return "兵−%d 将−%d"%[r.loss,r.hp]
		"水淹":return "兵−%d 行动−%d"%[r.loss,r.slow]+time if r.rows else "扑灭火焰"
	return ("兵−%d 将−%d 燃烧"%[r.loss,r.hp] if r.hp else "兵−%d 燃烧"%r.loss)+time

func cast(b,u,p):
	var r=forecast(b,u,p)
	if not r:return false
	if r.odds>0 and rng.randf()*100.<r.odds:r=forecast(b,u,p,true)
	resolve(b,u,r)
	return true

func resolve(b,u,r):
	var p=r.at
	u.used[r.name]=true
	b.trace=[u.p,p]
	b.trace_actor=u.id
	b.charge_path=[]
	b.hold(u,false)
	if r.name=="东风":
		wind[u.s]=r.duration
		wind_bonus[u.s]=.5*r.power
		for v in b.units.values():
			if v.s==u.s and v.k<8 and not v.done:v.mp+=2
	if r.name=="水淹":
		for tile in r.tiles:fires.erase(tile)
	for tile in r.burn:fires[tile]={left=r.duration,side=1-u.s,rate=.05*r.burn[tile]}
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
