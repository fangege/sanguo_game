extends RefCounted

const LENGTH=10
const RECENT=5
var march=preload("res://game/march.gd").new()

# Only a settled battle can open a diplomatic front. Keys cover AI pairs too.
func record(s,x,y,e):
	if x==y or x not in s.cfg.starts or y not in s.cfg.starts or s.at_peace(x,y):return
	if e.lost+e.kill<=0:return
	if not s.state.has("fronts"):s.state.fronts={}
	var pair=key(x,y)
	var front=s.state.fronts.get(pair,{victory=-RECENT,loss=0})
	front.day=s.state.day
	if s.player in [x,y]:
		if (x if e.win else y)==s.player:
			front.victory=s.state.day
			front.loss=e.kill if x==s.player else e.lost
		else:
			front.loss=0
	s.state.fronts[pair]=front
	s.revision+=1

func fighting(s,x,y):
	return s.alliance.war(s,x,y)

func valid_fronts(state,starts):
	if not state.get("fronts",{}) is Dictionary:return false
	for pair in state.get("fronts",{}):
		if not pair is String or pair in state.get("truces",{}):return false
		var sides=pair.split("|")
		if sides.size()!=2 or sides[0]>=sides[1] or sides[0] not in starts or sides[1] not in starts:return false
		var f=state.fronts[pair]
		if not f is Dictionary:return false
		for field in ["day","victory","loss"]:
			if typeof(f.get(field))!=TYPE_INT:return false
		if f.day>state.day or state.day-f.day>=RECENT or f.victory>f.day or f.loss<0:return false
	return true

# Check the actual route, including blocked terrain, occupied cells and ferries.
func reach(s,x,y,demand):
	if not demand:
		for unit in s.armies.values():
			if unit.has("block") and unit.side==x and s.cities[unit.block].side==y:return true
	var targets=[]
	for site in s.cities.values():
		if site.side==y:targets.append(site.p)
	for p in s.state.fords:
		if s.state.fords[p].side==y:targets.append(p)
	for b in s.armies.values():
		if b.side==y and b.port<0:targets.append(b.p)
	for a in s.armies.values():
		if a.side!=x or a.retreat or a.men<=0 or a.voyage:continue
		for p in targets:
			if s.protected_at(x,p):continue
			if a.p==p:return true
			var boat=a.port>=0
			if boat and p not in s.river.docks:continue
			var route=s.river.route(a.p,p) if boat else s.path(a.p,p,x)
			if not route:continue
			if not demand:
				if (route.size() if boat else s.route_steps(a.p,route))<=8:return true
				continue
			# Use a full turn even if the troops just spent their movement in battle.
			var forecast=march.forecast(s,a.duplicate(true),route,boat)
			if forecast.costs.size()==route.size() and forecast.ticks<=ceili(s.cfg.initial.daySeconds/march.DT):return true
	if demand:return false
	for c in s.cities.values():
		if c.side!=x or not c.guard:continue
		for p in targets:
			if s.point(c.p).distance_to(s.point(p))>s.STEP*16:continue
			var route=s.path(c.p,p,x)
			if route and s.route_steps(c.p,route)<=8:return true
	return false

func restriction(s,side,gold):
	var me=s.player
	if not fighting(s,me,side):return "未交战，不能议和"
	var f=s.state.get("fronts",{}).get(key(me,side),{})
	if gold<0:
		if not f:return "盟友战果不能用于索款"
		if s.state.day-f.victory>=RECENT or not f.loss:return "索款需要近期打赢对方并造成损失"
		if not reach(s,me,side,true):return "索款需要我军能在一回合内打到对方"
		if -gold>f.loss:return "本次战果最多支持索要 %d 金"%f.loss
	elif not reach(s,me,side,false) and not reach(s,side,me,false):return "双方前线已脱离，不能议和"
	return ""


func key(x,y):
	return x+"|"+y if x<y else y+"|"+x

func remaining(s,x,y):
	if not x or not y or x==y or not s.state.get("truces",{}):return 0
	return maxi(0,s.state.truces.get(key(x,y),0)-s.state.day)

func expire(s):
	for pair in s.state.get("fronts",{}).keys():
		if s.state.day-s.state.fronts[pair].day>=RECENT:
			s.state.fronts.erase(pair)
			s.revision+=1
	for pair in s.state.get("truces",{}).keys():
		if s.state.truces[pair]>s.state.day:continue
		s.state.truces.erase(pair)
		s.revision+=1
		var sides=pair.split("|")
		if s.player not in sides:continue
		var other=sides[1] if sides[0]==s.player else sides[0]
		var line="与%s的和约到期，恢复未交战"%s.side_name(other)
		s.msg(line)
		s.bulletin(s.home(),"外交",line)

