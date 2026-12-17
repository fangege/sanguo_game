extends RefCounted

const LENGTH=10

func key(x,y):
	return x+"|"+y if x<y else y+"|"+x

func remaining(s,x,y):
	if not x or not y or x==y or not s.state.get("truces",{}):return 0
	return maxi(0,s.state.truces.get(key(x,y),0)-s.state.day)

func expire(s):
	for pair in s.state.get("truces",{}).keys():
		if s.state.truces[pair]>s.state.day:continue
		s.state.truces.erase(pair)
		s.revision+=1
		var sides=pair.split("|")
		var other=sides[1] if sides[0]==s.player else sides[0]
		var line="与%s的和约到期，可以重新交战"%s.side_name(other)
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
	var valid=true
	if gold>0 and gold>funds[me]:
		valid=false
		reason="我方国库不足"
	elif gold<0 and -gold>maxi(0,mini(funds[side]/5,funds[side]-1000)):
		valid=false
		reason="对方需要保留军费，无法支付这笔钱"
	return {ours=ours,theirs=theirs,reason=reason,accept=valid and value+gold>0}

func propose(s,side,gold):
	var me=s.player
	if typeof(gold)!=TYPE_INT or s.event or s.state.ends or side==me or side not in s.cfg.starts or side in s.state.defeated or not s.total(side) or s.at_peace(me,side):
		return "当前不能议和"
	var result=assess(s,side,gold)
	if not result.accept:return "拒绝议和 · "+result.reason
	if not s.state.has("truces"):s.state.truces={}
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
	if a.target in s.armies and s.at_peace(a.side,s.armies[a.target].side):return true
	if s.protected_at(a.side,a.get("objective",-1)):return true
	for p in a.path+a.voyage:
		if s.protected_at(a.side,p):return true
	for order in a.queue:
		if s.protected_at(a.side,order[0]) or (order[2] in s.armies and s.at_peace(a.side,s.armies[order[2]].side)):return true
	return false

func cancel(s,a):
	if a.side!=s.player and s.total(a.side):
		s.regent.resettle(s,a.side,a.names,a.men,a.grain,a.p,s.corps.sync(a))
		s.armies.erase(a.id)
		return
	s.stop(a)
	a.voyage=[]
	a.pos=s.point(a.p)
	if a.port==a.p:a.port=-1
	a.erase("local_ferry")
	a.erase("objective")
