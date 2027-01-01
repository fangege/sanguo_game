extends RefCounted

# A city's lots retain their order. A population drop suspends the last
# lots and high tiers without deleting the investment.
const WALL="城墙"
const KINDS=["城墙","粮仓","水利","集市","民居","校场","马厩","学宫","弩塔","铁匠铺","器械坊"]
const EFFECT=["主城耐久","储粮容量","粮食产量","商业收入","人口增长","驻军补充","战马产储","驻将经验","弩塔威力","铁产储","投石兵容量"]
const RATE=[20,10,10,10,20,20,20,25,0,20,200]
const BOLTS=[0,35,55,75]

# Abstract battles have no firing phase. Hex fights remove this estimate.
static func tower_factor(c):
	return 1.+.05*level(c,"弩塔") if c.get("wall",0)>0 else 1.
const PRICE=[0,1000,3000,6000]
const DAYS=[0,2,4,6] # Existing project ceilings also validate pre-monthly saves.

# One progression for campaigns, including existing saves and siege damage.
const POP=[0,30000,50000,70000,100000]
static func city_level(n):
	for i in range(POP.size()-1,0,-1):
		if n>=POP[i]:return i+1
	return 1

static func rank(c,pop=-1):
	if c.get("type","")!="city":return 0
	if c.has("agri"):
		var n=c.pop if pop<0 else pop
		return city_level(n)
	return [0,1,2,3,3,4][clampi(c.level,1,5)]

static func slots(c):
	return rank(c)+1 if c.type=="city" else 0

static func ceiling(c):
	return mini(3,rank(c))

static func occupied(c):
	var v=c.get("structures",{})
	return v.size()-int(v.has(WALL))

static func level(c,k,pop=-1):
	var v=c.get("structures",{})
	if not v.has(k):return 0
	var r=rank(c,pop)
	if k!=WALL and v.size()>r+1:
		var i=0
		for other in v:
			if other==WALL:continue
			i+=1
			if other==k:break
		if i>r+1:return 0
	return mini(r,v[k])

static func factor(c,k,pop=-1):
	if not c.has("structures"):return 1.
	return 1.+.01*RATE[KINDS.find(k)]*level(c,k,pop)

# The first star retains the tier baseline. Apply buildings after specialization.
static func storage_bonus(stars):
	return 10*(clampi(int(stars),1,5)-1)

static func specialized(base,stars,building=1.):
	return roundi(base*(100+storage_bonus(stars))*building/100.)

# Fixed representative populations at the upper tier boundaries. The metropolis
# reference is full Luoyang. A standard 15,000-man squad consumes 1,800.
const STANDARD_POP=[0,30000,50000,70000,100000,187000]
static func grain_unit(c):
	var n=STANDARD_POP[rank(c)]
	return ceili(n*.005)+ceili(int(n*85/1000)*.065)+1800

static func safe_food(c):
	return grain_unit(c)*(4+level(c,"粮仓"))

static func decay(c,total):
	if c.type!="city" or not c.has("agri"):return 0
	return int(maxi(0,total-safe_food(c))/4)

# Charge by ownership after rations, carrying rounding remainders forward.
# Only the caller applies the resulting debits to live stocks.
static func losses(c,city,stores):
	var total=city
	for n in stores.values():total+=n
	var amount=decay(c,total)
	var result={total=amount,city=0,units={}}
	if amount<=0:return result
	result.city=int(amount*city/total)
	amount-=result.city
	total-=city
	var ids=stores.keys()
	ids.sort()
	for id in ids:
		if not amount:break
		var share=int(amount*stores[id]/total)
		result.units[id]=share
		amount-=share
		total-=stores[id]
	return result

static func base_storage(c):
	if c.type=="gate":return 40000
	if c.type!="city":return 32000
	if c.has("agri"):return grain_unit(c)*10
	return [0,16000,24000,32000,40000,48000][rank(c)]

static func storage(c):
	var base=base_storage(c)
	if c.type!="city":return base
	if c.has("agri"):return base+grain_unit(c)*level(c,"粮仓")
	return roundi(base*(1.+.25*level(c,"粮仓")))

