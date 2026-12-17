extends RefCounted
const TERM=10

func partner(s,x):
	return s.state.get("allies",{}).get(x,{}).get("side","")

func linked(s,x,y):
	return x!="" and y!="" and partner(s,x)==y

func remaining(s,x):
	return maxi(0,s.state.get("allies",{}).get(x,{}).get("end",0)-s.state.day)

func pending(s):
	return s.state.get("invitation",{})

func valid(state,starts):
	var pairs=state.get("allies",{})
	var ask=state.get("invitation",{})
	if not pairs is Dictionary or not ask is Dictionary:return false
	for x in pairs:
		var row=pairs[x]
		if x not in starts or not row is Dictionary or typeof(row.get("end"))!=TYPE_INT:return false
		var y=row.get("side","")
		if x==y or y not in starts or x in state.defeated or not pairs.get(y) is Dictionary:return false
		if pairs[y].get("side")!=x or pairs[y].get("end")!=row.end:return false
		if row.end<state.day or row.end>state.day+TERM:return false
		if row.end==state.day and (not ask.get("renew",false) or state.player not in [x,y]):return false
	if ask:
		var y=ask.get("side","")
		if y not in starts or y==state.player or y in state.defeated or typeof(ask.get("renew"))!=TYPE_BOOL:return false
		if ask.renew:return pairs.get(state.player,{}).get("side")==y and pairs[y].end==state.day
		if state.player in pairs or y in pairs:return false
	return true

# Derived wars never manufacture battle reports, losses or a right to demand gold.
func war(s,x,y):
	if not x or not y or x==y or s.at_peace(x,y):return false
	for a in s.armies.values():
		if a.has("block") and a.side in [x,y] and s.cities[a.block].side in [x,y]:return true
	var records=s.state.get("fronts",{})
	if not records:return false
	if s.peace.key(x,y) in records:return true
	if not s.state.get("allies",{}):return false
	for a in [x,partner(s,x)]:
		if not a:continue
		for b in [y,partner(s,y)]:
			if b and s.peace.key(a,b) in records and not s.at_peace(a,b):return true
	return false

func risks(s,x,y):
	var list=[]
	for other in s.cfg.starts:
		if other in [x,y] or other in s.state.defeated or s.at_peace(x,other):continue
		if war(s,y,other) and not war(s,x,other):list.append(s.side_name(other))
	return list

func blocked(s,x,y):
	if x==y or x not in s.cfg.starts or y not in s.cfg.starts or x in s.state.defeated or y in s.state.defeated:return "势力不可用"
	if partner(s,x) or partner(s,y):return "每方只能有一个盟友"
	if war(s,x,y):return "交战双方须先议和"
	return ""

func situation(s):
	var stats={}
	for x in s.cfg.starts:stats[x]={men=0,near={},cities=[]}
	for c in s.cities.values():
		stats[c.side].men+=c.guard
		stats[c.side].cities.append(c.p)
	for a in s.armies.values():stats[a.side].men+=a.men
	for x in stats:
		for y in stats:
			if x>=y:continue
			for p in stats[x].cities:
				if stats[y].cities.any(func(q):return s.point(p).distance_squared_to(s.point(q))<=pow(s.STEP*13,2)):
					stats[x].near[y]=true
					stats[y].near[x]=true
					break
	return stats

func score(s,x,y,stats,gift=0):
	var us=stats[x]
	var them=stats[y]
	var value=20 if y in us.near else 0
	var common=false
	var threat=false
	for z in stats:
		if z in [x,y] or z in s.state.defeated or s.at_peace(x,z):continue
		var ours=war(s,x,z)
		if war(s,y,z):
			if ours:common=true
			else:value-=20 if stats[z].men>us.men else 10
		if z in us.near and z in them.near and stats[z].men>us.men:threat=true
	if common:value+=55
	if threat:value+=35
	if them.men>us.men*3:value-=20
	if them.cities.size()>=s.cities.size()*.4:value-=25
	if not common and y not in us.near and not threat:return -100
	if linked(s,x,y):value+=10
	return value+mini(25,gift/100)

