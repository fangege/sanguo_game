extends RefCounted

const JOBS=["丞相","太尉","司空","司徒"]
const SALARY={"丞相":1000,"太尉":600,"司空":600,"司徒":600}
const STATS={"丞相":["politics","wit",7],"太尉":["lead","war",8],"司空":["wit","politics",6],"司徒":["charm","politics",6]}
const FORMULA={"丞相":"政治七成 · 智力三成","太尉":"统率八成 · 武力二成","司空":"智力六成 · 政治四成","司徒":"魅力六成 · 政治四成"}

func strength(s,n,job):
	if n=="" or not s.heroes.has(n) or s.heroes[n].injury:return 0.
	var u=s.heroes[n]
	var k=STATS[job]
	return maxf(0.,(u[k[0]]*k[2]+u[k[1]]*(10-k[2]))*.1)

# Columns: weighted ability, tax %, harvest %, intensity of the other three offices.
const BANDS=[[0,0,0,0],[60,2,1,15],[70,4,3,30],[80,7,5,50],[90,11,8,72],[100,16,12,100],[110,22,17,125],[120,30,23,150]]
const TALENTS={
	"诸葛亮":"治国安邦 · 粮产+10% 运费−30%",
	"司马懿":"深谋远虑 · 税收+10% 军饷−10%",
	"荀彧":"王佐之才 · 税收+8% 人口增长+20%",
	"张昭":"江东重臣 · 城市商业税基+15%",
	"蒋琬":"休养生息 · 粮产+5% 人口增长+15%",
	"陈群":"九品中正 · 武将俸禄−20%"
}

func curve(p,col):
	if p<=0:return 0.
	for i in range(1,BANDS.size()):
		var low=BANDS[i-1]
		var high=BANDS[i]
		if p<=high[0]:return lerpf(low[col],high[col],float(p-low[0])/(high[0]-low[0]))
	# Keep growth meaningful beyond 120 without unbounded cost reductions.
	return BANDS.back()[col]*(1.+.2*(p-120.)/(p-100.))

func policy(p,n):
	var active=n if p>0 else ""
	return [curve(p,1)+{"司马懿":10,"荀彧":8}.get(active,0),curve(p,2)+{"诸葛亮":10,"蒋琬":5}.get(active,0)]

func headline(job,p,n):
	if job=="丞相":return policy(p,n)[0]
	return curve(p,3)*{"太尉":-.15,"司空":-.2,"司徒":.25}[job]

func effect(job,p,n=""):
	var q=curve(p,3)
	match job:
		"丞相":
			var v=policy(p,n)
			var unique_text=TALENTS.get(n,"") if p>0 else ""
			return "税收 +%.1f%%  粮产 +%.1f%%"%v+("  含 "+unique_text if unique_text else "")
		"太尉":return "军饷 −%.1f%%   军粮 −%.1f%%   六角攻防 +%.1f%%"%[q*.15,q*.1,q*.05]
		"司空":return "建造升级 −%.1f%%   木铁 +%.1f%%   修墙 +%.1f%%"%[q*.2,q*.2,q*.3]
		_:return "人口增长 +%.1f%%   补兵 +%.1f%%   产马 +%.1f%%"%[q*.25,q*.15,q*.15]

func minister(s,posts):
	var n=posts.get("丞相","")
	return n if strength(s,n,"丞相")>0 else ""

func rebate(s,side):
	var posts=s.state.get("court",{}).get(side,{})
	if posts.get("丞相")!="诸葛亮":return 0.
	return .3 if minister(s,appointments(s,side))=="诸葛亮" else 0.

func merit(s,n,job):
	var p=strength(s,n,job)
	if p<=0:return 0.
	if job!="丞相":return curve(p,3)
	var v=policy(p,n)
	var extra={"诸葛亮":6,"司马懿":10,"张昭":12,"荀彧":9,"蒋琬":7,"陈群":12}
	return (v[0]+v[1])*100./28.+extra.get(n,0)

func available(s,side):
	var people={}
	for c in s.cities.values():
		if c.side==side:
			for n in c.pool:people[n]=c.title
	for a in s.armies.values():
		if a.side==side and a.names:
			for n in a.names:people[n]=a.names[0]+"队"
	for n in people.keys():
		if not s.heroes.has(n) or s.heroes[n].status in ["被俘","阵亡","流亡","在野"] or n in s.state.fallen:people.erase(n)
	return people

