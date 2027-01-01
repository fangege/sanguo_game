extends RefCounted
const Prisoners=preload("res://game/strategy/prisoners.gd")
const Works=preload("res://game/strategy/construction.gd")
var sites=JSON.parse_string(FileAccess.get_file_as_string("res://data/cities.json"))
var scale=JSON.parse_string(FileAccess.get_file_as_string("res://data/city_rules.json"))
var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/rules.json"))
var court=preload("res://game/strategy/court.gd").new()
var modern=false
var war=preload("res://game/strategy/blockade.gd").new()
var funds={}
var corps=preload("res://game/corps.gd").new()
func total_food(s,side):
	var n=0
	for c in s.cities.values():
		if c.side==side:n+=c.grain
	return n

func setup(c):
	c.leaders=c.get("leaders",[])
	c.spirit=c.get("spirit",90)
	c.gear=c.get("gear",{"骑兵":0,"重步兵":0,"水军":0})
	c.built=[]
	c.erase("works")
	for field in ["food","policy","quota","tax","order","work","trade","farm","progress"]:
		c.erase(field)
	if c.get("drill",{}):
		var idx=corps.K.find(c.drill.kind)
		corps.sync(c)[maxi(0,idx)]+=500
		c.guard+=500
	c.erase("drill")

func perk(c,k):
	var p=sites[c.id]
	return int(p.bonus) if p.effect==k else 0
func potential(d):
	return int(10000+18000*d.agri+12000*d.commerce+3000*(d.horses+d.iron+d.wood))

func natural_rate(d):
	return .001+.0004*d.agri+.00025*d.commerce+.00005*(d.horses+d.iron+d.wood)

func team_limit(c):
	return clampi(int(c.level),1,5) if c.type=="city" else 2

func limits(c):
	var q=scale.levels[c.level-1]
	var p=sites[c.id]
	var z={pop=int(corps.db.cities[c.id].population),guard=corps.total(corps.limits(c)),teams=team_limit(c),wall=war.WALL[war.tier(c)] if modern else 150}
	if c.type=="gate":
		z.pop=0
		z.coin=0
		z.crop=0
		return z
	var rates=p.get("income", [200,400] if c.type=="port" else [q.coin,q.crop])
	if modern and c.type=="city":
		var d=corps.db.cities[c.id]
		z.pop=potential(d)
		z.coin=roundi(c.pop*(20+12*d.commerce)/10000.)
		z.crop=roundi(c.pop*(8+4*d.agri-2*d.pasture)/1000.)
		return z
	z.coin=roundi(rates[0]*p.trade*.01)
	z.crop=roundi(rates[1]*p.farm*.01)
	return z
func ship(c):return roundi(450*(1.-.01*perk(c,"造船折扣")))
func take(c,k,n):
	c.guard-=n
	if k in c.gear:c.gear[k]=maxi(0,c.gear[k]-n)
	# The city retains spare equipment when trained soldiers transfer to another branch.
const SIEGE_LOCATION=180
const SIEGE_FOOD_RATE=120

func rate(s,a):
	if not modern or s.stationed(a):return 60
	if a.has("block"):return SIEGE_LOCATION
	var near=home_for(s,a)
	var dist=s.point(near.p).distance_squared_to(a.pos) if near else INF
	for c in s.cities.values():
		if c.side!=a.side and s.point(c.p).distance_squared_to(a.pos)<dist:return 120
	return 90
# Per thousand, in corps.K order. Round once per formation after the location multiplier.
const PAY=[40,60,60,70,100,150,120]
const FOOD=[100,120,120,120,180,240,150]
const RESERVE_FOOD=50
func upkeep(men,mix,prices,location=60):
	# The siege location still pays triple wages. Apply double rations
	# before rounding, both for actual consumption and AI supply estimates.
	if modern and location==SIEGE_LOCATION and prices==FOOD:
		location=SIEGE_FOOD_RATE
	var base=men*int(scale.fieldPay if prices==PAY else scale.fieldFood)
	if modern and mix.size()==7:
		var weighted=0
		var count=0
		for i in 7:
			weighted+=int(mix[i])*prices[i]
			count+=int(mix[i])
		if count==men:base=weighted
	return int((base*location+59999)/60000)
func field_food(men,mix,location,discount=0.):
	return roundi(upkeep(men,mix,FOOD,location)*(1.-discount))

