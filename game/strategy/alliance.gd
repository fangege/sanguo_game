extends RefCounted
const TERM=10
const LIMIT=3

# Direct bilateral treaties, indexed in both directions by expiry day.
func partners(s,x):
	return s.state.get("allies",{}).get(x,{}).keys()

# Compatibility for older callers that only test for any partner.
func partner(s,x):
	var ids=partners(s,x)
	return ids[0] if ids else ""

func linked(s,x,y):
	return x!="" and y!="" and y in s.state.get("allies",{}).get(x,{})

func remaining(s,x,y=""):
	if not y:y=s.player if linked(s,x,s.player) else partner(s,x)
	return maxi(0,s.state.get("allies",{}).get(x,{}).get(y,0)-s.state.day)

func pending(s):
	return s.state.get("invitation",{})

func next_renewal(s):
	if pending(s):return
	for y in partners(s,s.player):
		if remaining(s,s.player,y)==0:
			s.state.invitation={side=y,renew=true}
			return

func valid(state,starts):
	var raw=state.get("allies",{})
	var ask=state.get("invitation",{})
	if not raw is Dictionary or not ask is Dictionary:return false
	var pairs={}
	for x in raw:
		var row=raw[x]
		if x not in starts or x in state.defeated or not row is Dictionary or not row:return false
		if row.has("side"):
			# M5.27.11 single-partner saves. No new term or gift on migration.
			if row.size()!=2 or not row.side is String or not row.has("end"):return false
			row={row.side:row.end}
		if row.size()>LIMIT:return false
		pairs[x]=row
	for x in pairs:
		for y in pairs[x]:
			var until=pairs[x][y]
			if x==y or y not in pairs or typeof(until)!=TYPE_INT or pairs[y].get(x)!=until:return false
			if until<state.day or until>state.day+TERM:return false
			if until==state.day and (ask.get("renew")!=true or state.player not in [x,y]):return false
	if ask:
		var y=ask.get("side","")
		if y not in starts or y==state.player or y in state.defeated or typeof(ask.get("renew"))!=TYPE_BOOL:return false
		var mine=pairs.get(state.player,{})
		if ask.renew:
			if mine.get(y)!=state.day:return false
		elif y in mine or mine.size()>=LIMIT or pairs.get(y,{}).size()>=LIMIT:return false
	if raw:state.allies=pairs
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
	for side in [x]+partners(s,x):
		if shares_front(s,side,y):return true
	return false

# An ally contributes its own fronts, not fronts it merely inherited.
func shares_front(s,side,other):
	var records=s.state.get("fronts",{})
	if not records:return false
	for enemy in [other]+partners(s,other):
		if side!=enemy and s.peace.key(side,enemy) in records and not s.at_peace(side,enemy):return true
	return false

func risks(s,x,y):
	var list=[]
	for other in s.cfg.starts:
		if other in [x,y] or other in s.state.defeated or s.at_peace(x,other):continue
		if shares_front(s,y,other) and not war(s,x,other):list.append(s.side_name(other))
	return list

func blocked(s,x,y):
	if x==y or x not in s.cfg.starts or y not in s.cfg.starts or x in s.state.defeated or y in s.state.defeated:return "势力不可用"
	if linked(s,x,y):return "双方已结盟"
	for side in [x,y]:
		if partners(s,side).size()>=LIMIT:return ("我方" if side==s.player else s.side_name(side))+"已有 %d 个盟友，名额已满"%LIMIT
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
	return s.ai.diplomats[s.ai.profile(s,x)].score(s,x,y,stats,gift)+s.regent.difficulty.coalition(s,x,y,stats)

func announce(s,line):
	s.revision+=1
	s.bulletin(s.home(),"外交",line)
	s.msg(line)

func ratify(s,x,y,renew=false):
	if renew:
		if not linked(s,x,y) or remaining(s,x,y)>0:return false
	elif blocked(s,x,y):return false
	if not s.state.has("allies"):s.state.allies={}
	for side in [x,y]:
		if not s.state.allies.has(side):s.state.allies[side]={}
	s.state.allies[x][y]=s.state.day+TERM
	s.state.allies[y][x]=s.state.day+TERM
	s.sight.refresh(s)
	if s.state.has("truces"):s.state.truces.erase(s.peace.key(x,y))
	for a in s.armies.values():
		if a.side in [x,y] and s.peace.conflicts(s,a):s.peace.cancel(s,a)
	announce(s,s.side_name(x)+"与"+s.side_name(y)+("续盟" if renew else "结盟")+"十回合")
	return true

func propose(s,y,gold):
	var x=s.player
	if s.event or s.state.ends or pending(s) or typeof(gold)!=TYPE_INT or gold<0 or gold>s.economy.funds[x]:return "无法提交盟约，请检查国库"
	var why=blocked(s,x,y)
	if why:return why
	if score(s,y,x,situation(s),gold)<45:return "对方拒绝，结盟收益不足或参战风险过高"
	if not ratify(s,x,y):return "盟约条件已改变"
	s.economy.funds[x]-=gold
	s.economy.funds[y]+=gold
	return "已结盟 · 赠送 %d 金"%gold if gold else "已结盟"

func end(s,x,y):
	if not linked(s,x,y):return
	s.state.allies[x].erase(y)
	s.state.allies[y].erase(x)
	for side in [x,y]:
		if not s.state.allies[side]:s.state.allies.erase(side)
	s.sight.refresh(s)
	announce(s,s.side_name(x)+"与"+s.side_name(y)+"解除同盟")

func eliminate(s,x):
	if pending(s).get("side")==x or x==s.player:s.state.erase("invitation")
	for y in partners(s,x):end(s,x,y)
	if x!=s.player:next_renewal(s)

func answer(s,accept):
	var q=pending(s)
	if not q:return
	var x=s.player
	var y=q.side
	s.state.erase("invitation")
	if accept and (q.renew or not blocked(s,x,y)) and score(s,y,x,situation(s))>=45:
		ratify(s,x,y,q.renew)
	elif q.renew:end(s,x,y)
	else:announce(s,"未与"+s.side_name(y)+"结盟")
	s.state.next_invite=s.state.day+5
	next_renewal(s)

func daily(s):
	var stats={}
	var unavailable=[]
	next_renewal(s)
	for x in s.state.get("allies",{}).keys():
		for y in partners(s,x):
			if x>y or remaining(s,x,y)>0:continue
			unavailable.append_array([x,y])
			if s.player in [x,y]:continue
			if not stats:stats=situation(s)
			if score(s,x,y,stats)>=45 and score(s,y,x,stats)>=45:ratify(s,x,y,true)
			else:end(s,x,y)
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