func appointments(s,side):
	var posts=s.state.get("court",{}).get(side,{})
	if not posts:return {}
	var people=available(s,side)
	var result={}
	for job in JOBS:
		var n=posts.get(job,"")
		if n in people and n not in result.values():result[job]=n
	return result

func revoke(s,n):
	for posts in s.state.get("court",{}).values():
		for job in JOBS:
			if posts.get(job,"")==n:posts.erase(job)

func clean(s):
	for side in s.state.get("court",{}).keys():
		s.state.court[side]=appointments(s,side)

func valid(data,starts):
	var records=data.get("court",{})
	if not records is Dictionary:return false
	for side in records:
		if side not in starts or not records[side] is Dictionary:return false
		var posts=records[side]
		if posts.has("大将军"):
			if posts.has("太尉"):return false
			posts["太尉"]=posts["大将军"]
			posts.erase("大将军")
		var seen={}
		for job in posts:
			var n=posts[job]
			if job not in JOBS or not n is String or n not in data.heroes or n in seen:return false
			seen[n]=true
	var days=data.get("court_day",{})
	if not days is Dictionary:return false
	for side in days:
		if side not in starts or typeof(days[side])!=TYPE_INT or days[side]>data.day:return false
	return true

func governors(s,side):
	var result=[]
	for c in s.cities.values():
		if c.side==side and s.economy.governed(s,c):result.append(c.gov)
	return result

func extra(s,job,n,current,local,side=""):
	if side=="":side=s.player
	var wage=int(s.economy.scale.salary)
	var add=SALARY[job]-wage*(5 if n in local else 1) if n else 0
	var back=SALARY[job]-wage*(5 if current in local else 1) if current else 0
	var posts=s.state.get("court",{}).get(side,{})
	if posts.get("丞相")!="陈群" and (job!="丞相" or n!="陈群"):return add-back
	var discounted=minister(s,posts)=="陈群"
	var after=n=="陈群" and not s.heroes[n].injury if job=="丞相" else discounted
	if discounted==after:return roundi((add-back)*(.8 if after else 1.))
	# Replacing Chen Qun changes every salary, including serving governors.
	var proposed=posts.duplicate()
	if n:proposed[job]=n
	else:proposed.erase(job)
	var change=0
	for person in available(s,side):
		var gov=person if person in local else ""
		change+=pay(s,person,gov,proposed)-pay(s,person,gov,posts)
	return change

func appoint(s,side,job,n):
	if job not in JOBS or side not in s.cfg.starts or side in s.state.defeated or s.state.ends:return false
	var posts=appointments(s,side)
	if n!="":
		if n not in available(s,side) or s.heroes[n].injury or n in posts.values():return false
		var cost=extra(s,job,n,posts.get(job,""),governors(s,side),side)
		if s.economy.governor_net(s,side)<maxi(0,cost):return false
		posts[job]=n
	elif not posts.erase(job):return false
	commit(s,side,posts)
	return true

func commit(s,side,posts):
	if not s.state.has("court"):s.state.court={}
	s.state.court[side]=posts
	s.trim_armies(side)
	if side!=s.player:
		if not s.state.has("court_day"):s.state.court_day={}
		s.state.court_day[side]=s.state.day
	s.revision+=1

func rate(s,side,posts=null):
	if posts==null:posts=appointments(s,side)
	var n=minister(s,posts)
	var v=policy(strength(s,n,"丞相"),n)
	var b=curve(strength(s,posts.get("太尉",""),"太尉"),3)
	var c=curve(strength(s,posts.get("司空",""),"司空"),3)
	var d=curve(strength(s,posts.get("司徒",""),"司徒"),3)
	return {posts=posts,civil=v[0]*.01,crop=v[1]*.01,military=b*.0015+(.10 if n=="司马懿" else 0.),rations=b*.001,
		morale=b*.05,build=c*.002,repair=c*.003,resources=[d*.0015,c*.002,c*.002],
		birth=d*.0025+{"荀彧":.2,"蒋琬":.15}.get(n,0.),training=d*.0015,
		commerce=.15 if n=="张昭" else 0.,freight=.30 if n=="诸葛亮" else 0.}

func pay(s,n,gov,posts):
	var office=posts.find_key(n)
	var salary=SALARY[office] if office else int(s.economy.scale.salary)*(5 if n==gov else 1)
	return roundi(salary*.8) if posts.get("丞相")=="陈群" and minister(s,posts)=="陈群" else salary

