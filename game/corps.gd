extends RefCounted
const Works=preload("res://game/strategy/construction.gd")
const K=["民兵","盾兵","枪兵","弓箭兵","轻骑兵","重骑兵","投石兵"]
const ZERO=[0,0,0,0,0,0,0]
var db=JSON.parse_string(FileAccess.get_file_as_string("res://data/legions.json"))
func total(v):return int(v.reduce(func(a,b):return a+b,0))
func add(a,b,k=1):
	var out=ZERO.duplicate()
	for j in 7:out[j]=int(a[j]+k*b[j])
	return out
func portion(v,n):
	var out=ZERO.duplicate()
	var base=total(v)
	if base<=0:out[0]=n;return out
	var left=n
	for j in 7:
		out[j]=roundi(float(v[j])*left/maxi(1,base))
		left-=out[j]
		base-=v[j]
	return out
# One training capacity, independent of the composition selected later.
func limits(c):
	return limits_at(c.id,c.pop,c)
const GATE_GARRISON=7000
func limits_at(_id,pop,town=null):
	if town!=null and town.get("type","")=="gate":return [GATE_GARRISON,0,0,0,0,0,0]
	return [floori(pop*.085),0,0,0,0,0,0]
const Terrain=preload("res://game/shared/terrain.gd")
func pace(mix):
	return int(Terrain.score(mix,0))

func aptitude(s,n):
	var generic={"统御":[100,60,65,50,45,25,15],"骁勇":[100,50,60,35,75,55,0],"筹谋":[100,40,55,75,25,10,40],"治政":[100,45,50,60,20,10,25]}
	return db.officers.get(n,generic[s.growth.profile(n).skill]).duplicate()

func command_types(s,n):
	var scores=aptitude(s,n)
	var lead=s.heroes[n].lead if n in s.heroes else s.growth.profile(n).base[1]
	var kinds=[]
	for i in 7:
		if scores[i]>0:kinds.append(i)
	kinds.sort_custom(func(a,b):return scores[a]>scores[b] or (scores[a]==scores[b] and a<b))
	var limit=1
	for threshold in [50,70,80,85,90,95]:
		if lead>=threshold:limit+=1
	kinds.resize(mini(kinds.size(),limit))
	kinds.sort()
	return kinds

func mastery(s,n):
	var scores=aptitude(s,n)
	var bonus=ZERO.duplicate()
	for k in range(1,7):bonus[k]=mini(4,int(scores[k]/20))*5
	return bonus

func rating(s,n):
	var z=aptitude(s,n)
	for j in 7:
		if j==6:z[j]=floori(s.heroes[n].command*z[j]*.01)
		elif z[j]>0:z[j]=s.heroes[n].command
	return z
func cap(s,names):
	var z=ZERO.duplicate()
	for n in names:z=add(z,rating(s,n))
	return z
# Residual paths can move a generalist's assignment to a specialist.
func allocate(s,names,stock,goal,reinforce=[]):
	var end=8+names.size()
	var graph=[]
	for i in end+1:
		var row=[]
		row.resize(end+1)
		row.fill(0)
		graph.append(row)
	for j in 7:graph[0][1+j]=stock[j]
	for i in names.size():
		var z=rating(s,names[i])
		for j in 7:graph[j+1][8+i]=z[j]
		graph[8+i][end]=s.heroes[names[i]].command
	# Assign survivors first. Extra paths can reroute an officer's assignments
	# but cannot evict a soldier who was already in the formation.
	var left=goal
	if reinforce:
		var existing=total(stock)
		if existing>goal or augment(graph,end,existing)>0:return stock.duplicate()
		left-=existing
		for j in 7:graph[0][1+j]+=reinforce[j]
	augment(graph,end,left)
	var result=ZERO.duplicate()
	for j in 7:result[j]=graph[j+1][0]
	return result

func augment(graph,end,left):
	while left>0:
		var prev={0:-1}
		var q=[0]
		while q and not prev.has(end):
			var u=q.pop_front()
			for v in ([2,3,4,5,6,7,1] if u==0 else range(1,end+1)):
				if graph[u][v]>0 and not prev.has(v):
					prev[v]=u
					q.append(v)
		if not prev.has(end):break
		var f=left
		var k=end
		while k!=0:
			f=mini(f,graph[prev[k]][k])
			k=prev[k]
		k=end
		while k!=0:
			graph[prev[k]][k]-=f
			graph[k][prev[k]]+=f
			k=prev[k]
		left-=f
	return left

func issue(s,names,v,stock):
	if not names:return "请选择武将"
	if total(v)>s.capacity(names):return "超过总统军额度"
	var z=cap(s,names)
	for i in 7:
		if v[i]<0 or v[i]>stock[i]:return K[i]+"兵源不足"
		if v[i]>z[i]:
			if not z[i]:return "所选武将不能统领"+K[i]
			return K[i]+"可带 %d 人"%z[i]
	if total(allocate(s,names,v,total(v)))!=total(v):return "同一武将的统军额度被占用，请调整兵种"
	return ""
