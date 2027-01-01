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

const Drill=preload("res://game/strategy/training.gd")
const GRADES=["D","C","B","A","S"]
const ATTACK=[0,10,20,30,40]
const DEFENSE=[0,5,12,20,25]
const TALENT={"赵云":"BBSCSAD","关羽":"BSACASD","张飞":"BASDBAD","马超":"CCBDSSD",
	"黄忠":"BBCSBCD","吕布":"CBAASSD","诸葛亮":"CCCSDDS",
	"司马懿":"CBBADDS","周瑜":"BCBSDDA","郭嘉":"CDCADDA"}

func mastery(s,n):
	var out=ZERO.duplicate()
	var scores=aptitude(s,n)
	var adviser=s.growth.profile(n).skill=="筹谋"
	for k in 7:
		if TALENT.has(n):out[k]=GRADES.find(TALENT[n][k])
		elif adviser and k in [4,5]:out[k]=0
		elif k==0:out[k]=1
		else:out[k]=clampi(int(scores[k]/20),0,4)
	return out

func command_types(s,n):
	var ranks=mastery(s,n)
	return range(7).filter(func(k):return ranks[k]>0)

func rating(s,n):return cap(s,[n])
func cap(s,names):
	var z=ZERO.duplicate()
	z.fill(s.capacity(names))
	return z

func allocate(s,names,stock,goal,reinforce=[]):
	var limit=mini(goal,s.capacity(names))
	if reinforce:
		var free=maxi(0,limit-total(stock))
		return add(stock,portion(reinforce,mini(free,total(reinforce))))
	return portion(stock,mini(limit,total(stock)))

func issue(s,names,v,available):
	if not names:return "请选择武将"
	if not valid_mix(v):return "兵力数量无效"
	if total(v)>s.capacity(names):return "超过队伍带兵上限"
	for i in 7:
		if v[i]>available[i]:return K[i]+"兵源不足"
	return ""

func valid_mix(v):
	return v is Array and v.size()==7 and v.all(func(n):return typeof(n)==TYPE_INT and n>=0 and n<=10000000)

func sync(o):
	var n=o.guard if o.has("guard") else o.men
	if not o.has("mix"):o.mix=ZERO.duplicate()
	var delta=n-total(o.mix)
	if delta<0:o.mix=portion(o.mix,n)
	elif delta>0:o.mix[0]+=delta
	return o.mix

func receive(c,v):
	c.mix=add(sync(c),v)
	c.guard=total(c.mix)

const MATERIAL=["战马","铁","木材"]
const NEED=[[0,0,0],[0,10,0],[0,3,7],[0,0,10],[10,0,0],[10,12,0],[0,0,30]]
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

func output(c,bonus=0.,effects=null):
	if c.type=="gate":return [0,0,0]
	var amounts=yield_at_site(c,bonus)
	if effects!=null:
		for j in 3:amounts[j]=roundi(amounts[j]*(1.+effects[j]))
	return amounts

# Opening stores and legacy inventory migration are one-off allocations.
func yield_at_site(c,bonus=0.):
	var d=db.cities[c.id]
	var f=clampf(float(c.pop)/60000.,.25,1.3)*(1.+bonus)
	return [roundi(d.horses*44*f*Works.factor(c,"马厩")),roundi(d.iron*70*f*Works.factor(c,"铁匠铺")),roundi(d.wood*110*f)]

func material_tenths(v):
	var price=[0,0,0]
	for k in 7:
		if v[k]:
			for j in 3:price[j]+=NEED[k][j]*v[k]
	return price

func cost(v):
	var price=material_tenths(v)
	for j in 3:price[j]=ceili(price[j]/10.)
	return price

# Keep the fractional equipment cost through aggregation, then halve and floor once.
func refund(v):
	var amounts=material_tenths(v)
	for j in 3:amounts[j]=floori(amounts[j]/20.)
	return amounts

func recover_material(c,v):
	var cover=depot(c)
	var amounts=refund(v)
	for j in 3:c.material[j]+=mini(amounts[j],maxi(0,cover[j]-c.material[j]))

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

func produce(c,bonus,booked=[0,0,0],effects=null):
	var y=output(c,bonus,effects)
	var cap_=depot(c)
	for j in 3:c.material[j]+=mini(y[j],maxi(0,cap_[j]-c.material[j]-booked[j]))

func max_kind(m,k,n):
	for j in 3:
		if NEED[k][j]:n=mini(n,floori(m[j]*10./NEED[k][j]))
	return n

func conflict(c,v,old=ZERO):
	if not valid_mix(v):return "兵力数量无效"
	var available=add(sync(c),old)
	for k in 7:
		if v[k]>available[k]:return K[k]+"库存不足"
	return ""

# Caller updates guard in the same transaction. Only returned men can retire.
func equip(c,v,old=ZERO,retired=0):
	var back=ZERO.duplicate()
	for k in 7:back[k]=maxi(0,old[k]-v[k])
	c.mix=add(add(sync(c),old),v,-1)
	if retired:c.mix=add(c.mix,portion(back,retired),-1)

func refresh(c):return sync(c)
func stock(_s,c,a=null):return add(sync(c),sync(a) if a else ZERO)

func plan(s,c,a,names,count,style="",upgrade=false):
	if not names or count<=0:return ZERO.duplicate()
	var pool=stock(s,c,a)
	var goal=mini(s.capacity(names),mini(count,total(pool)))
	var v=portion(a.mix,mini(goal,a.men)) if a and not upgrade else ZERO.duplicate()
	var left=goal-total(v)
	if left<=0:return v
	var weights=[0,22,20,20,14,18,6]
	var mounted=style=="ride" or (c.side=="ma" and style=="")
	if mounted:weights=[0,11,10,14,30,30,5]
	if style in ["rough","thrifty"]:weights=[0,34,32,34,0,0,0]
	if style=="siege":weights=[0,27,22,24,7,10,10]
	var grades=ZERO.duplicate()
	for name in names:
		var skills=mastery(s,name)
		for k in 7:grades[k]=maxi(grades[k],skills[k])
	for k in range(1,7):weights[k]*=4+grades[k]
	var wish=portion(weights,left)
	var order=[1,2,3,4,5,6]
	order.sort_custom(func(i,j):return weights[i]>weights[j])
	for k in order:
		var take=mini(pool[k]-v[k],wish[k])
		v[k]+=take
		left-=take
	for k in order+[0]:
		var take=mini(pool[k]-v[k],left)
		v[k]+=take
		left-=take
	return v

func weight(o,ec,k):
	var sum=0.
	var v=sync(o)
	for i in 7:sum+=v[i]*ec.scale.units[K[i]][k]
	return sum/maxi(1,total(o.mix))
# Read-only. Older saves may have only a class, without a roster.
func field_label(a):
	if a.men<=0:return "仅武将"
	if not a.has("mix") or a.mix.size()!=K.size():return a.get("kind","部队")
	var primary=-1
	var kinds=0
	for i in K.size():
		if a.mix[i]<=0:continue
		kinds+=1
		if primary<0 or a.mix[i]>a.mix[primary]:primary=i
	if primary<0:return "民兵"
	return K[primary]+("为主" if kinds>1 else "")

func summary(o):
	var parts=[]
	var v=sync(o)
	for i in 7:
		if v[i]:parts.append(K[i]+str(v[i]))
	return "  ".join(parts)