# First rank the posts according to the current campaign, then check candidates
# against an alternate ledger without changing the saved roster or the treasury.
func priorities(s,side,books):
	var field=0
	var siege=false
	var war=false
	var works=0
	var towns=0
	var growth=0
	var empty=0
	var tax=0
	var payroll=0
	var materials=0
	var horses=0
	var shortage=0
	for other in s.cfg.starts:
		if other!=side and other not in s.state.defeated and s.peace.fighting(s,side,other):war=true
	for a in s.armies.values():
		if a.side==side:
			if not s.stationed(a):field+=a.men
			if a.has("block"):siege=true
	for p in books:
		var c=s.cities[p]
		var l=books[p]
		tax+=l.coin
		payroll+=l.field+l.pay
		if l.stage:siege=true
		if c.type!="city":continue
		towns+=1
		if c.has("project") or c.wall<l.z.wall:works+=1
		var stocks=c.get("material",[0,0,0])
		var capacities=s.corps.depot(c)
		for j in [1,2]:
			if stocks[j]<capacities[j]*.35:materials+=1
		if stocks[0]<capacities[0]*.3:horses+=1
		if c.pop<l.z.pop*.8:growth+=1
		if c.guard<l.z.guard*.45:empty+=1
		if l.food<0:shortage+=1
	var total=float(maxi(1,towns))
	return {"丞相":55.+minf(67.,tax/95.)+shortage*24./total,
		"太尉":24.+minf(42.,field/300.)+minf(55.,payroll/24.)+(100. if war else 0.)+(90. if siege else 0.),
		"司空":32.+minf(145.,works*260./total)+materials*36./total,
		"司徒":46.+growth*35./total+empty*38./total+horses*12./total+(10. if not war else 0.)}

func estimate(s,side,proposal):
	var e=s.economy
	var staff=rate(s,side,proposal)
	return e.governor_net(s,side,e.accounts(s,side,null,false,staff),staff.freight)

func ai(s,side):
	var e=s.economy
	if side==s.player or not e.modern or side in s.state.defeated or s.state.ends:return
	var last=s.state.get("court_day",{}).get(side,-100)
	if last==s.state.day:return
	var books=e.accounts(s,side)
	var net=e.governor_net(s,side,books)
	var cash=e.funds[side]
	var posts=appointments(s,side)
	var priority=priorities(s,side,books)
	var crisis=net<0 or e.payroll(s,side).days>0 or cash<1200
	var best=null
	var score=0.
	if crisis:
		# Never remove a chancellor if the resulting tax loss outweighs savings.
		for role in posts:
			var proposal=posts.duplicate()
			proposal.erase(role)
			var saving=estimate(s,side,proposal)-net
			var value=saving/(30.+priority[role]*strength(s,posts[role],role)*.01)
			if value>score:
				score=value
				best=proposal
		if best!=null:commit(s,side,best)
		return
	if cash<3000 or s.state.day-last<2:return
	var people=available(s,side)
	var local=governors(s,side)
	for role in JOBS:
		var current=posts.get(role,"")
		var incumbent=merit(s,current,role)
		var choice=""
		var stat=0.
		var cost=0
		for n in people:
			if n in posts.values():continue
			var power=merit(s,n,role)
			if strength(s,n,role)<60. or power<=stat or (current and power<incumbent+12.):continue
			var delta=extra(s,role,n,current,local,side)
			if cash<3000+maxi(0,delta)*3:continue
			if net<delta and (current or not posts):continue
			choice=n
			stat=power
			cost=delta
		if not choice:continue
		var proposal=posts.duplicate()
		var value=priority[role]*(stat-incumbent)*.01
		if cost>net:
			# One budget-neutral switch if a different duty is now much more urgent.
			var drop=""
			var loss=INF
			for old in posts:
				var delta=cost+extra(s,old,"",posts[old],local,side)
				var weight=priority[old]*merit(s,posts[old],old)*.01
				if delta<=net and weight<loss:
					loss=weight
					drop=old
			if not drop or value<loss+25.:continue
			proposal.erase(drop)
			value-=loss
		proposal[role]=choice
		var projected=estimate(s,side,proposal)
		if projected<0:continue
		# A cash-neutral appointment can be worth more than a nominally stronger one.
		value+=clampf((projected-net+560.)/18.,-18.,24.)
		if projected<100 and projected<net:value*=.65
		if value<=score:continue
		best=proposal
		score=value
	if best!=null:commit(s,side,best)