func sync(o):
	var town=o.has("guard")
	if town and o.has("material") and not o.has("squads") and not o.has("roster"):return refresh(o)
	var n=o.guard if town else o.men
	if not o.has("mix"):
		o.mix=ZERO.duplicate()
		if town:
			var z=limits(o)
			var target=portion(z,n)
			o.mix=target
		else:o.mix[0]=n
	var delta=n-total(o.mix)
	if delta<0:o.mix=portion(o.mix,n)
	elif delta>0:
		var j=0
		if town:
			var z=limits(o)
			for i in 7:
				if z[i]>=o.mix[i]+delta and o.mix[i]*z[j]<o.mix[j]*z[i]:j=i
		o.mix[j]+=delta
	return o.mix
# c.guard is the single pool. c.mix is a temporary defensive allocation only.
const MATERIAL=["战马","铁","木材"]
const NEED=[[0,0,0],[0,10,0],[0,3,7],[0,0,10],[10,0,0],[10,12,0],[0,0,30]]
const REFUND=[90,80,70]
func base_depot(c):
	if c.type=="gate":return [3000,10000,15000]
	if c.type=="port":return [3000,7000,12000]
	var lv=clampi(c.level,1,5)
	return [1200+600*lv,2500+1500*lv,4000+2500*lv]

func depot(c):
	var base=base_depot(c)
	if c.type!="city":return base
	var d=db.cities[c.id]
	return [Works.specialized(base[0],d.horses,Works.factor(c,"马厩")),
		Works.specialized(base[1],d.iron,Works.factor(c,"铁匠铺")),Works.specialized(base[2],d.wood)]

func output(c,bonus=0.):
	if c.type=="gate":return [0,0,0]
	return yield_at_site(c,bonus)

# Opening stores and legacy inventory migration are one-off allocations.
func yield_at_site(c,bonus=0.):
	var d=db.cities[c.id]
	var f=clampf(float(c.pop)/60000.,.25,1.3)*(1.+bonus)
	return [roundi(d.horses*44*f*Works.factor(c,"马厩")),roundi(d.iron*70*f*Works.factor(c,"铁匠铺")),roundi(d.wood*110*f)]

func cost(v):
	var price=[0,0,0]
	for k in 7:
		if v[k]:
			for j in 3:price[j]+=NEED[k][j]*v[k]
	for j in 3:price[j]=ceili(price[j]/10.)
	return price

func recover_material(c,v):
	var price=cost(v)
	var cover=depot(c)
	for j in 3:
		var amount=floori(price[j]*REFUND[j]/100.)
		c.material[j]+=mini(amount,maxi(0,cover[j]-c.material[j]))

func prepare(c,migrate=false):
	if not c.has("material"):
		c.material=[0,0,0]
		var y=yield_at_site(c)
		var cap_=depot(c)
		for j in 3:c.material[j]=mini(cap_[j],y[j]*8)
		if migrate and c.has("mix"):
			var issued=cost(c.mix)
			for j in 3:c.material[j]=maxi(c.material[j],issued[j])
	refresh(c)

func produce(c,bonus,booked=[0,0,0]):
	var y=output(c,bonus)
	var cap_=depot(c)
	for j in 3:c.material[j]+=mini(y[j],maxi(0,cap_[j]-c.material[j]-booked[j]))

func max_kind(m,k,n):
	for j in 3:
		if NEED[k][j]:n=mini(n,floori(m[j]*10./NEED[k][j]))
	return n

# Do not credit materials from a return until the same order is fully checked.
func balance(c,v,old=ZERO):
	var inc=ZERO.duplicate()
	var back=ZERO.duplicate()
	for k in 7:
		inc[k]=maxi(0,v[k]-old[k])
		back[k]=maxi(0,old[k]-v[k])
	var spend=cost(inc)
	var recover=cost(back)
	var result=c.material.duplicate()
	for j in 3:result[j]+=floori(recover[j]*REFUND[j]/100.)-spend[j]
	return result

func conflict(c,v,old=ZERO):
	if not v is Array or v.size()!=7 or v.any(func(n):return typeof(n)!=TYPE_INT or n<0 or n>10000000):return "兵力数量无效"
	if total(v)>c.guard+total(old):return "预备兵不足"
	if v[6]>maxi(old[6],int(total(v)/5)):return "新增投石兵后占比不可超过 20%"
	var after=balance(c,v,old)
	for j in 3:
		if after[j]<0:return MATERIAL[j]+"还缺 "+str(-after[j])
	return ""

func equip(c,v,old=ZERO):
	var after=balance(c,v,old)
	var ceiling_=depot(c)
	for j in 3:c.material[j]=mini(after[j],maxi(ceiling_[j],c.material[j]))

# Use an affordable combined-arms lineup in a siege without locking warehouse stock.
# Reserve soldiers are not a fixed formation. The weights below are preferences.
# Prices for a batch are rounded once, including any returned equipment.
func refresh(c):
	var v=ZERO.duplicate()
	var left=c.guard
	for k in [3,2,1,4,5,6,3,1,4]:
		var limit=left if v[k] else mini(left,roundi(c.guard*[0,.26,.24,.23,.13,.10,.04][k]))
		var n=max_kind(balance(c,v),k,limit)
		v[k]+=n
		left-=n
		if left<=0:break
	v[0]=left
	c.mix=v
	return v

