extends RefCounted
var sites=JSON.parse_string(FileAccess.get_file_as_string("res://data/cities.json"))
var scale=JSON.parse_string(FileAccess.get_file_as_string("res://data/city_rules.json"))
var rules=JSON.parse_string(FileAccess.get_file_as_string("res://data/rules.json"))
var funds={}
var corps=preload("res://game/corps.gd").new()
func setup(c):
	c.progress=clampi(int(c.get("progress",0)),0,threshold(c)-1) if c.level<sites[c.id].maxLevel else 0
	if not c.has("works"):
		c.works={}
		for b in c.built:
			var key={"矿场":"市集","烽火台":"城墙","营寨":"民居"}.get(b,b)
			c.works[key]=c.works.get(key,0)+1
		c.built=c.works.keys()
		c.leaders=[]
		c.drill={}
		c.gear={"骑兵":0,"重步兵":0}
		c.spirit=90
	if not c.gear.has("水军"):c.gear["水军"]=0

func perk(c,k):
	var p=sites[c.id]
	return int(p.bonus) if p.effect==k else 0
func lv(c,k):return int(c.works.get(k,0))
func limits(c):
	var q=scale.levels[c.level-1]
	var p=sites[c.id]
	var z={}
	for k in q:z[k]=int(q[k])
	if c.type!="city":
		var port=c.type=="port"
		z.pop=(10000 if port else 5000)*c.level
		z.guard=(5000 if port else 8000)+2000*(c.level-1)
		z.staff=3+c.level
		z.slots=2+c.level
	z.guard=mini(10000,roundi(z.guard*(1.+.2*lv(c,"兵营"))))
	z.coin=roundi(z.coin*p.trade*.01*(1.+.1*lv(c,"市集")))
	z.crop=roundi(z.crop*p.farm*.01*(1.+.1*lv(c,"农田")))
	z.store=roundi(z.store*(1.+.25*lv(c,"粮仓")+.01*perk(c,"粮仓")))
	z.pop=roundi(z.pop*(1.+.01*perk(c,"人口容量")))
	z.wall=150+25*lv(c,"城墙")
	return z
func build_issue(c,b):
	if not b in scale.buildings:return "无此设施"
	if b=="船坞" and c.type!="port":return "仅港口可建"
	if lv(c,b)>=mini(c.level,3):return "已达本级上限"
	if not lv(c,b) and c.works.size()>=limits(c).slots:return "建筑槽已满"
	if funds[c.side]<price(c,b):return "国库不足"
	return ""
func price(c,b):return int(scale.buildings[b].cost)*(1+lv(c,b))
func build(c,b):
	if build_issue(c,b):return false
	funds[c.side]-=price(c,b)
	if not lv(c,b):c.built.append(b)
	c.works[b]=lv(c,b)+1
	if b=="城墙":c.wall+=25
	return true
func ship(c):return roundi(450*(1.-.01*perk(c,"造船折扣")-.15*lv(c,"船坞")))
func devcost(c,k):return roundi(250*(1.-.01*perk(c,{"农业":"垦田折扣","商业":"通商折扣"}.get(k,"无"))))
func extra(c,k,n):
	var factor=sites[c.id].horse*.01*(1.-.15*lv(c,"马场")) if k in ["骑兵","轻骑兵","重骑兵"] else 1.
	if k=="水军":factor=sites[c.id].navy*.01
	return roundi(n*scale.units[k].extra*.001*factor)
func fee(c,k,n):return extra(c,k,maxi(0,n-c.gear.get(k,0)))
func take(c,k,n):
	c.guard-=n
	if k in c.gear:c.gear[k]=maxi(0,c.gear[k]-n)
	# The city retains spare equipment when trained soldiers transfer to another branch.
