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

# Rebuild from the two original manifests even when changing direction
# after a partial exchange. Never infer a merger from an empty roster.
func merged(d,dest):
	if not d or dest not in [d.x,d.y]:return {}
	var plan=d.duplicate(true)
	plan.merge_to=dest
	plan.team=d.first+d.second if dest==d.x else []
	plan.peer=d.second+d.first if dest==d.y else []
	plan.left=d.total.duplicate() if dest==d.x else [0,0,0,0,0,0,0,0]
	return plan

func merge_issue(s,base,d):
	var plan=merged(base,d.merge_to)
	if not plan or d.team!=plan.team or d.peer!=plan.peer or d.left!=plan.left:
		return "合并预览已失效，请重置"
	var names=plan.team+plan.peer
	if names.size()>3:return "合计 %d 将，单队最多 3 将，请先调整武将"%names.size()
	var seen={}
	for n in names:
		if n in seen or n not in s.heroes:return "武将归属有误"
		seen[n]=true
	var mix=base.total.slice(0,7)
	var warning=limit_issue(s,mix,base.total[7])
	return warning if warning else s.corps.issue(s,names,mix,mix)

func limit_issue(s,mix,food):
	if s.economy.modern:
		var cap=s.economy.provisions(s.corps.total(mix),mix,s.economy.court.rate(s,s.player).rations)
		if food>cap:return "携粮上限 %d，请先调粮或卸粮"%cap
	return ""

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
	if d.has("merge_to"):return merge_issue(s,base,d)
	if not d.team or not d.peer or d.team.size()>3 or d.peer.size()>3:return "每队须保留 1 至 3 名武将"
	var all=a.names+b.names
	for n in d.team+d.peer:
		if n not in all:return "武将归属有误"
		all.erase(n)
	if all:return "请保留所有武将"
	if d.team==a.names and d.peer==b.names and d.left==d.old:return "点箭头调兵调粮，点武将换队，或选择整队合并"
	for row in [[d.team,d.left,"左队"],[d.peer,right(d),"右队"]]:
		var mix=row[1].slice(0,7)
		var check=limit_issue(s,mix,row[1][7])
		if not check:check=s.corps.issue(s,row[0],mix,mix)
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
	if d.has("merge_to"):
		var keep=s.armies[d.merge_to]
		var drop=b if keep.id==a.id else a
		_join(s,keep,drop,d,remaining)
		return true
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

func _join(s,keep,drop,d,remaining):
	var count=keep.men+drop.men
	if count>0:
		keep.morale=roundi((float(keep.men)*keep.morale+float(drop.men)*drop.morale)/count)
	else:
		keep.morale=mini(keep.morale,drop.morale)
	keep.empty_days=maxi(keep.get("empty_days",0),drop.get("empty_days",0))
	keep.names=d.team+d.peer
	keep.mix=d.total.slice(0,7)
	keep.men=count
	keep.grain=d.total[7]
	for n in keep.names:
		s.heroes[n].march_day=s.state.day
		s.heroes[n].mp=remaining
	s.armies.erase(drop.id)
	s.scouting.erase(drop.id)
	# Follow orders use stable army ids, including those waiting in a queue.
	for other in s.armies.values():
		if other.target==drop.id:other.target=keep.id
		for order in other.queue:
			if order.size()>=3 and order[2]==drop.id:
				order[0]=keep.p
				order[2]=keep.id
	s.revision+=1
	s.sight.refresh(s)
	s.msg("已并入%s队 · %d 将 %d 兵 · 携粮 %d"%[keep.names[0],keep.names.size(),count,keep.grain])
