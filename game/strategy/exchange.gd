extends RefCounted

# A draft holds only the proposed left roster and quantities. The right
# quantities are always the remainder of the original combined inventory.
func ready(s,a):
	if not a or a.side!=s.player or a.retreat or a.has("block") or a.port>=0:return false
	if a.path or a.queue or a.voyage or a.target>=0:return false
	if a.pos.distance_to(s.point(a.p))>.1 or s.known_hostile(a.p):return false
	if a.p in s.cities and s.war.current(s,s.cities[a.p]):return false
	return true

func nearby(s,a,b):
	if not ready(s,a) or not ready(s,b) or a.id==b.id:return false
	if s.stationed(a) or s.stationed(b):return a.p==b.p and s.stationed(a) and s.stationed(b)
	if a.p==b.p:return true
	return b.p in s.graph.weights.get(a.p,{}) and s.edge(a.p,b.p) not in s.crossings

func partners(s,uid):
	var a=s.armies.get(uid)
	if not ready(s,a):return []
	return s.my_units().filter(func(b):return nearby(s,a,b))

func manifest(s,a):
	var v=s.corps.sync(a.duplicate(true)).duplicate()
	v.append(a.grain)
	return v

func draft(s,x,y):
	var a=s.armies.get(x)
	var b=s.armies.get(y)
	if not nearby(s,a,b):return {}
	var left=manifest(s,a)
	var right=manifest(s,b)
	var total=left.duplicate()
	for i in 8:total[i]+=right[i]
	return {x=x,y=y,p=a.p,q=b.p,first=a.names.duplicate(),second=b.names.duplicate(),old=left,other=right,
		left=left.duplicate(),total=total,team=a.names.duplicate(),peer=b.names.duplicate()}

func right(d):
	var result=d.total.duplicate()
	for i in 8:result[i]-=d.left[i]
	return result

func issue(s,d):
	if not d or s.event or s.state.ends:return "当前不能调配"
	var a=s.armies.get(d.x)
	var b=s.armies.get(d.y)
	if not nearby(s,a,b) or a.p!=d.p or b.p!=d.q:return "请先让两队在同城驻扎或在相邻陆地停下"
	var base=draft(s,d.x,d.y)
	for key in ["first","second","old","other","total"]:
		if base[key]!=d[key]:return "队伍状态已改变，请重新选择"
	if not d.left is Array or d.left.size()!=8:return "下令数量无效"
	for i in 8:
		if typeof(d.left[i])!=TYPE_INT or d.left[i]<0 or d.left[i]>base.total[i]:return "数量超过两队合计"
	if not d.team or not d.peer or d.team.size()>3 or d.peer.size()>3:return "每队须保留 1 至 3 名武将"
	var all=a.names+b.names
	for n in d.team+d.peer:
		if n not in all:return "武将归属有误"
		all.erase(n)
	if all:return "请保留所有武将"
	if d.team==a.names and d.peer==b.names and d.left==d.old:return "点按箭头调兵、调粮，点武将换队"
	for row in [[d.team,d.left,"左队"],[d.peer,right(d),"右队"]]:
		var mix=row[1].slice(0,7)
		var check=s.corps.issue(s,row[0],mix,mix)
		if check:return row[2]+" · "+check
	return ""

func commit(s,d):
	var error=issue(s,d)
	if error:
		s.msg(error)
		return false
	var a=s.armies[d.x]
	var b=s.armies[d.y]
	var remaining=mini(s.points(a),s.points(b))
	var r=right(d)
	for row in [[a,d.team,d.left],[b,d.peer,r]]:
		var unit=row[0]
		unit.names=row[1].duplicate()
		unit.mix=row[2].slice(0,7)
		unit.men=s.corps.total(unit.mix)
		unit.grain=row[2][7]
		for n in unit.names:
			s.heroes[n].march_day=s.state.day
			s.heroes[n].mp=remaining
	s.revision+=1
	s.msg("互调完成 · %s队 %d 兵，%s队 %d 兵"%[a.names[0],a.men,b.names[0],b.men])
	return true