func announce(s,line):
	s.revision+=1
	s.bulletin(s.home(),"外交",line)
	s.msg(line)

func ratify(s,x,y,renew=false):
	if not s.state.has("allies"):s.state.allies={}
	s.state.allies[x]={side=y,end=s.state.day+TERM}
	s.state.allies[y]={side=x,end=s.state.day+TERM}
	if s.state.has("truces"):s.state.truces.erase(s.peace.key(x,y))
	for a in s.armies.values():
		if a.side in [x,y] and s.peace.conflicts(s,a):s.peace.cancel(s,a)
	announce(s,s.side_name(x)+"与"+s.side_name(y)+("续盟" if renew else "结盟")+"十回合")

func propose(s,y,gold):
	var x=s.player
	if s.event or s.state.ends or pending(s) or typeof(gold)!=TYPE_INT or gold<0 or gold>s.economy.funds[x]:return "无法提交盟约，请检查国库"
	var why=blocked(s,x,y)
	if why:return why
	if score(s,y,x,situation(s),gold)<45:return "对方拒绝，结盟收益不足或参战风险过高"
	s.economy.funds[x]-=gold
	s.economy.funds[y]+=gold
	ratify(s,x,y)
	return "已结盟 · 赠送 %d 金"%gold if gold else "已结盟"

func end(s,x):
	var y=partner(s,x)
	if not y:return
	s.state.allies.erase(x)
	s.state.allies.erase(y)
	announce(s,s.side_name(x)+"与"+s.side_name(y)+"解除同盟")

func eliminate(s,x):
	if pending(s).get("side")==x or x==s.player:s.state.erase("invitation")
	end(s,x)

func answer(s,accept):
	var q=pending(s)
	if not q:return
	var x=s.player
	var y=q.side
	s.state.erase("invitation")
	if accept and (q.renew or not blocked(s,x,y)) and score(s,y,x,situation(s))>=45:
		ratify(s,x,y,q.renew)
	elif q.renew:end(s,x)
	else:announce(s,"未与"+s.side_name(y)+"结盟")
	s.state.next_invite=s.state.day+5

func daily(s):
	var stats={}
	var unavailable=[]
	for x in s.state.get("allies",{}).keys():
		var y=partner(s,x)
		if not y or x>y or remaining(s,x)>0:continue
		unavailable.append_array([x,y])
		if s.player in [x,y]:
			s.state.invitation={side=partner(s,s.player),renew=true}
			continue
		if not stats:stats=situation(s)
		if score(s,x,y,stats)>=45 and score(s,y,x,stats)>=45:ratify(s,x,y,true)
		else:end(s,x)
	if not s.economy.rules.ai.active or s.state.day%3 or s.state.ends:return
	if not stats:stats=situation(s)
	var choices=[]
	for x in stats:
		if x==s.player or x in unavailable:continue
		for y in stats:
			if y in unavailable or (y!=s.player and x>=y) or blocked(s,x,y):continue
			if y==s.player and (pending(s) or s.state.day<s.state.get("next_invite",0)):continue
			var a=score(s,x,y,stats)
			var b=score(s,y,x,stats) if y!=s.player else a
			if mini(a,b)>=45:choices.append([a+b,x,y])
	choices.sort_custom(func(a,b):return a[0]>b[0])
	var formed=false
	for option in choices:
		var x=option[1]
		var y=option[2]
		if x in unavailable or y in unavailable or blocked(s,x,y):continue
		if y==s.player:
			s.state.invitation={side=x,renew=false}
			unavailable.append_array([x,y])
		elif not formed and score(s,x,y,stats)>=45 and score(s,y,x,stats)>=45:
			ratify(s,x,y)
			formed=true