func ration(a,s=null):
	var discount=court.rate(s,a.side).rations if s else 0.
	var due=field_food(a.men,a.get("mix",[]),rate(s,a) if s else 60,discount)
	if s and modern and not s.stationed(a) and s.season()==0:due=roundi(due*1.15)
	return due

const MARCH_TURNS=6
func provisions(men,mix=[],discount=0.):
	if modern:return field_food(men,mix,90,discount)*MARCH_TURNS
	return field_food(men,mix,60,discount)*8

func departure_warning(men,mix,food,discount=0.):
	if not modern or men<=0:return ""
	var target=provisions(men,mix,discount)
	if food>=target:return ""
	var turns=int(food*MARCH_TURNS/target)
	var time="仅够 %d 回合"%turns if turns else ("不足 1 回合" if food else "已断粮")
	return "携粮 %d · 普通行军%s · 距 %d 回合缺 %d 粮"%[food,time,MARCH_TURNS,target-food]

func departure_food(c,men,mix,carried=0,discount=0.):
	return mini(maxi(0,c.grain),maxi(0,provisions(men,mix,discount)-carried))
func wage(men,mix=[],location=60,discount=0.):return roundi(upkeep(men,mix,PAY,location)*(1.-discount))
func home_for(s,a):
	var best=null
	var dist=INF
	for c in s.cities.values():
		if c.side!=a.side:continue
		var d=s.point(c.p).distance_squared_to(a.pos)
		if d<dist:best=c;dist=d
	return best
func siege(s,c):
	if modern:return int(war.current(s,c)!=null)
	var force=0
	for a in s.armies.values():
		if a.side==c.side or s.at_peace(a.side,c.side) or a.retreat or a.voyage or a.grain<=0:continue
		if not s.peace.fighting(s,a.side,c.side):continue
		if a.p in s.links[c.p] or a.p==c.p:force+=a.men
	var minimum=maxi(1000,maxi(ceili(limits(c).guard*.25),ceili(c.guard*.6)))
	return 2 if force>=minimum*2 else 1 if force>=minimum else 0
func captive_cost():
	return roundi(scale.salary*.5)

func raw_ledger(s,c,staff=null):
	if staff==null:staff=court.rate(s,c.side)
	var z=limits(c)
	var stage=siege(s,c)
	var pol=politics(s,c)
	var active=governed(s,c)
	var bonus=governor_bonus(s.heroes[c.gov].wit) if active and c.type!="gate" else 0.
	var book=s.armory.civic_book(s.heroes[c.gov]) if active and c.type=="city" else null
	var ratio=clampf(float(c.pop)/z.pop,0.,1.) if z.pop>0 else 0.
	var factor=(lerpf(.7,1.,ratio/.68) if ratio<.68 else lerpf(1.,1.1,(ratio-.68)/.32))*(1.+bonus)
	if modern and c.type=="city":factor=1.+bonus
	var income=z.coin
	if modern and c.type=="city" and staff.commerce:
		var commerce=corps.db.cities[c.id].commerce
		income=roundi(c.pop*(20+12*commerce*(1.+staff.commerce))/10000.)
	var gross=roundi(income*factor*Works.factor(c,"集市")*s.armory.multiplier(book,"商书"))
	var harvest=roundi(z.crop*factor*Works.factor(c,"水利")*s.armory.multiplier(book,"农书"))
	var spring=1.
	if modern and c.type=="city":
		var season=s.season()
		harvest=roundi((250+roundi(harvest*.5))*[.75,1.05,.90,1.30][season])
		if season==1:spring=1.2
	gross=roundi(gross*(1.+staff.civil))
	harvest=roundi(harvest*(1.+staff.crop))
	var coin=roundi(gross*[1.,.7,.2][stage])
	var crop=roundi(harvest*[1.,.6,.2][stage])
	if modern and stage:
		coin=0
		crop=0
	var mouths=0 if c.type=="gate" else ceili(c.pop*(5 if modern else 2)/1000.)
	var army=ceili(c.guard*(RESERVE_FOOD if modern else scale.guardFood)*[10,13,15][stage]/10000.)
	army=roundi(army*(1.-staff.rations))
	var pay=ceili(c.guard*scale.guardPay*.001)
	var headcount=c.pool.size()
	var salary=0
	for n in c.pool:salary+=court.pay(s,n,c.gov if active else "",staff.posts)
	var custody=c.get("captives",[]).size()*captive_cost()
	var field=0
	var posted_food=0
	var posted_costs={}
	for a in s.armies.values():
		if a.side!=c.side:continue
		if a.p==c.p and s.stationed(a) and a.men>0:
			posted_costs[a.id]=field_food(a.men,a.get("mix",[]),60,staff.rations)
			posted_food+=posted_costs[a.id]
		var base=home_for(s,a)
		if base and base.p==c.p:
			field+=wage(a.men,a.get("mix",[]),rate(s,a))
			headcount+=a.names.size()
			for n in a.names:salary+=court.pay(s,n,"",staff.posts)
	field=roundi(field*(1.-staff.military))
	pay=roundi(pay*(1.-staff.military))
	return {headcount=headcount,training=1.+staff.training,resources=staff.resources,repair=staff.repair,z=z,book=book,birth_factor=spring*(1.+staff.birth)*Works.factor(c,"民居")*s.armory.multiplier(book,"民书"),stage=stage,harvest=harvest,coin=coin,crop=crop,mouths=mouths,army=army+posted_food,posted_food=posted_food,posted_costs=posted_costs,pay=pay,salary=salary,custody=custody,field=field,gold=coin-pay-salary-field-custody,food=0 if modern and stage else crop-mouths-army-posted_food,pol=pol,bonus=bonus}