func ration(a):return ceili(a.men*(corps.weight(a,self,"food") if a.has("mix") else scale.units[a.kind].food)*.001)
func cost(c,k):return roundi(300*(1.-.01*perk(c,"征兵折扣")))+extra(c,k,500)
func duration(c,k):return maxi(1,int(scale.units[k].drill)-lv(c,"兵营"))
func block(c,k):
	if c.drill:return "已有新兵在训"
	var idx=corps.K.find(k)
	if idx>=0 and corps.sync(c)[idx]+500>corps.limits(c)[idx]:return "本地"+k+"招募额度不足"
	if c.guard+500>limits(c).guard:return "驻军余量不足 500"
	if c.pop<2000 or c.order<25:return "人口不足 2000 或治安低于 25"
	if funds[c.side]<cost(c,k):return "国库还差 %d 金"%(cost(c,k)-funds[c.side])
	if c.food<300:return "本城还差 %d 粮"%(300-c.food)
	return ""
func train(c,k):
	if block(c,k):return false
	funds[c.side]-=cost(c,k)
	c.food-=300
	c.pop-=500
	c.order-=4
	c.drill={kind=k,left=duration(c,k)}
	c.work="征兵"
	return true
func advance_training(c):
	if not c.drill:return
	c.drill.left-=1
	if c.drill.left<=0:
		var k=c.drill.kind
		var idx=corps.K.find(k)
		corps.sync(c)[maxi(0,idx)]+=500
		c.guard+=500
		if k in c.gear:c.gear[k]+=500
		c.drill={}
func discharge(c):
	var n=mini(500,c.guard)
	if n<=0:return false
	c.guard-=n
	corps.sync(c)
	c.pop+=mini(maxi(0,limits(c).pop-c.pop),int(n*.8))
	return true
func home_for(s,a):
	var best=null
	var dist=INF
	for c in s.cities.values():
		if c.side!=a.side:continue
		var d=s.point(c.p).distance_squared_to(a.pos)
		if d<dist:best=c;dist=d
	return best
func siege(s,c):
	var force=0
	for a in s.armies.values():
		if a.side==c.side or a.retreat or a.voyage or a.grain<=0:continue
		if a.p in s.links[c.p] or a.p==c.p:force+=a.men
	var minimum=maxi(1000,maxi(ceili(limits(c).guard*.25),ceili(c.guard*.6)))
	return 2 if force>=minimum*2 else 1 if force>=minimum else 0
func ledger(s,c):
	var z=limits(c)
	var p=sites[c.id]
	var stage=siege(s,c)
	var pol=s.heroes[c.gov].politics if c.gov in c.pool and not s.heroes[c.gov].injury else 40
	var common=(.5+.005*c.order)*(.8+.004*pol)
	var tax=rules.tax[c.tax]
	var gross=mini(z.coin,roundi(c.pop*.01*c.trade/60.*common*tax*p.trade*.01*(1+.1*lv(c,"市集"))))
	var harvest=mini(z.crop,roundi(c.pop*.02*c.farm/60.*common*p.farm*.01*(1+.1*lv(c,"农田"))))
	var coin=roundi(gross*[1.,.7,.2][stage])
	var crop=roundi(harvest*[1.,.6,.2][stage])
	var mouths=ceili(c.pop*scale.foodPerThousand*.001)
	var ratio=float(c.guard)/z.guard
	var excess=4 if ratio>2. else 3 if ratio>1.5 else 2 if ratio>1.2 else 1 if ratio>1 else 0
	var army=ceili(c.guard*scale.guardFood*.001*[1.,1.3,1.8,2.5,4.][excess]*[1.,1.3,1.5][stage])
	var pay=ceili(c.guard*scale.guardPay*.001)
	var salary=c.pool.size()*int(scale.salary)
	var field=0
	var posted_food=0
	for a in s.armies.values():
		if a.side!=c.side:continue
		if a.p==c.p and s.stationed(a):posted_food+=ration(a)
		var base=home_for(s,a)
		if base and base.p==c.p:
			field+=ceili(a.men*(corps.weight(a,self,"pay") if a.has("mix") else scale.units[a.kind].pay)*.001)
			salary+=a.names.size()*int(scale.salary)
	return {z=z,stage=stage,coin=coin,crop=crop,mouths=mouths,army=army+posted_food,posted_food=posted_food,pay=pay,salary=salary,field=field,excess=excess,gold=coin-pay-salary-field,food=crop-mouths-army-posted_food,pol=pol}