func stock(s,c,a=null):
	var base=sync(a) if a else ZERO
	var result=ZERO.duplicate()
	for k in 7:
		var retained=ZERO.duplicate()
		retained[k]=base[k]
		result[k]=base[k]+max_kind(balance(c,retained,base),k,c.guard+total(base)-base[k])
	return result

func plan(s,c,a,names,count,style="",upgrade=false):
	if not names or count<=0:return ZERO.duplicate()
	var old=sync(a) if a else ZERO
	var goal=mini(s.capacity(names),mini(count,c.guard+total(old)))
	var base=portion(old,mini(goal,total(old))) if a else ZERO.duplicate()
	if issue(s,names,base,base):base=ZERO.duplicate()
	if upgrade:base[0]=0
	if total(base)==goal:return base
	var limits_=cap(s,names)
	limits_[6]=mini(limits_[6],maxi(old[6],int(goal/5)))
	var weights=[0,22,20,20,14,18,6]
	var mounted=style=="ride" or (style not in ["rough","thrifty"] and (c.side=="ma" or names[0] in ["马超","马腾","庞德","赵云","吕布","公孙瓒"]))
	if mounted:weights=[0,11,10,14,30,30,5]
	if style=="rough":weights=[0,34,32,34,0,0,0]
	if style=="siege":weights=[0,27,22,24,7,10,10] if not mounted else [0,18,14,18,20,20,10]
	if style=="thrifty":weights=[0,32,46,22,0,0,0]
	var best=ZERO.duplicate()
	for name in names:
		var skill=aptitude(s,name)
		for k in range(1,7):best[k]=maxi(best[k],skill[k])
	for k in range(1,7):
		if not limits_[k]:weights[k]=0
		elif weights[k]>0 and k!=6 and best[k]>=75:weights[k]+=9
	var target=total(weights)
	var goal_add=goal-total(base)
	var wanted=ZERO.duplicate()
	if target:
		for k in range(1,7):wanted[k]=roundi(goal_add*weights[k]/float(target))
		if style=="siege":wanted[6]=ceili(goal_add*.1)
	# Try the desired mix, then give spare places to other eligible branches.
	var extra=ZERO.duplicate()
	var tmp=base.duplicate()
	for k in [6,5,2,1,3,4]:
		extra[k]=max_kind(balance(c,tmp,old),k,mini(wanted[k],maxi(0,limits_[k]-tmp[k])))
		tmp[k]+=extra[k]
	var v=allocate(s,names,base,goal,extra)
	var order=[4,5,3,1,2] if mounted else [3,1,2,4,5]
	if style=="thrifty":order=[2,1,3,4,5]
	v=fill(s,c,names,v,old,limits_,goal,order)
	# Heavy cavalry and engines compete for two stocks or several units of
	# wood. Fall back to affordable single-material troops before using militia.
	if total(v)<goal:
		var plain=fill(s,c,names,base,old,limits_,goal,[3,1,4,2,5])
		if total(plain)>total(v):v=plain
	v[0]+=goal-total(v)
	if s.economy.modern:
		var cash=s.economy.funds.get(c.side,0)
		if s.war.equipment(v,old)>cash:
			var cheap=fill(s,c,names,base,old,limits_,goal,[2,1,3,4,5])
			cheap[0]+=goal-total(cheap)
			trim_budget(s,v,old,cash)
			trim_budget(s,cheap,old,cash)
			if cheap[0]<v[0]:v=cheap
	return v

func trim_budget(s,v,old,cash):
	var rates=s.war.COST
	var expense=0
	for k in 7:expense+=rates[k]*maxi(0,v[k]-old[k])
	for k in [6,5,4,3,1,2]:
		if expense<=cash*1000:break
		var add_=maxi(0,v[k]-old[k])
		# Retaining existing militia incurs no new equipment fee.
		var keep=mini(add_,mini(maxi(0,old[0]-v[0]),ceili((expense-cash*1000)/float(rates[k]))))
		expense-=rates[k]*keep
		var saving=rates[k]-rates[0]
		var cut=mini(add_-keep,ceili(maxi(0,expense-cash*1000)/float(saving)))
		expense-=saving*cut
		v[k]-=keep+cut
		v[0]+=keep+cut

func fill(s,c,names,base,old,limits_,goal,order):
	var v=base
	var left=goal-total(v)
	for k in order:
		if left<=0:break
		if limits_[k]<=v[k]:continue
		var add_=ZERO.duplicate()
		add_[k]=max_kind(balance(c,v,old),k,mini(left,limits_[k]-v[k]))
		if not add_[k]:continue
		v=allocate(s,names,v,goal,add_)
		left=goal-total(v)
	return v

func weight(o,ec,k):
	var sum=0.
	var v=sync(o)
	for i in 7:sum+=v[i]*ec.scale.units[K[i]][k]
	return sum/maxi(1,total(o.mix))
func summary(o):
	var parts=[]
	var v=sync(o)
	for i in 7:
		if v[i]:parts.append(K[i]+str(v[i]))
	return "  ".join(parts)
