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
# Per-thousand shares. Resources set ceilings only, never the refill rate.
const SHARE=[0,1,3,6,12,25]
func limits(c):
	return limits_at(c.id,c.pop,c)

func limits_at(id,pop,town=null):
	var d=db.cities[id]
	var ordinary=int(pop/50)
	var iron=int(pop*SHARE[int(d.iron)]/1000)
	var horse=int(pop*SHARE[int(d.horses)]/1000)
	var wood=int(pop*SHARE[int(d.wood)]/1000)
	var boost=Works.factor(town,"马厩",pop) if town!=null else 1.
	return [ordinary,iron,ordinary,ordinary,roundi(horse*boost),roundi(mini(horse,iron)*boost),wood]
const PACE=[60,60,60,60,100,90,40]
func pace(mix):
	var slow=101
	for i in 7:
		if mix[i]>0:slow=mini(slow,PACE[i])
	return slow if slow<=100 else 60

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
func stock(s,c,a=null):return add(sync(c),sync(a) if a else ZERO)
func plan(s,c,a,names,count):
	if a and count<=a.men:
		var old=portion(sync(a),count)
		if not issue(s,names,old,old):return old
	if a and names==a.names and count>a.men:
		var extra=add(sync(a),portion(sync(c),count-a.men))
		if not issue(s,names,extra,extra):return extra
	var available=stock(s,c,a)
	var target=portion(available,count)
	if not issue(s,names,target,available):return target
	return allocate(s,names,available,count)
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