func income(s,c):
	var l=ledger(s,c)
	return [l.gold,l.food]
func deposit(c,g,f):
	var z=limits(c)
	funds[c.side]=maxi(0,funds[c.side]+g)
	c.food=maxi(0,mini(maxi(c.food,z.store),c.food+f))
func threshold(c):
	return int(scale.development.pointsPerLevel)*c.level

func upgrade_cost(c):
	return ceili(float(threshold(c)-c.progress)*int(scale.development.goldPerLevel)*c.level/threshold(c))

func promote(s,c):
	c.level+=1
	c.progress=0
	c.wall=mini(limits(c).wall,c.wall+12)
	s.revision+=1

func free_beds(c):
	return maxi(0,limits(c).guard-c.guard-(500 if c.drill else 0))

# Shared by the city forecast and settlement. Positive migration is split before the population cap.
func governed(s,c):
	return c.gov in c.pool and s.heroes.has(c.gov) and s.heroes[c.gov].status not in ["阵亡","被俘","流亡"]

func outlook(s,c,l):
	var shortage=c.food+l.food<0
	var penalty=[0,0,2,4,7][l.excess]+maxi(0,c.pool.size()-l.z.staff)
	var order=clampi(c.order+(-5 if shortage else [3,1,-2][c.tax])-penalty,0,100)
	var change=(order-32)*[1.55,1.,.45][c.tax]
	if change>0:change=(change+5*s.growth.civic(s,c))*(1+.2*lv(c,"民居")+.01*perk(c,"人口增长"))
	var result={order=order,growth=int(change),points=0,men=0,reason=""}
	if not governed(s,c):
		result.growth=mini(0,result.growth)
		result.reason="太守空缺，任命后恢复发展"
	elif l.stage:result.reason="围城中"
	elif shortage or l.get("unpaid",funds[c.side]+l.gold<0):result.reason="缺粮或欠饷"
	elif order<33:result.reason="治安过低"
	if result.reason:return result
	if c.level<sites[c.id].maxLevel:
		result.points=int(result.growth>0 or c.pop>=l.z.pop)+int(l.gold>0)+int(l.food>0)
	if free_beds(c)==0:result.reason="驻军已满或已预留训练名额"
	elif l.gold<=0 or l.food<=0:result.reason="金粮须均有净收入"
	else:
		result.men=mini(free_beds(c),mini(int(change*.5),c.level*int(scale.development.volunteersPerLevel)))
		if not result.men:result.reason="新增人口不足"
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
		if s.stationed(a):w.posted+=loss
		else:w.field+=loss
	var own=results[s.player]
	if own.days:s.bulletin(s.home(),"欠饷",payroll_summary(own))

# Pool taxes and payroll before any city can spend on its own policy.
func close_books(s):
	var books={}
	var balance=funds.duplicate()
	for c in s.cities.values():
		var l=ledger(s,c)
		books[c.p]=l
		balance[c.side]+=l.gold
	for side in balance:funds[side]=maxi(0,balance[side])
	settle_payroll(s,balance)
	for c in s.cities.values():
		books[c.p].unpaid=balance[c.side]<0
	return books

