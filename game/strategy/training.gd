extends RefCounted
const Works=preload("res://game/strategy/construction.gd")
const SCHOOLS=["校场","马厩","器械坊"]
const TYPES=[[1,2,3],[4,5],[6]]
const GROUP=[-1,0,0,0,1,1,2]
const LIMIT=[1500,800,200]
const SPEED=[300,200,50]
const PRICE=[0,40,40,50,80,150,200]
const DISCOUNT=[0,0,10,20]
const MODES=["均衡","步弓优先","骑兵优先","攻城优先","仅手动"]
const ORDERS=[[0,1,2],[0,1,2],[1,0,2],[2,0,1]]
const WEIGHT=[[0,24,22,24,13,12,5],[0,31,27,30,6,4,2],[0,11,10,14,30,30,5],[0,23,17,30,10,5,15]]

static func init(c):
	c.mix=[c.guard,0,0,0,0,0,0]
	reset(c)

static func reset(c):
	c.training={mode=4,queue=[0,0,0,0,0,0,0]}

static func start(s,c):
	init(c)
	if c.type!="city":return
	var data=s.corps.db.cities[c.id]
	if not c.has("structures"):c.structures={}
	var school="马厩" if data.horses>=4 else "校场"
	if Works.occupied(c)<Works.slots(c):c.structures[school]=1

static func valid(c,lib):
	if not c.has("training"):return true
	var t=c.training
	return t is Dictionary and typeof(t.get("mode"))==TYPE_INT and t.mode>=0 and t.mode<MODES.size() and lib.valid_mix(t.get("queue")) and t.queue[0]==0 and lib.valid_mix(c.get("mix")) and lib.total(c.mix)==c.guard

static func scale(c,i):
	return [0,1,2,4][Works.level(c,SCHOOLS[i])]

static func space(c,i):
	var n=LIMIT[i]*scale(c,i)
	for k in TYPES[i]:n-=c.mix[k]
	return maxi(0,n)

# Player plans exist only in the open barracks. A preview never reserves resources.
static func blocked(s,c,returning=false):
	if not editable(s,c,1) or c.side in s.state.defeated:return "仅可在己方城市转兵"
	if s.economy.siege(s,c):return "围城中无法转兵"
	if not returning and c.grain<=0:return "本城无粮，补粮后可转兵"
	return ""

# Only the effective tier of this troop's local school sets the price.
static func discount(c,k):
	return DISCOUNT[Works.level(c,SCHOOLS[GROUP[k]])]

static func per_hundred(c,k):
	return roundi(PRICE[k]*(100-discount(c,k))/100.)

static func fee(c,k,n):
	return ceili(n*per_hundred(c,k)/100.)

static func affordable(c,k,cash):
	return floori(cash*100./per_hundred(c,k))

static func price(c,v):
	var gold=0
	for k in range(1,7):
		if v[k]:gold+=fee(c,k,v[k])
	return gold

static func quote(s,c,v,returning=false):
	var q={gold=0,saved=0,materials=[0,0,0],count=0,reason=blocked(s,c,returning),overflow=false}
	var lib=s.corps
	if not lib.valid_mix(v) or v[0]!=0:
		q.reason="转兵数量无效"
		return q
	q.count=lib.total(v)
	if not returning:
		q.gold=price(c,v)
		for k in range(1,7):q.saved+=ceili(v[k]*PRICE[k]/100.)
		q.saved-=q.gold
		q.materials=lib.cost(v)
	if q.reason:return q
	if not q.count:q.reason="请选择转兵人数"
	elif not lib.valid_mix(c.mix) or lib.total(c.mix)!=c.guard:q.reason="兵库已变动，请重新打开"
	elif returning:
		for k in range(1,7):
			if v[k]>c.mix[k]:
				q.reason=lib.K[k]+"库存不足"
				return q
		q.materials=lib.refund(v)
		var cap=lib.depot(c)
		for j in 3:
			var room=maxi(0,cap[j]-c.material[j])
			if q.materials[j]>room:
				q.overflow=true
				q.materials[j]=room
		return q
	elif q.count>c.mix[0]:q.reason="本城民兵不足"
	elif q.gold>s.economy.funds[c.side]:q.reason="国库金钱不足"
	if q.reason:return q
	for i in TYPES.size():
		var count=0
		for k in TYPES[i]:count+=v[k]
		if count>space(c,i):
			q.reason=SCHOOLS[i]+"容量不足" if scale(c,i) else "请先建造"+SCHOOLS[i]
			return q
	for j in 3:
		if q.materials[j]>c.material[j]:
			q.reason="本城"+lib.MATERIAL[j]+"不足"
			break
	return q