# Per-turn gross city output. Each row sets the rate on the excess only.
# Rates are in tenths of a percent, including fractional food rates.
const GOLD_BANDS=[[0,0],[2000,100],[5000,200],[10000,350],[20000,500],[30000,650]]
const FOOD_BANDS=[[0,0],[4000,50],[10000,100],[20000,175],[40000,250],[60000,325]]

func progressive_loss(total,bands):
	var scaled=0
	for i in range(bands.size()-1,0,-1):
		var lower=bands[i][0]
		if total>lower:
			scaled+=(total-lower)*bands[i][1]
			total=lower
	return int(scaled/1000)

func deduct(books,plots,resource,net,loss,bands):
	var total=0
	for p in plots:total+=books[p][resource]
	var charge=progressive_loss(total,bands)
	if charge==0:return
	# Carry fractional shares across cells so the city and national totals match.
	var remainder=0
	for p in plots:
		var l=books[p]
		var share=l[resource]*charge+remainder
		var amount=int(share/total)
		remainder=share%total
		l[loss]=amount
		l[resource]-=amount
		l[net]-=amount

func accounts(s,side=null,replacement=null,opening=false,proposed=null):
	var books={}
	var groups={}
	var territories={}
	var staff={}
	for town in s.cities.values():
		var c=replacement if replacement!=null and replacement.p==town.p else town
		if side!=null and c.side!=side:continue
		if not staff.has(c.side):staff[c.side]=proposed if proposed!=null and c.side==side else court.rate(s,c.side)
		# Preserve scenario army sizes without appointing the captains.
		if opening:
			c=c.duplicate()
			c.gov=s.cfg.captains[c.id]
		var l=raw_ledger(s,c,staff[c.side])
		l.coin_loss=0
		l.crop_loss=0
		l.storage=0
		l.spoilage=0
		l.capacity=Works.storage(c)
		l.incoming=s.freight.incoming(s,c.p)
		books[c.p]=l
		if not territories.has(c.side):territories[c.side]=[]
		territories[c.side].append(c.p)
		if c.type=="city":
			if not groups.has(c.side):groups[c.side]=[]
			groups[c.side].append(c.p)
	for plots in groups.values():
		plots.sort()
		deduct(books,plots,"coin","gold","coin_loss",GOLD_BANDS)
		deduct(books,plots,"crop","food","crop_loss",FOOD_BANDS)
	if modern:
		s.raid.account(s,books,groups)
		for owner in territories:
			var plots=territories[owner]
			plots.sort()
			trim_surplus(books,plots,funds.get(owner,0),"coin","gold","storage",15000,12)
	for town in s.cities.values():
		if town.p not in books:continue
		var c=replacement if replacement!=null and replacement.p==town.p else town
		var row=books[c.p]
		row.spoilage=maxi(0,row.food-maxi(0,row.capacity-c.grain-row.incoming[4]))
		row.food-=row.spoilage
		row.decay=0
		# The siege tick is the sole owner of grain decay. Preview it once here.
		if modern and c.type=="city" and row.stage:
			row.decay=Works.decay(c,war.stock(s,c)-maxi(1,row.mouths+row.army))
	return books