func collect(s,c,book=null):
	var l=ledger(s,c) if book==null else book
	var forecast=outlook(s,c,l)
	var shortfall=maxi(0,-(c.food+l.food))
	var unpaid=l.get("unpaid",funds[c.side]+l.gold<0)
	deposit(c,l.gold if book==null else 0,l.food)
	c.spirit=clampi(c.spirit+(-10 if shortfall else 0 if unpaid else 3),20,90)
	c.order=forecast.order
	if shortfall:
		var gap=float(shortfall)/maxi(1,l.mouths+l.army)
		c.pop=maxi(0,c.pop-ceili(c.pop*.03*gap))
		c.guard=maxi(0,c.guard-ceili(c.guard*.03*gap))
	else:
		c.pop=clampi(c.pop+forecast.growth-forecast.men,0,maxi(l.z.pop,c.pop))
		c.guard+=forecast.men
		corps.sync(c)
	c.progress+=forecast.points
	if c.progress>=threshold(c) and c.level<sites[c.id].maxLevel:
		promote(s,c)
		if c.side==s.player:s.bulletin(c.p,"内政","%s 自然升至 %d 级"%[c.title,c.level])
	c.guard=maxi(0,c.guard-ceili(c.guard*[0.,0.,.01,.03,.05][l.excess]))
	if c.side==s.player and shortfall:s.bulletin(c.p,"民生",c.title+" 缺粮，人口流失")
	corps.sync(c)
	advance_training(c)

func defenders(s,c):
	var ready=c.pool.filter(func(n):return not s.heroes[n].injury and s.heroes[n].status not in ["阵亡","被俘"])
	ready.sort_custom(func(a,b):return s.heroes[a].command>s.heroes[b].command)
	var names=[]
	for n in c.leaders+ready:
		if n in ready and n not in names and names.size()<3:names.append(n)
	return names
func line(s,c):
	var ns=defenders(s,c)
	var men=mini(c.guard,s.capacity(ns) if ns else 500)
	var k=s.growth.best(s,ns)
	var force=s.power(ns,men,c.spirit)*corps.weight(c,self,"power")*(1.+c.wall*.004)*(1.+perk(c,"城防")*.01)
	return {names=ns,men=men,plan=k,power=force}
func army_force(s,a,c=null):
	var factor=corps.weight(a,self,"power") if a.has("mix") else scale.units[a.kind].power
	if c and c.type=="port" and a.kind=="水军":factor=1.2
	return s.power(a.names,a.men,a.morale)*factor
func odds(force,defense,attackers,defending):
	if defending==0:return 100
	if attackers*10<defending:return 0
	return clampi(roundi(100.*force/maxf(1.,force+defense)),1,99)
func assault(s,c,a,plan,manual={}):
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
			var strike=army_force(s,a,c)*s.growth.factor(plan)
			var chance=odds(strike,d.power*s.growth.factor(d.plan),a.men,d.men)
			win=s.rng.randi_range(1,100)<=chance
			var tiny=chance==0
			var loss=mini(a.men-1,ceili(d.men*s.rng.randf_range(.15,.31))) if win else ceili(a.men*s.rng.randf_range(.4,.75))
			harm=d.men if win else 0 if tiny else mini(d.men-1,ceili(a.men*s.rng.randf_range(.12,.26)*s.growth.loss(d.plan)))
			a.men-=ceili(loss*s.growth.loss(plan))
		c.guard-=harm
		if harm>0:
			c.wall=maxi(0,c.wall-mini(35,ceili(60.*harm/limits(c).guard)))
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
		if rounds>=12:break
	c.pool.assign(original_pool)
	var won=c.guard==0
	s.growth.battle(s,names,not won)
	s.growth.battle(s,a.names,won)
	for n in a.names:s.heroes[n].energy=maxi(mini(10,s.heroes[n].energy),s.heroes[n].energy-16*maxi(1,rounds))
	if won:
		c.leaders=[]
		c.pop+=500 if c.drill else 0
		c.drill={}
		c.spirit=70
	return {win=won,own=total,other=before,lost=total-a.men,kill=before-c.guard,foes=names,waves=rounds,wall_loss=wall-c.wall,detail="  /  ".join(notes),reserve=before-first.men}

func train_local(c):
	for i in ([4,5,2,3,1,6,0] if corps.db.cities[c.id].horses>=2 else [2,3,1,6,0]):
		if train(c,corps.K[i]):return true
	return false
