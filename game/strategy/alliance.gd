extends RefCounted
const TERM=12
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
		if ask.get("peace32",false):
			if ask.renew or typeof(ask.get("gift"))!=TYPE_INT or ask.gift<0 or ask.gift>1200:return false
		elif ask.renew:
			if mine.get(y)!=state.day:return false
		elif y in mine or mine.size()>=LIMIT or pairs.get(y,{}).size()>=LIMIT:return false
	if typeof(state.get("renewal_seed",0))!=TYPE_INT:return false
	if raw:
		state.allies=pairs
		if not state.has("renewal_seed"):state.renewal_seed=state.get("seed_state",0)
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
	return s.strategy.affinity(s,x,y)+s.ai.diplomats[s.ai.profile(s,x)].score(s,x,y,stats,gift)+s.regent.difficulty.coalition(s,x,y,stats)

# Shared wars alone should not perpetuate a treaty. Only treat a front
# recorded for both signatories as a direct common enemy.
func renewal_context(s,x,y,stats):
	var fronts=s.state.get("fronts",{})
	var direct=false
	var indirect=false
	for z in stats:
		if z in [x,y] or z in s.state.defeated or s.at_peace(x,z) or s.at_peace(y,z):continue
		if s.peace.key(x,z) in fronts and s.peace.key(y,z) in fronts:
			if stats[z].men>maxi(stats[x].men,stats[y].men):return "strong"
			direct=true
		elif not direct and not indirect and war(s,x,z) and war(s,y,z):indirect=true
	return "direct" if direct else "indirect" if indirect else "none"

func renewal_risk(s,x,y,stats,context):
	var style=s.ai.profile(s,x)
	var rate={"none":30,"indirect":22,"direct":15,"strong":2}[context]
	if s.strategy.plan(s,x).get("enemy","") and s.peace.fighting(s,y,s.strategy.plan(s,x).enemy):
		return {rate=2,reason="共同对敌，保持主战方向"}
	if context=="strong":
		return {rate=rate,reason="共同强敌仍在，双方需要彼此支援"}
	var reason={"none":"暂无共同敌人","indirect":"只有同盟牵连，缺少共同战线","direct":"双方正与同一敌军交战"}[context]
	var us=stats[x]
	var them=stats[y]
	if them.men>maxi(1,us.men)*3 or them.cities.size()>=s.cities.size()*.4:
		rate+=6
		reason="对方担心我方势力过强"
	if y in us.near:
		var open_flank=false
		for other in us.near:
			if other!=y and other not in s.state.defeated and not s.at_peace(x,other):
				open_flank=true
				break
		if not open_flank:
			rate+=6
			reason="对方扩张受限，希望保留进军方向"
	if style=="ally":rate-=5
	if style=="rush":rate+=4
	if s.regent.difficulty.coalition(s,x,y,stats)>0:rate-=4
	return {rate=clampi(rate,5,60),reason=reason}

# One stable treaty roll. A second AI gets a veto at its own threshold
# without rolling a second time. UI previews never advance the campaign RNG.
func renewal(s,x,y,stats):
	var context=renewal_context(s,x,y,stats)
	var result=renewal_risk(s,x,y,stats,context)
	if y!=s.player:
		var other=renewal_risk(s,y,x,stats,context)
		if other.rate>result.rate:result=other
	var dice=RandomNumberGenerator.new()
	var due=s.state.allies[x][y]
	dice.seed=hash([s.state.get("renewal_seed",0),s.state.get("era","legacy"),s.player,s.peace.key(x,y),due])
	result.willing=dice.randi_range(0,99)>=result.rate
	result.context=context
	return result

func announce(s,line):
	s.revision+=1
	s.bulletin(s.home(),"外交",line)
	s.msg(line)

func ratify(s,x,y,renew=false):
	if renew:
		if not linked(s,x,y) or remaining(s,x,y)>0:return false
	elif blocked(s,x,y):return false
	if not s.state.has("renewal_seed"):s.state.renewal_seed=s.rng.seed
	if not s.state.has("allies"):s.state.allies={}
	for side in [x,y]:
		if not s.state.allies.has(side):s.state.allies[side]={}
	s.state.allies[x][y]=s.state.day+TERM
	s.state.allies[y][x]=s.state.day+TERM
	s.sight.refresh(s)
	if s.state.has("truces"):s.state.truces.erase(s.peace.key(x,y))
	for a in s.armies.values():
		if a.side in [x,y] and s.peace.conflicts(s,a):s.peace.cancel(s,a)
	announce(s,s.side_name(x)+"与"+s.side_name(y)+("续盟" if renew else "结盟")+"十二个月")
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
	if q.get("peace32",false):
		var ok=accept and s.strategy.ratify_peace(s,y,x,q.gift)
		announce(s,("与%s议和十二个月，获赠 %d 金"%[s.side_name(y),q.gift]) if ok else "未与"+s.side_name(y)+"达成和议")
		next_renewal(s)
		return
	var willing=false
	if accept:
		var stats=situation(s)
		willing=renewal(s,y,x,stats).willing if q.renew else (not blocked(s,x,y) and score(s,y,x,stats)>=45)
	if willing:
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
			if renewal(s,x,y,stats).willing:ratify(s,x,y,true)
			else:end(s,x,y)
	if not s.economy.rules.ai.active or s.state.day%3 or s.state.ends:return
	if not stats:stats=situation(s)
	var choices=[]
	for x in stats:
		if x==s.player or x in unavailable:continue
		for y in stats:
			if y in unavailable or (y!=s.player and x>=y) or blocked(s,x,y):continue
			if pending(s).get("peace32",false) and x==pending(s).side:continue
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