# Administrative losses only absorb new surplus. Never confiscate existing savings.
func trim_surplus(books,plots,balance,source,net,loss,minimum,turns):
	if balance<=minimum:return
	var income=0
	var surplus=0
	for p in plots:
		income+=books[p][source]
		# Calculate storage losses before charging custody, even with a full treasury.
		surplus+=books[p][net]+(books[p].custody if net=="gold" else 0)
	var charge=mini(surplus,int((balance-maxi(minimum,turns*income))/10.))
	if charge<=0 or not income:return
	var carry=0
	for p in plots:
		var row=books[p]
		carry+=charge*row[source]
		row[loss]=int(carry/income)
		row[net]-=row[loss]
		carry%=income

# Signed components for the city window. Under siege the normal ledger is
# suspended and the common reserve (city plus posted units) supplies the turn.
func grain_statement(l):
	var siege_pool=modern and l.stage>0
	var raid=0 if siege_pool else l.get("raided",0)
	var production=l.crop+l.crop_loss+raid
	var reserve=l.army-l.posted_food
	if siege_pool and l.mouths+l.army==0:reserve=1
	var net=-(l.mouths+reserve+l.posted_food+l.decay) if siege_pool else l.food
	return {siege=siege_pool,labels=["停产" if siege_pool else "产粮","贪污","劫掠","居民","预备兵","驻队","霉损","仓满未入","守粮收支" if siege_pool else "预计净粮"],
		values=[production,-l.crop_loss,-raid,-l.mouths,-reserve,-l.posted_food,-l.decay,-l.spoilage,net]}

func ledger(s,c):
	return accounts(s,c.side,c)[c.p]

# A besieged gate uses its separate siege reserve and countdown.
func gate_turns(c,l):
	if c.type!="gate" or l.stage or l.food>=0:return -1
	return floori(float(c.grain)/(-l.food))

func income(s,c):
	var l=ledger(s,c)
	return [l.gold,l.food]
func food_room(c):
	return maxi(0,Works.storage(c)-c.grain)
func deposit(c,g,f):
	funds[c.side]=maxi(0,funds[c.side]+g)
	if modern and f>0:f=mini(food_room(c),f)
	c.grain=maxi(0,c.grain+f)
	return f

func free_beds(c):
	return maxi(0,limits(c).guard-c.guard)

func governed(s,c):
	return c.gov in c.pool and s.heroes.has(c.gov) and not s.heroes[c.gov].injury and s.heroes[c.gov].status not in ["阵亡","被俘","流亡"]

func governor_bonus(wit):
	return .5*pow(clampf(wit,0.,100.)*.01,2.)

func politics(s,c):
	return clampi(s.heroes[c.gov].politics,0,100) if governed(s,c) else 0

func city_focus(s,c):
	if not modern or c.type!="city":return ""
	if c.side==s.player:return c.get("focus","均衡")
	var z=limits(c)
	if s.strategy.plan(s,c.side):return s.strategy.focus(s,c,z)
	var fighting=s.cfg.starts.keys().any(func(other):return other!=c.side and other not in s.state.defeated and s.peace.fighting(s,c.side,other))
	if c.guard<z.guard*(.9 if fighting else .35):return "征兵"
	return "发展" if not fighting and c.pop<z.pop else "均衡"

# Training leaves people in the civilian population. Only enlistment moves them.
# More enlistment can only shrink available slots, including per-type limits.
func enlist(c,l,_stock,available,target,growth,reason):
	var pop=c.pop+growth
	var floor_pop=c.get("population_floor",ceili(l.z.pop*.2))
	var hi=mini(mini(target,corps.total(available)),maxi(0,pop-floor_pop))
	var lo=0
	while lo<hi:
		var n=(lo+hi+1)>>1
		if c.guard+n+l.get("incoming",[0,0,0,0])[3]<=corps.total(corps.limits_at(c.id,pop-n,c)):lo=n
		else:hi=n-1
	if not reason and target and pop<=floor_pop:reason="人口已达下限"
	return {growth=growth,net=growth-lo,men=lo,additions=[lo,0,0,0,0,0,0],reason=reason}

func population_gain(pop,cap,rate,bonus,birth_factor,mode):
	if pop>=cap or mode==2:return 0
	var recovery=minf(1.,pop/20000.)
	var expansion=.93+.26*maxf(0.,1.-absf(pop-40000.)/20000.)
	var pressure=1.-.16*pow(float(pop)/cap,2.)
	if pop>Works.POP.back():
		pressure*=float(cap-pop)/(cap-Works.POP.back())
	var base=(220.+50000.*rate)*recovery*expansion*pressure
	return mini(cap-pop,roundi(maxf(10.,base)*(1.+bonus)*birth_factor*(1.5 if mode==0 else 1.)/3.))

