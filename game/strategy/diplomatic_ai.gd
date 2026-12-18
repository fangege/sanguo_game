extends RefCounted
var style
func _init(kind="v1"):
	style=kind

func relief(b,cash):
	return b.net<0 and cash<=-b.net*8

func score(s,x,y,stats,gift=0):
	var us=stats[x]
	var them=stats[y]
	var value=20 if y in us.near else 0
	var common=false
	var threat=false
	for z in stats:
		if z in [x,y] or z in s.state.defeated or s.at_peace(x,z):continue
		var ours=s.alliance.war(s,x,z)
		if s.alliance.war(s,y,z):
			if ours:common=true
			else:value-=20 if stats[z].men>us.men else 10
		if z in us.near and z in them.near and stats[z].men>us.men:threat=true
	if common:value+=55
	if threat:value+=35
	if them.men>us.men*3:value-=20
	if them.cities.size()>=s.cities.size()*.4:value-=25
	if not common and y not in us.near and not threat:return -100
	if s.alliance.linked(s,x,y):value+=10
	return value+(15 if style=="ally" else -10 if style=="rush" else 0)+mini(25,gift/100)

func assess(s,side,gold):
	var me=s.player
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
	if style=="ally":value+=250
	if style=="rush":value-=250
	return {value=value,ours=ours,theirs=theirs,reason=reason}
