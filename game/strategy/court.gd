extends RefCounted

const JOBS=["丞相","大将军"]
const STAT={"丞相":"politics","大将军":"lead"}

func strength(s,n,job):
	if n=="" or not s.heroes.has(n) or s.heroes[n].injury:return 0
	return clampi(s.heroes[n][STAT[job]],0,100)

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
		var seen={}
		for job in records[side]:
			var n=records[side][job]
			if job not in JOBS or not n is String or n not in data.heroes or n in seen:return false
			seen[n]=true
	return true

func appoint(s,side,job,n):
	if job not in JOBS or side not in s.cfg.starts or side in s.state.defeated:return false
	var posts=appointments(s,side)
	if n!="":
		if n not in available(s,side) or s.heroes[n].injury or n in posts.values():return false
		posts[job]=n
	elif not posts.erase(job):return false
	if not s.state.has("court"):s.state.court={}
	s.state.court[side]=posts
	s.revision+=1
	return true

func rate(s,side,posts=null):
	if posts==null:posts=appointments(s,side)
	var civil=strength(s,posts.get("丞相",""),"丞相")
	var military=strength(s,posts.get("大将军",""),"大将军")
	return {civil=civil*.001,military=military*.001,posts=posts}

func pay(s,n,gov,posts):
	return int(s.economy.scale.salary)*(15 if n in posts.values() else 5 if n==gov else 1)

func ai(s,side):
	if side==s.player or not s.economy.modern:return
	var wage=int(s.economy.scale.salary)*15
	var funds=s.economy.funds[side]
	var posts=appointments(s,side)
	if funds<wage*3 or s.economy.payroll(s,side).days:
		for job in posts:appoint(s,side,job,"")
		return
	if funds<wage*10 or posts.size()==2:return
	var b=s.recruits.balance(s,side)
	if b.net<wage:return
	var people=available(s,side)
	for job in JOBS:
		if job in posts:continue
		var pick=""
		var best=0
		for n in people:
			if n in posts.values():continue
			var stat=strength(s,n,job)
			if stat>best:
				best=stat
				pick=n
		if pick and best>=65 and appoint(s,side,job,pick):
			posts[job]=pick
			if b.net<2*wage:break