# Project one grade only. Governor, book and active housing stay fixed.
func development_hint(c,l):
	if c.level>=Works.POP.size():return "已达最高城级"
	var goal=Works.POP[c.level]
	if l.z.pop<goal:return "人口上限不足以晋级"
	var rate=natural_rate(corps.db.cities[c.id])
	var pop=c.pop
	var turns=0
	while pop<goal:
		pop+=population_gain(pop,l.z.pop,rate,l.bonus,l.birth_factor,0)
		turns+=1
	return "约 %d 回合升%s"%[turns,war.LABEL[c.level]]

# Trained reserves wait for garrison openings. Only deployed recruits count as soldiers.
func city_outlook(c,l,focus,reason,stock,caps):
	var d=corps.db.cities[c.id]
	var mode=["发展","均衡","征兵"].find(focus)
	var growth=population_gain(c.pop,l.z.pop,natural_rate(d),l.bonus,l.birth_factor,mode)
	if l.stage or l.get("shortage",false):growth=0
	var room=maxi(0,l.z.guard-c.guard)
	var drill=Works.factor(c,"校场")*l.get("training",1.)
	var target=roundi(c.pop*.0012*[0.,1.,2.][mode]*drill)
	var gain=roundi(l.z.guard*.020*[.5,1.,1.5][mode]*drill)
	var trained=mini(room,corps.total(c.get("trained",corps.ZERO))+(0 if reason else gain))
	var result=enlist(c,l,stock,[trained],0 if reason else target,growth,reason)
	result.rate=target
	result.trained=[trained-result.men,0,0,0,0,0,0]
	return result

func outlook(s,c,l):
	if c.type=="gate":
		return {growth=0,net=0,men=0,rate=0,additions=corps.ZERO.duplicate(),reason="围城中" if l.stage else "关隘缺粮" if l.get("shortage",false) else "兵粮须从外地运入"}
	var rate=1.+l.bonus
	var growth=mini(maxi(0,l.z.pop-c.pop),ceili(l.z.pop*.001*rate*l.birth_factor/3.))
	if modern and c.type!="city":
		var fraction=float(c.pop)/l.z.pop
		var boost=3. if fraction<.3 else 2. if fraction<.5 else 1.5 if fraction<.7 else 1. if fraction<.9 else .5
		growth=mini(maxi(0,l.z.pop-c.pop),ceili(growth*boost))
	var refill=roundi(c.pop*.0005*rate*Works.factor(c,"校场")*l.get("training",1.))
	var additions=corps.ZERO.duplicate()
	var caps=corps.limits(c)
	var stock=corps.sync(c)
	var reason="围城中" if l.stage else "本城缺粮" if l.get("shortage",false) else "欠饷" if l.get("unpaid",false) else ""
	var focus=city_focus(s,c)
	if focus:return city_outlook(c,l,focus,reason,stock,caps)
	if not reason:
		additions[0]=mini(refill*4,maxi(0,l.z.guard-c.guard))
	if l.stage or l.get("shortage",false):growth=0
	var result=enlist(c,l,stock,additions,corps.total(additions),growth,reason)
	result.rate=refill
	return result

# Carried grain can pay only its own squad's ration outside a siege.
func shortage(s,c,l,food):
	if food>=0 or (modern and l.stage):return false
	if modern and c.type=="city":
		for id in l.posted_costs:
			food+=mini(l.posted_costs[id],s.armies[id].grain)
	return food<0

func famine_loss(c,days):
	var tier=2 if days>=6 else 1 if days>=3 else 0
	var guard=ceili(c.guard*[5,10,15][tier]/100.)
	var pop=mini(maxi(0,c.pop-c.get("population_floor",0)),ceili(c.pop*[0,5,10][tier]/1000.))
	var spirit=mini(maxi(0,c.spirit-20),[10,15,20][tier])
	return {days=days,guard=guard,pop=pop,spirit=spirit,wall=mini(c.wall,[0,3,5][tier])}