# City and siege stores are two representations of the same granary.
# Never debit baggage or cargo when restoring a save or losing capacity.
static func limit_grain(c):
	if c.type!="city" or not c.has("agri") or not c.has("grain"):return
	var room=storage(c)
	if c.has("siege_food"):
		c.siege_food=mini(room,c.siege_food)
		room-=c.siege_food
	c.grain=mini(room,c.grain)

static func capacity(s,side):
	var total=0
	for c in s.cities.values():
		if c.side==side:total+=storage(c)
	return total

static func refund(n):
	return [0,300,1200,3000][n]

static func duration(s,c,n):
	var wood=int(s.corps.db.cities[c.id].wood)
	var speed=100+int(s.economy.politics(s,c)*.5)+(wood-1)*6
	return maxi(1,roundi([0,1,3,6][n]*100./speed))

static func eligible(c,k,n):
	if n>ceiling(c):return false
	if k==WALL:return true
	if k in c.get("structures",{}):return level(c,k)>0
	return occupied(c)<slots(c)

static func valid(c):
	if not c.has("structures") and not c.has("project") and not c.has("steward"):return true
	if c.get("type")!="city" or typeof(c.get("steward",false))!=TYPE_BOOL:return false
	var v=c.get("structures",{})
	if not v is Dictionary or occupied(c)>POP.size()+1:return false
	for k in v:
		if k not in KINDS or typeof(v[k])!=TYPE_INT or v[k]<1 or v[k]>3:return false
	if c.has("project"):
		var p=c.project
		if not p is Dictionary or not p.has_all(["kind","tier","days","left"]):return false
		if p.kind not in KINDS:return false
		for k in ["tier","days","left"]:
			if typeof(p[k])!=TYPE_INT:return false
		if p.tier!=v.get(p.kind,0)+1 or p.tier>3 or p.left<1 or p.days<p.left or p.days>DAYS[p.tier]:return false
		if p.kind!=WALL and p.tier==1 and occupied(c)>=POP.size()+1:return false
	return true

static func paused(s,c):
	if c.has("famine"):return "断粮停工"
	if s.economy.siege(s,c):return "围城中"
	if c.has("project") and not eligible(c,c.project.kind,c.project.tier):return "城级不足"
	return ""

# old alone = dismantle, both names = replace, target alone = build/upgrade.
static func price(s,c,n):
	return roundi(PRICE[n]*(1.-s.economy.court.rate(s,c.side).build))

static func quote(s,c,target,old=""):
	if c.type!="city" or not c.side in s.economy.funds:return {error="仅城市可建设"}
	if c.has("famine"):return {error="断粮暂停建设"}
	if c.has("project"):return {error="已有工程"}
	if s.economy.siege(s,c):return {error="围城中暂停建设"}
	var v=c.get("structures",{})
	if old and (old==WALL or not old in v):return {error="不可拆除"}
	var back=refund(v[old]) if old else 0
	if not target:
		if not old:return {error="请选择建筑"}
		return {error="",tier=0,days=0,price=0,back=back,net=-back}
	if target not in KINDS or (old and (target in v or target==WALL)):return {error="请选择未建的普通建筑"}
	var n=v.get(target,0)+1
	if n>3:return {error="已满级"}
	if n>ceiling(c):return {error="提升城市等级后可升级"}
	if old:
		if occupied(c)>slots(c):return {error="请先腾出超额地块"}
	elif not eligible(c,target,n):
		return {error="建筑暂停使用" if n>1 else "用地已满，请选已有建筑改建"}
	var charge=price(s,c,n)
	var cost=charge-back
	return {error="金钱不足" if cost>s.economy.funds[c.side] else "",tier=n,days=duration(s,c,n),price=charge,back=back,net=cost}

static func order(s,c,side,target,old=""):
	if not c or c.side!=side or not is_same(c,s.cities.get(c.p)):return false
	if side in s.state.defeated or s.state.ends:return false
	var q=quote(s,c,target,old)
	if q.error:return false
	s.economy.funds[side]-=q.net
	if old:
		c.structures.erase(old)
		if old=="粮仓":limit_grain(c)
	if target:c.project={kind=target,tier=q.tier,days=q.days,left=q.days}
	s.revision+=1
	return true

static func tick(s):
	for c in s.cities.values():
		if not c.has("project") or paused(s,c):continue
		var p=c.project
		p.left-=1
		if p.left>0:continue
		if not c.has("structures"):c.structures={}
		c.structures[p.kind]=p.tier
		c.erase("project")
		s.revision+=1
		if c.side==s.player:s.bulletin(c.p,"内政","%s · %s %d 级完工"%[c.title,p.kind,p.tier])

