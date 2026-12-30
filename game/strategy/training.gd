extends RefCounted
const Works=preload("res://game/strategy/construction.gd")
const SCHOOLS=["校场","马厩","器械坊"]
const TYPES=[[1,2,3],[4,5],[6]]
const GROUP=[-1,0,0,0,1,1,2]
const LIMIT=[1500,800,200]
const SPEED=[300,200,50]
const PRICE=[0,40,40,50,80,150,200]
const MODES=["均衡","步弓优先","骑兵优先","攻城优先","仅手动"]
const ORDERS=[[0,1,2],[0,1,2],[1,0,2],[2,0,1]]
const WEIGHT=[[0,24,22,24,13,12,5],[0,31,27,30,6,4,2],[0,11,10,14,30,30,5],[0,23,17,30,10,5,15]]

static func init(c):
	c.mix=[c.guard,0,0,0,0,0,0]
	reset(c)

static func reset(c):
	c.training={mode=0,queue=[0,0,0,0,0,0,0]}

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

static func queue(s,c,k,delta):
	if not editable(s,c,k):return false
	var t=c.training
	var n=clampi(t.queue[k]+delta,0,100000)
	if n>t.queue[k] and not scale(c,GROUP[k]):return false
	t.queue[k]=n
	s.revision+=1
	return true

static func editable(s,c,k):
	return k>0 and k<7 and c.side==s.player and c.type=="city" and not s.state.ends and not s.event and is_same(s.cities.get(c.p),c)

static func retire(s,c,k,n):
	if not editable(s,c,k) or s.economy.siege(s,c) or n<=0 or n>c.mix[k]:return false
	var part=s.corps.ZERO.duplicate()
	part[k]=n
	c.mix[k]-=n
	c.mix[0]+=n
	s.corps.recover_material(c,part)
	s.revision+=1
	return true

static func preference(s,c):
	if c.side==s.player:return c.training.mode
	if s.corps.db.cities[c.id].horses>=4:return 2
	if scale(c,2) and c.material[2]>=300:return 3
	return 0

static func tick(s):
	var trained=0
	var floors={}
	for side in s.economy.funds:floors[side]=maxi(1000,ceili(s.economy.funds[side]*.9))
	for c in s.cities.values():
		if c.type!="city" or c.side in s.state.defeated or c.grain<=0 or s.economy.siege(s,c):continue
		if c.side!=s.player and not s.economy.rules.ai.active:continue
		s.corps.sync(c)
		if not c.mix[0]:continue
		var mode=preference(s,c)
		if c.side!=s.player and s.strategy.role(s,c)=="集结":mode=3
		var order=ORDERS[mini(mode,3)]
		var left=[0,0,0]
		for i in order:left[i]=mini(space(c,i),scale(c,i)*SPEED[i])
		# Explicit orders reserve their building's throughput. No advance payment.
		for i in order:
			for k in TYPES[i]:
				var want=c.training.queue[k]
				if not want:continue
				var done=train(s,c,k,mini(left[i],want),0)
				if c.side==s.player:trained+=done
				c.training.queue[k]-=done
				left[i]-=done
				if c.training.queue[k]:left[i]=0
		if mode==4:continue
		var reserve=floors[c.side]
		for i in order:
			var kinds=TYPES[i].duplicate()
			kinds.sort_custom(func(a,b):return c.mix[a]*WEIGHT[mode][b]<c.mix[b]*WEIGHT[mode][a])
			for k in kinds:
				var target=ceili(c.guard*WEIGHT[mode][k]*.01)
				var done=train(s,c,k,mini(left[i],target-c.mix[k]),reserve)
				left[i]-=done
				if c.side==s.player:trained+=done
	return trained

static func train(s,c,k,count,keep):
	var lib=s.corps
	var cash=maxi(0,s.economy.funds[c.side]-keep)
	var n=mini(mini(c.mix[0],count),floori(cash*100./PRICE[k]))
	n=lib.max_kind(c.material,k,mini(n,space(c,GROUP[k])))
	if n<=0:return 0
	var part=lib.ZERO.duplicate()
	part[k]=n
	var materials=lib.cost(part)
	for j in 3:c.material[j]-=materials[j]
	s.economy.funds[c.side]-=ceili(n*PRICE[k]*.01)
	c.mix[0]-=n
	c.mix[k]+=n
	s.revision+=1
	return n