func famine_lines(c,preview):
	var last=c.get("famine",{})
	var next=preview.get("famine",{})
	if not last and not next:return []
	var title="连续断粮 %d 回合"%last.days if last else "下轮预计断粮"
	var actual="本轮 兵−%d 人口−%d"%[last.guard,last.pop] if last else "本轮无断粮损失"
	var future="下轮 兵−%d 人口−%d"%[next.guard,next.pop] if next else "下轮预计恢复供粮"
	return [title,actual,future]

func forecast(s,c):
	var books=accounts(s,c.side,c)
	var l=books[c.p]
	var money=funds[c.side]
	var food=c.grain+l.food
	for other in s.cities.values():
		if other.side!=c.side:continue
		var b=books[other.p]
		money+=b.gold
	l.unpaid=money<0
	l.shortage=shortage(s,c,l,food)
	var result=outlook(s,c,l)
	result.shortage=l.shortage
	if modern and c.type=="city" and l.shortage:
		result.famine=famine_loss(c,c.get("famine",{}).get("days",0)+1)
		result.net-=result.famine.pop
	return result

func payroll(s,side):
	return s.state.get("payroll",{}).get(side,{days=0,gap=0,rate=0,morale=0,reserve=0,posted=0,field=0})

func payroll_summary(w):
	return "欠饷第%d轮，缺%d金 · 逃兵%d%%，士气−%d · 预备兵%d 驻队%d 野外%d"%[w.days,w.gap,w.rate,w.morale,w.reserve,w.posted,w.field]

func settle_payroll(s,balance):
	var results={}
	for side in balance:
		var old=payroll(s,side).days
		var days=old+1 if balance[side]<0 else 0
		var tier=mini(days,3)
		results[side]={days=days,gap=maxi(0,-balance[side]),rate=int(rules.arrears.desertPercent[tier]),morale=int(rules.arrears.moraleLoss[tier]),reserve=0,posted=0,field=0}
		if old and not days and side==s.player:
			s.bulletin(s.home(),"军饷","本轮军饷发足，连续欠饷已清零")
	s.state.payroll=results
	# Count each formation once, independent of its payroll city and location.
	for c in s.cities.values():
		var w=results[c.side]
		if not w.days:continue
		var loss=ceili(c.guard*w.rate/100.)
		c.guard-=loss
		w.reserve+=loss
		c.spirit=maxi(20,c.spirit-w.morale)
		corps.sync(c)
	for a in s.armies.values():
		var w=results[a.side]
		if not w.days:continue
		var loss=mini(maxi(0,a.men-1),ceili(a.men*w.rate/100.))
		a.men-=loss
		a.morale=maxi(10,a.morale-w.morale)
		corps.sync(a)
		s.trim_grain(a)
		if s.stationed(a):w.posted+=loss
		else:w.field+=loss
	if not s.player:return
	var own=results[s.player]
	if own.days:s.bulletin(s.home(),"欠饷",payroll_summary(own))

# The local ledger already charges the full demand. Allocate only its uncovered
# part, first to squads able to cover it themselves. No cross-squad transfers.
func posted_stores(s,l):
	var stores={}
	for id in l.posted_costs:stores[id]=s.armies[id].grain
	return stores

func posted_draw(costs,stores,gap):
	var due={}
	if gap<=0:return due
	var ids=costs.keys()
	ids.sort()
	for covered in [true,false]:
		var weights={}
		var total=0
		for id in ids:
			var own=mini(costs[id],stores[id])
			weights[id]=own if covered else costs[id]-own
			total+=weights[id]
		var left=mini(gap,total)
		gap-=left
		for id in ids:
			if not left:break
			var part=int(left*weights[id]/total)
			due[id]=due.get(id,0)+part
			left-=part
			total-=weights[id]
		if not gap:break
	return due

# Return only squads with at most two rounds left at today's rates. Simulate
# the whole garrison so the same grain cannot be promised to multiple squads.
func posted_warnings(s,c,l):
	var warnings={}
	var flow=l.food
	if flow>=0:return warnings
	var stock=c.grain
	var stores=posted_stores(s,l)
	for turn in 3:
		stock+=flow
		var draw=posted_draw(l.posted_costs,stores,-stock)
		stock=maxi(0,stock)
		for id in draw:
			var cost=l.posted_costs[id]
			var missing=draw[id]-stores[id]
			stores[id]=maxi(0,-missing)
			if missing>0 and not warnings.has(id) and (turn<2 or missing==cost):
				warnings[id]=cost*(turn+1)-missing
	return warnings