# Choose one affordable project per side per turn. Keep a cash reserve.
# The same planner serves delegated towns and AI, never removing a building.
static func automate(s,ledgers):
	var workshops={}
	for town in s.cities.values():
		if level(town,"器械坊") or town.get("project",{}).get("kind")=="器械坊":workshops[town.side]=true
	var books={}
	for c in s.cities.values():
		var l=ledgers[c.p]
		if not books.has(c.side):books[c.side]={expense=0,net=0,food=0,cap=0}
		var b=books[c.side]
		b.expense+=l.salary+l.custody+l.field+l.pay
		b.net+=l.gold
		b.food+=l.food
		b.cap+=storage(c)
	var budgets={}
	var picks={}
	for c in s.cities.values():
		if c.type!="city" or c.has("project") or c.has("famine") or c.side in s.state.defeated:continue
		if c.side==s.player:
			if not c.get("steward",false) or not s.economy.governed(s,c):continue
		elif not s.economy.rules.ai.active or s.state.day<2:continue
		if c.side not in books or s.economy.siege(s,c):continue
		var x=c.side
		if not budgets.has(x):
			var b=books[x]
			var reserve=maxi(3000,4*b.expense)+maxi(0,-b.net)*6
			if x!=s.player and s.strategy.plan(s,x).get("target",-1)>=0:reserve+=mini(12000,s.strategy.plan(s,x).quota/2)
			budgets[x]=mini(s.economy.funds[x]-reserve,int(s.economy.funds[x]*.4))
		if budgets[x]<price(s,c,1):continue
		var data=s.corps.db.cities[c.id]
		var danger=false
		for a in s.armies.values():
			if x!=s.player and not s.strategy.visible(s,x,a.p):continue
			if a.side==x or a.port>=0 or a.retreat or a.men<=0:continue
			if x==s.player and not s.sight.army(s,a):continue
			if s.point(a.p).distance_to(s.point(c.p))>4*s.STEP:continue
			if not s.at_peace(x,a.side) and (s.peace.fighting(s,x,a.side) or (a.path and a.path.back()==c.p)):
				danger=true
				break
		var b=books[x]
		var full=c.grain>safe_food(c) if c.has("agri") else c.grain>=storage(c)*.8
		var hungry=b.food<=0 or c.grain<5000
		var iron=c.get("material",[0,0,0])[1]
		var scarce=iron<s.corps.depot(c)[1]*.3
		var priority=[105 if danger else 30,85 if full else 15,28+4*data.agri+(70 if hungry else 0),
			30+5*data.commerce+(55 if b.net<300 else 0),45 if c.pop<s.economy.limits(c).pop*.8 else 8,
			90 if level(c,"校场")==0 else 52,32+data.horses*10,15+mini(56,c.pool.size()*14),
			113 if danger else 21,12+data.iron*9+(38 if scarce else 0),36+data.wood*7+(45 if x not in workshops and rank(c)>=2 else 0)]
		if x!=s.player and s.strategy.plan(s,x):s.strategy.priorities(s,c,priority,data)
		for i in KINDS.size():
			var k=KINDS[i]
			var n=c.get("structures",{}).get(k,0)+1
			if not eligible(c,k,n) or price(s,c,n)>budgets[x]:continue
			var score=priority[i]/(1.+.45*(n-1))+minf(8.,c.pop/20000.)
			if score>picks.get(x,{}).get("score",-1):picks[x]={city=c,kind=k,score=score}
	for x in picks:
		var o=picks[x]
		if order(s,o.city,x,o.kind) and x==s.player:
			s.bulletin(o.city.p,"内政","%s太守开工 · %s %d 级，花费 %d 金"%[o.city.title,o.kind,o.city.project.tier,price(s,o.city,o.city.project.tier)])

static func teach(s,c,n,amount):
	var bonus=level(c,"学宫")
	if bonus:
		var credit=amount*bonus*RATE[7]+s.heroes[n].get("study_credit",0)
		amount+=int(credit/100)
		s.heroes[n].study_credit=credit%100
	s.growth.award(s,n,amount)