# Maximum for one row, keeping all other selections intact.
static func maximum(s,c,v,k):
	var rest=v.duplicate()
	rest[k]=0
	var lib=s.corps
	var group=GROUP[k]
	var room=space(c,group)
	for j in TYPES[group]:room-=rest[j]
	var count=mini(room,c.mix[0]-lib.total(rest))
	var cash=s.economy.funds[c.side]-price(c,rest)
	count=mini(count,affordable(c,k,cash))
	# Keep tenths until the batch total is known, exactly as Corps.cost does.
	for j in 3:
		var need=lib.NEED[k][j]
		if not need:continue
		var budget=c.material[j]*10
		for other in range(1,7):budget-=lib.NEED[other][j]*rest[other]
		count=mini(count,floori(float(budget)/need))
	return maxi(0,count)

static func convert(s,c,v,returning=false):
	var q=quote(s,c,v,returning)
	if q.reason:return q
	# Commit the exact capped quote, without a second rounding step.
	var direction=-1 if returning else 1
	if not returning:s.economy.funds[c.side]-=q.gold
	for j in 3:c.material[j]-=direction*q.materials[j]
	c.mix[0]-=direction*q.count
	for k in range(1,7):c.mix[k]+=direction*v[k]
	s.revision+=1
	return q

static func editable(s,c,k):
	return k>0 and k<7 and c.side==s.player and c.type=="city" and not s.state.ends and not s.event and is_same(s.cities.get(c.p),c)

static func preference(s,c):
	if s.corps.db.cities[c.id].horses>=4:return 2
	if scale(c,2) and c.material[2]>=300:return 3
	return 0

static func tick(s):
	# Strategic AI keeps its school throughput and budget. Never spend the player's gold.
	if not s.economy.rules.ai.active:return
	var floors={}
	for side in s.economy.funds:floors[side]=maxi(1000,ceili(s.economy.funds[side]*.9))
	for c in s.cities.values():
		if c.side==s.player or c.type!="city" or c.side in s.state.defeated or c.grain<=0 or s.economy.siege(s,c):continue
		s.corps.sync(c)
		if not c.mix[0]:continue
		var mode=3 if s.strategy.role(s,c)=="集结" else preference(s,c)
		for i in ORDERS[mode]:
			var left=mini(space(c,i),scale(c,i)*SPEED[i])
			var kinds=TYPES[i].duplicate()
			kinds.sort_custom(func(a,b):return c.mix[a]*WEIGHT[mode][b]<c.mix[b]*WEIGHT[mode][a])
			for k in kinds:
				var target=ceili(c.guard*WEIGHT[mode][k]*.01)
				left-=train(s,c,k,mini(left,target-c.mix[k]),floors[c.side])

static func train(s,c,k,count,keep):
	if c.side==s.player or count<=0:return 0
	var lib=s.corps
	var cash=maxi(0,s.economy.funds[c.side]-keep)
	var n=mini(mini(c.mix[0],count),affordable(c,k,cash))
	n=lib.max_kind(c.material,k,mini(n,space(c,GROUP[k])))
	if n<=0:return 0
	var part=lib.ZERO.duplicate()
	part[k]=n
	var materials=lib.cost(part)
	for j in 3:c.material[j]-=materials[j]
	s.economy.funds[c.side]-=fee(c,k,n)
	c.mix[0]-=n
	c.mix[k]+=n
	s.revision+=1
	return n