# Resolve national balances before applying growth or shortages.
func close_books(s):
	var books=accounts(s)
	if modern:s.raid.settle(s,books)
	var balance=funds.duplicate()
	var supplies={}
	for c in s.cities.values():
		var l=books[c.p]
		balance[c.side]+=l.gold
		supplies[c.p]=c.grain+l.food
		if supplies[c.p]<0 and l.posted_food and not (modern and l.stage):
			l.posted_draw=posted_draw(l.posted_costs,posted_stores(s,l),-supplies[c.p])
		l.shortage=shortage(s,c,l,supplies[c.p])
		c.grain=maxi(0,supplies[c.p])
	for side in balance:funds[side]=maxi(0,balance[side])
	settle_payroll(s,balance)
	for c in s.cities.values():
		books[c.p].unpaid=balance[c.side]<0
	return books

func collect(s,c,l):
	var forecast=outlook(s,c,l)
	if forecast.has("trained"):c.trained=forecast.trained
	c.pop+=forecast.net
	c.guard+=forecast.men
	if not l.stage and not l.shortage:corps.produce(c,l.bonus,l.incoming,l.resources)
	corps.refresh(c)
	if modern:
		war.update(c)
		if not l.stage and not (l.shortage and c.type=="city"):
			# Carry sub-point repair across turns so +30% is 13 HP per two turns.
			var due=5.*(1.+l.repair)+c.get("repair_fraction",0.)
			var repair=clampi(floori(due+.000001),0,maxi(0,mini(limits(c).wall-c.wall,int(funds[c.side]/10))))
			if repair>0 and c.wall+repair<limits(c).wall and l.repair>0.:c.repair_fraction=maxf(0.,due-floori(due+.000001))
			else:c.erase("repair_fraction")
			c.wall+=repair
			funds[c.side]-=repair*10
	elif not l.stage:c.wall=mini(l.z.wall,c.wall+4+int(l.pol/25))
	if modern and c.type=="city":
		if l.shortage:
			var loss=famine_loss(c,c.get("famine",{}).get("days",0)+1)
			c.famine=loss
			c.spirit-=loss.spirit
			c.guard-=loss.guard
			c.pop-=loss.pop
			c.wall-=loss.wall
			corps.sync(c)
			war.update(c)
			if c.side==s.player and loss.days in [1,3,6]:
				s.bulletin(c.p,"断粮","%s连续断粮%d回合，损失预备兵%d、人口%d，请运粮或驱逐劫掠军"%[c.title,loss.days,loss.guard,loss.pop])
			return
		c.erase("famine")
	if l.shortage:
		c.spirit=maxi(20,c.spirit-10)
		c.guard-=ceili(c.guard*.025)
		corps.sync(c)
	elif not l.unpaid:c.spirit=mini(90,c.spirit+3)

func defenders(s,c,exclude=""):
	if c.has("roster"):return c.roster.duplicate()
	var ready=c.pool.filter(func(n):return not s.heroes[n].injury and s.heroes[n].status not in ["阵亡","被俘"])
	ready.sort_custom(func(a,b):return s.heroes[a].lead>s.heroes[b].lead)
	var names=[]
	for n in c.leaders+ready:
		if n!=exclude and n in ready and n not in names and names.size()<3:names.append(n)
	return names
func line(s,c):
	var ns=defenders(s,c)
	var men=mini(c.guard,s.capacity(ns) if ns else 500)
	if c.get("squads",[]):men=c.guard
	var k=s.growth.best(s,ns)
	var force=s.power(ns,men,c.spirit)*corps.weight(c,self,"power")*((1.+war.bonus(c)) if modern else (1.+c.wall*.004)*(1.+perk(c,"城防")*.01))
	return {names=ns,men=men,plan=k,power=force*Works.tower_factor(c)}
func assault_weight(mix,wall):
	var sum=0.
	for i in 7:
		var k=0 if wall and i in [4,5] else i
		sum+=mix[i]*scale.units[corps.K[k]].power
	return sum/maxi(1,corps.total(mix))

func army_force(s,a,c=null,breached=false):
	var factor=corps.weight(a,self,"power") if a.has("mix") else scale.units[a.kind].power
	if c and c.get("wall",0)>0 and not breached and a.has("mix"):factor=assault_weight(a.mix,true)
	if c and c.type=="port" and a.kind=="水军":factor=1.2
	if not c and s.raid.active(s,a):factor*=.8
	return s.power(a.names,a.men,a.morale)*factor*(1.-.1*a.get("rush",0) if c else 1.)
