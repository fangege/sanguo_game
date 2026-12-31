extends RefCounted
const MAX_LEVEL=30
const MEN_PER_LEAD=50
const PERSONAL_LIMIT=10000

# One source for the UI, field armies, AI and garrison waves.
static func troop_limit(u):
	return clampi(int(u.lead)*MEN_PER_LEAD,0,PERSONAL_LIMIT)

const Gear=preload("res://game/strategy/armory.gd")
const SKILL={"骁勇":"武力","统御":"统率","筹谋":"智力","治政":"政治"}
const INDEX={"骁勇":0,"统御":1,"筹谋":2,"治政":3}
const PLANS=["正攻","奇袭","坚守","奇正"]
const RULE=["战力不变","战力 +8%","战力 +2% · 减损 20%","战力 +12% · 减损 10%"]
var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/growth.json"))
var extra_profiles={}
func profile(n):
	if n in extra_profiles:return extra_profiles[n]
	return data.profiles.get(n,{"skill":"统御","base":[65,65,65,65,65,100],"growth":[.5,.5,.5,.5,.5,2]})
func need(u):return 60+10*(u.level-1)
func passive(u):return 6 if u.level>=8 else 3 if u.level>=3 else 0
func refresh(n,u):
	var p=profile(n)
	var initial=not u.has("max_energy")
	if not u.has("talent_seed"):u.talent_seed=randi()
	u.level=clampi(u.get("level",1),1,MAX_LEVEL)
	u.xp=u.get("xp",0)
	u.loadout=u.get("loadout",{})
	var bonus=Gear.bonus(u)
	for j in data.fields.size():
		var v=roundi(p.base[j]+(u.level-1)*p.growth[j])
		if INDEX[p.skill]==j:v+=passive(u)
		v+=bonus.get(data.fields[j],0)
		u[data.fields[j]]=v
	u.erase("command") # obsolete independent stat in old saves
	u.energy=clampi(u.energy+(u.max_energy-100 if initial else 0),0,u.max_energy)
func award(s,n,amount):
	var u=s.heroes[n]
	if u.status in ["阵亡","被俘"] or u.level>=MAX_LEVEL:return
	u.xp+=amount
	var before=u.level
	while u.level<MAX_LEVEL and u.xp>=need(u):
		u.xp-=need(u)
		u.level+=1
	if u.level==MAX_LEVEL:u.xp=0
	if before!=u.level:
		var prev=u.lead
		refresh(n,u)
		var own=s.armies.values().any(func(a):return a.side==s.player and n in a.names) or s.cities.values().any(func(c):return c.side==s.player and n in c.pool)
		if own:
			s.state.log.push_front("第%d回合  %s 升至 %d 级，统率 %d → %d，带兵上限 %d"%[s.state.day+1,n,u.level,prev,u.lead,troop_limit(u)])
			if s.state.log.size()>30:s.state.log.pop_back()
func battle(s,names,won):
	for n in names:award(s,n,46 if won else 22)
func capacity(s,names):
	var sum=0
	for n in names:sum+=troop_limit(s.heroes[n])
	return sum
func reconcile(s,a,loading=false):
	var stock=s.corps.sync(a)
	var keep=s.corps.allocate(s,a.names,stock,a.men)
	var extra=a.men-s.corps.total(keep)
	if extra<=0:return
	var rest=s.corps.add(stock,keep,-1)
	a.mix=keep
	a.men-=extra
	s.trim_grain(a)
	var homes=s.cities.values().filter(func(c):return c.side==a.side)
	homes.sort_custom(func(x,y):return s.point(x.p).distance_squared_to(a.pos)<s.point(y.p).distance_squared_to(a.pos))
	for c in homes:
		var n=mini(s.corps.total(rest),s.economy.free_beds(c))
		if n<=0:continue
		var sent=s.corps.portion(rest,n)
		c.mix=s.corps.add(s.corps.sync(c),sent)
		c.guard+=n
		rest=s.corps.add(rest,sent,-1)
		if not s.corps.total(rest):break
	var dismissed=s.corps.total(rest)
	if loading and dismissed:
		# No room during save conversion. Keep all seven troop types in
		# transit and let the existing transport system retry delivery.
		var t=s.freight.repatriate(s,a.side,a.p,rest)
		t.returning_reserves=true
		s.msg("%s队超编 %d 兵，转驻 %d，待归建 %d"%[a.names[0],extra,extra-dismissed,dismissed])
		return
	if homes and dismissed:homes[0].pop=mini(s.economy.limits(homes[0]).pop,homes[0].pop+dismissed)
	s.msg("%s队超编 %d 兵，转驻 %d，解甲 %d"%[a.names[0],extra,extra-dismissed,dismissed])
func civic(s,c):
	if c.gov not in c.pool or s.heroes[c.gov].injury:return 0
	return clampi(floori((s.heroes[c.gov].wit-60)/10.),0,5)
func rank(s,names):
	var wit=0
	for n in names:
		var u=s.heroes[n]
		if not u.injury and u.status not in ["阵亡","被俘"]:wit=maxi(wit,u.wit)
	return 3 if wit>=95 else 2 if wit>=85 else 1 if wit>=75 else 0
func factor(k):return [1.,1.08,1.02,1.12][k]
func loss(k):return [1.,1.,.8,.9][k]
func best(s,names):
	var k=rank(s,names)
	return 1 if k==2 else k
func forecast(e,k):
	e.plan=k
	var force=e.force_left*factor(k)
	if e.has("reserve"):
		var total=e.other+(e.reserve if e.get("full_defense",false) else 0)
		var defense=e.force_right*total/maxi(1,e.other)
		e.chance=100 if total==0 else 0 if e.own*10<total else clampi(roundi(100*force/maxf(1.,force+defense)),1,99)
		return
	e.chance=clampi(roundi(100*force/maxf(1.,force+e.force_right)),6,96)
