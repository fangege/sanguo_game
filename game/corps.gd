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

func rating(s,n):
	var z=aptitude(s,n)
	for j in 7:z[j]=floori(s.heroes[n].command*z[j]*.01)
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
		if v[i]>z[i]:return K[i]+"额度不足"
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
		Works.specialized(base[1],d.iron),Works.specialized(base[2],d.wood)]

func output(c,bonus=0.):
	if c.type=="gate":return [0,0,0]
	return yield_at_site(c,bonus)

# Opening stores and legacy inventory migration are one-off allocations.
func yield_at_site(c,bonus=0.):
	var d=db.cities[c.id]
	var f=clampf(float(c.pop)/60000.,.25,1.3)*(1.+bonus)
	return [roundi(d.horses*44*f*Works.factor(c,"马厩")),roundi(d.iron*70*f),roundi(d.wood*110*f)]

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
	var after=balance(c,v,old)
	for j in 3:
		if after[j]<0:return MATERIAL[j]+"还缺 "+str(-after[j])
	return ""

func equip(c,v,old=ZERO):
	var after=balance(c,v,old)
	var ceiling_=depot(c)
	for j in 3:c.material[j]=mini(after[j],maxi(ceiling_[j],c.material[j]))

# Use an affordable combined-arms lineup in a siege without locking warehouse stock.
func refresh(c):
	var result=ZERO.duplicate()
	var m=c.material.duplicate()
	var left=c.guard
	for k in [3,2,1,4,5,6]:
		var n=max_kind(m,k,mini(left,roundi(c.guard*[0,.23,.22,.21,.11,.08,.04][k])))
		result[k]=n
		left-=n
		for j in 3:m[j]-=ceili(NEED[k][j]*n/10.)
	result[0]=left
	c.mix=result
	return result

func stock(s,c,a=null):
	var base=sync(a) if a else ZERO
	var result=ZERO.duplicate()
	for k in 7:
		var retained=ZERO.duplicate()
		retained[k]=base[k]
		result[k]=base[k]+max_kind(balance(c,retained,base),k,c.guard+total(base)-base[k])
	return result

func plan(s,c,a,names,count):
	var old=sync(a) if a else ZERO
	var base=portion(old,mini(count,total(old))) if a else ZERO.duplicate()
	if issue(s,names,base,base):base=ZERO.duplicate()
	var goal=mini(count,c.guard+total(old))
	if total(base)==goal:return base
	var pool=refresh(c)
	var extra=portion(pool,mini(c.guard,goal-total(base)))
	var proposed=allocate(s,names,base,goal,extra)
	if total(proposed)==goal and not conflict(c,proposed,old):return proposed
	# Add only affordable branches, preserving the original soldiers.
	for k in [0,2,3,1,4,5,6]:
		var room=goal-total(proposed)
		if room<=0:break
		var add_=ZERO.duplicate()
		add_[k]=max_kind(balance(c,proposed,old),k,room)
		if not add_[k]:continue
		var next=allocate(s,names,proposed,goal,add_)
		if not conflict(c,next,old):proposed=next
	return proposed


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