func odds(force,defense,attackers,defending):
	if defending==0:return 100
	if attackers*10<defending:return 0
	return clampi(roundi(100.*force/maxf(1.,force+defense)),1,99)
func assault(s,c,a,plan,manual={}):
	var pre_attacker=s.muster.troop(s,a) if not manual else []
	var pre_guard=s.muster.troop(s,c) if not manual else []
	var before=c.guard
	var total=a.men
	var wall=c.wall
	var rounds=0
	var names=[]
	var original_pool=c.pool.duplicate()
	var removed=[]
	var notes=[]
	var first=line(s,c)
	while c.guard>0 and a.men>0:
		var d=line(s,c)
		for n in d.names:
			if n not in names:names.append(n)
		var win=false
		var harm=0
		if manual.get("rounds",[]):
			var row=manual.rounds[rounds]
			harm=row.kill
			a.men-=row.lost
			win=harm==d.men
		elif manual:
			win=manual.win
			harm=manual.kill
			a.men-=manual.lost
			d.men=before
		else:
			var strike=army_force(s,a,c,rounds>0)*s.growth.factor(plan)
			var chance=odds(strike,d.power*s.growth.factor(d.plan),a.men,d.men)
			win=chance>=80 or s.rng.randi_range(1,100)<=chance
			var tiny=chance==0
			var loss=mini(a.men-1,ceili(d.men*s.rng.randf_range(.15,.31))) if win else ceili(a.men*s.rng.randf_range(.4,.75))
			harm=d.men if win else 0 if tiny else mini(d.men-1,ceili(a.men*s.rng.randf_range(.12,.26)*s.growth.loss(d.plan)))
			a.men-=mini(a.men-int(win),ceili(loss*s.growth.loss(plan)))
		c.guard-=harm
		if harm>0:
			if not modern:c.wall=maxi(0,c.wall-mini(35,ceili(60.*harm/maxi(1,limits(c).guard))))
			for n in d.names:s.heroes[n].energy=maxi(mini(10,s.heroes[n].energy),s.heroes[n].energy-12)
		rounds+=1
		notes.append("%d轮  守军 %d  损 %d"%[rounds,d.men,harm])
		if not win:break
		if c.guard>0:
			# Rear ranks relieve exhausted officers before the next wave.
			for n in d.names:
				if c.pool.has(n):c.pool.erase(n);removed.append(n)
			if defenders(s,c).is_empty():
				c.pool.append_array(removed)
				removed=[]
			a.morale=maxi(20,a.morale-4)
		if rounds>=12 and not manual:break
	c.pool.assign(original_pool)
	var won=c.guard==0 and not manual.get("wall_held",false)
	s.growth.battle(s,names,not won)
	s.growth.battle(s,a.names,won)
	for n in a.names:s.heroes[n].energy=maxi(mini(10,s.heroes[n].energy),s.heroes[n].energy-16*maxi(1,rounds))
	if won:
		c.leaders=[]
		c.spirit=70
	var impact=""
	var captives=manual.get("prisoners",{})
	if not manual and before>0 and total>0:
		if won:captives=Prisoners.duel(pre_guard,before-c.guard,total-a.men)
		else:
			captives=Prisoners.duel(pre_attacker,total-a.men,before-c.guard)
			a.men=0
	# Waves and roll-only battles applied gross losses. Other modes already
	# carry net losses from the validated battle ticket.
	if captives and (not manual or manual.get("rounds",[])):
		if won:a.men+=captives.main_recovered
		else:c.guard+=captives.main_recovered
	# Automatic waves record actual combat losses. Remove routed troops
	# only after the final wave, so the per-wave casualty ledger stays true.
	if manual.get("rounds",[]) and not won and captives:a.men=0
	if modern and before:
		var deaths=total-a.men+before-c.guard
		for row in manual.get("aids",[]):deaths+=row.get("loss",0)
		# Captured soldiers leave the loser but do not count as deaths.
		deaths-=captives.get("total",manual.get("captured_total",0))
		impact=war.damage(s,c,a,won,maxi(0,deaths))
	a.erase("rush")
	return {prisoners=captives,impact=impact,win=won,own=total,other=before,lost=total-a.men,kill=before-c.guard,foes=names,waves=rounds,wall_loss=wall-c.wall,detail="  /  ".join(notes),reserve=before-first.men}