func assess(s,side,gold):
	var me=s.player
	var funds=s.economy.funds
	var ours=0
	var theirs=0
	var pressure=0
	var advancing=0
	for c in s.cities.values():
		if c.side==me:ours+=c.guard
		if c.side==side:theirs+=c.guard
	for a in s.armies.values():
		var target=s.river.owner(s,a.get("objective",a.path.back() if a.path else -1))
		if a.side==me:ours+=a.men
		if a.side==side:
			theirs+=a.men
			if target==me:advancing+=a.men
		elif target==side and not s.at_peace(side,a.side):pressure+=a.men
	# Value a respite in gold, discounting the cost of abandoning an offensive.
	var balance=float(ours-theirs)/maxi(1,ours+theirs)
	var value=roundi(5000*balance)+mini(2500,pressure/3)-mini(2500,advancing/3)
	var reason="双方实力相近，对方缺少休战动机"
	if balance>.12:reason="对方兵力较弱，希望休整"
	elif balance<-.12:reason="对方兵力占优，希望继续作战"
	if pressure>advancing:reason="对方正受进攻，休战有助于缓解压力"
	elif advancing>pressure:reason="对方正在进攻，撤军会损失战机"
	var block=restriction(s,side,gold)
	var valid=not block
	if block:reason=block
	elif gold>0 and gold>funds[me]:
		valid=false
		reason="我方国库不足"
	elif gold<0 and -gold>maxi(0,mini(funds[side]/5,funds[side]-1000)):
		valid=false
		reason="对方需要保留军费，无法支付这笔钱"
	return {block=block,ours=ours,theirs=theirs,reason=reason,accept=valid and value+gold>0}

func propose(s,side,gold):
	var me=s.player
	if typeof(gold)!=TYPE_INT or s.event or s.state.ends or side==me or side not in s.cfg.starts or side in s.state.defeated or not s.total(side) or s.at_peace(me,side):
		return "当前不能议和"
	var result=assess(s,side,gold)
	if not result.accept:return "拒绝议和 · "+result.reason
	if not s.state.has("truces"):s.state.truces={}
	s.state.get("fronts",{}).erase(key(me,side))
	s.state.truces[key(me,side)]=s.state.day+LENGTH
	s.economy.funds[me]-=gold
	s.economy.funds[side]+=gold
	for a in s.armies.values():
		if a.side not in [me,side]:continue
		if conflicts(s,a):cancel(s,a)
	s.revision+=1
	var line="与%s议和十回合 · "%s.side_name(side)+("无偿" if not gold else "我方支付 %d 金"%gold if gold>0 else "我方获得 %d 金"%(-gold))
	s.msg(line)
	s.bulletin(s.home(),"外交",line)
	return line

func conflicts(s,a):
	if a.has("block") and s.at_peace(a.side,s.cities[a.block].side):return true
	if a.target in s.armies and s.at_peace(a.side,s.armies[a.target].side):return true
	if s.protected_at(a.side,a.get("objective",-1)):return true
	for p in a.path+a.voyage:
		if s.barred(a,p):return true
	for order in a.queue:
		if s.protected_at(a.side,order[0]) or (order[2] in s.armies and s.at_peace(a.side,s.armies[order[2]].side)):return true
	return false

func cancel(s,a):
	s.war.clear(s,a)
	if a.side!=s.player and s.total(a.side):
		s.regent.resettle(s,a.side,a.names,a.men,a.grain,a.p,s.corps.sync(a))
		s.armies.erase(a.id)
		return
	s.stop(a)
	a.voyage=[]
	a.pos=s.point(a.p)
	if a.port==a.p:s.river.land(s,a)
	a.erase("local_ferry")
	a.erase("objective")

# Only AI pairs with a real reachable front and a mutual economic incentive.
func seek_relief(s,x):
	if x==s.player:return
	for y in s.cfg.starts:
		var pair=key(x,y)
		if y==x or y==s.player or y in s.state.defeated or pair not in s.state.get("fronts",{}) or s.at_peace(x,y):continue
		if not reach(s,x,y,false):continue
		var b=s.recruits.balance(s,y)
		if b.net>=0 or s.economy.funds[y]>-b.net*8:continue
		if not s.state.has("truces"):s.state.truces={}
		s.state.truces[pair]=s.state.day+LENGTH
		s.state.fronts.erase(pair)
		for a in s.armies.values():
			if a.side in [x,y] and conflicts(s,a):cancel(s,a)
		s.revision+=1
		return
