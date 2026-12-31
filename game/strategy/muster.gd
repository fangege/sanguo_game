extends RefCounted
# Build a temporary main force. The campaign keeps each unit's own men and mix.
func posted(s,a):
	return s.economy.modern and s.stationed(a) and s.cities[a.p].type=="city"

func teams(s,c):
	var out=[]
	for a in s.armies.values():
		if a.p==c.p and posted(s,a):out.append(a)
	out.sort_custom(func(a,b):return a.id<b.id)
	return out

func strength_at(s,c):
	var total=c.guard
	if c.has("squads"):return total
	for a in s.armies.values():
		if a.p==c.p and posted(s,a):total+=a.men
	return total

# Only the three field positions can be changed. The governor is added separately.
func can_choose(s):
	var e=s.event
	if e.get("kind")!="提示" or not e.get("protect",false) or e.get("sortie",false) or e.has("escape"):return false
	var c=s.cities.get(e.p)
	return c and c.side==s.player and c.type=="city" and s.economy.modern and s.encounter.pending.is_empty()

func choices(s,c):
	var places={}
	for n in c.pool:places[n]="指定守将" if n in c.leaders else "城内驻将"
	for a in teams(s,c):
		if a.men>0:
			for n in a.names:places[n]=a.names[0]+"队"
	for n in places.keys():
		var u=s.heroes.get(n)
		if n==c.gov or not u or u.injury or u.status in ["阵亡","被俘","流亡"]:places.erase(n)
	return places

func combat_score(u):
	return 2*u.war+u.lead

func recommend(s,places):
	var names=places.keys()
	names.sort_custom(func(x,y):
		var a=combat_score(s.heroes[x])
		var b=combat_score(s.heroes[y])
		return a>b or (a==b and x<y))
	if names.size()<=3:return names
	var adviser=names[0]
	for n in names:
		if s.heroes[n].wit>s.heroes[adviser].wit:adviser=n
	if s.heroes[adviser].wit<70:return names.slice(0,3)
	names.erase(adviser)
	return names.slice(0,2)+[adviser]

func choose(s,selected):
	if not can_choose(s):return false
	var e=s.event
	var c=s.cities[e.p]
	var eligible=choices(s,c)
	if selected.size()!=mini(3,eligible.size()):return false
	for n in selected:
		if not eligible.has(n) or selected.count(n)!=1:return false
	e.defense_order=selected.duplicate()
	var post=defense(s,c)
	var line=s.economy.line(s,post)
	e.left=line.names
	e.force_left=line.power*post.guard/maxf(1,line.men)
	e.rank=s.growth.rank(s,e.left)
	e.list_page=0
	s.growth.forecast(e,line.plan)
	return true

func defense(s,c):
	if not s.economy.modern or c.type!="city" or c.has("roster"):return c
	var post=c.duplicate(true)
	var governor=c.gov if s.economy.governed(s,c) else ""
	var candidates=[]
	post.squads=[]
	post.mix=s.corps.sync(post)
	for a in teams(s,c):
		post.squads.append(a.id)
		post.guard+=a.men
		post.mix=s.corps.add(post.mix,troop(s,a))
		for n in a.names:
			if n not in post.pool:post.pool.append(n)
			if a.men>0:candidates.append(n)
	# A confirmed order lives only on this encounter, including its settlement.
	var e=s.event
	if e.get("kind")=="提示" and e.get("p")==c.p and e.get("protect",false) and e.has("defense_order"):
		candidates=e.defense_order
	elif c.side!=s.player:
		var eligible=choices(s,c)
		if eligible.size()>3:candidates=recommend(s,eligible)
	post.roster=[]
	for n in candidates+s.economy.defenders(s,c,governor):
		if n==governor or n in post.roster or not s.heroes.has(n):continue
		var u=s.heroes[n]
		if u.injury or u.status in ["阵亡","被俘","流亡"]:continue
		post.roster.append(n)
		if post.roster.size()==3:break
	if governor:post.roster.append(governor)
	return post

# Assign survivors proportionally within each troop type. Carry the remainder
# forward so a soldier is never duplicated or lost to per-source rounding.
func restore_defense(s,c,post,survivors,fallen):
	if not post.has("squads"):
		if survivors and not fallen:c.mix=survivors.duplicate()
		return
	for key in ["pop","level","wall","leaders","spirit"]:c[key]=post[key]
	var base=post.mix.duplicate()
	var left=survivors.duplicate() if survivors else s.corps.portion(base,post.guard)
	for id in post.squads:
		var a=s.armies[id]
		var mix=troop(s,a)
		for k in 7:
			var n=roundi(float(left[k])*mix[k]/maxi(1,base[k]))
			base[k]-=mix[k]
			left[k]-=n
			mix[k]=n
		var count=s.corps.total(mix)
		if fallen or (not count and a.men>0):
			for n in a.names:
				if n not in c.pool:c.pool.append(n)
			if not fallen:s.economy.deposit(c,0,a.grain)
			s.armies.erase(id)
		else:
			a.mix=mix
			a.men=count
			s.trim_grain(a)
			a.aided=s.state.day
	c.mix=left
	c.guard=s.corps.total(left)

func primary(s,e):
	var def=e.get("protect",false)
	var post=s.state.fords.get(e.p,s.cities.get(e.p))
	if post and post.has("guard") and (def or e.f==-1) and not e.get("sortie",false):
		post=defense(s,post)
	var left=post if def else s.armies[e.id]
	var right=s.armies[e.f] if e.f>=0 else post
	return [left,right]
func troop(s,a):
	if a.has("guard") or a.has("names"):return s.corps.sync(a.duplicate(true))
	return [a.men,0,0,0,0,0,0]
func scan(s,e):
	if e.has("aids") or e.kind!="提示":return
	e.aids=[]
	if e.other<=0:return
	var core=primary(s,e)
	var siege=not e.get("sortie",false) and (e.f==-1 or e.get("protect",false)) and e.p in s.cities
	for side in 2:
		var main=core[side]
		var center=e.p if not main.has("names") else main.p
		var area=s.links[center].duplicate()
		area.append(center)
		for o in s.armies.values()+s.cities.values():
			var town=o.has("guard")
			if siege and o.p==e.p and (town or posted(s,o)):continue
			var allied=o.side!=main.side
			if allied and (not s.alliance.linked(s,o.side,main.side) or not s.peace.fighting(s,o.side,core[1-side].side) or not s.peace.fighting(s,main.side,core[1-side].side)):continue
			if o.p not in area or o.get("aided",-1)==s.state.day:continue
			if o.p!=center and (not s.legal(o.p) or s.edge(o.p,center) in s.crossings):continue
			if is_same(o,core[0]) or is_same(o,core[1]):continue
			if not town and (o.port>=0 or o.retreat or not o.names):continue
			if town and o.p==e.p and e.f==-1:continue
			var size=o.guard if town else o.men
			if size<100:continue
			var names=s.economy.defenders(s,o) if town else o.names
			var amount=maxi(100,int(size*.005)*100) if town else size
			var ai=allied or side==1 or e.get("bots",false)
			if ai and town and size<500:continue
			var angle=(s.point(o.p)-s.point(center)).angle()
			e.aids.append({allied=allied,side=side,town=town,key=o.p if town else o.id,p=o.p,title=o.title if town else names[0]+"队",names=names.duplicate(),max=size,n=amount,on=ai,angle=angle})
func source(s,r):return s.cities[r.key] if r.town else s.armies[r.key]
func strength(s,r):
	var o=source(s,r)
	return s.power(r.names,r.n,o.spirit if r.town else o.morale)*s.corps.weight(o.duplicate(true),s.economy,"power")
func against_wall(s,e,side):
	return not e.get("sortie",false) and e.p in s.cities and s.cities[e.p].wall>0 and (e.f==-1 or e.get("protect",false)) and side==int(e.get("protect",false))

func detachments(s,e):
	scan(s,e)
	var core=primary(s,e)
	var out=[]
	for side in 2:
		var v=troop(s,core[side])
		var f=e.force_left*s.growth.factor(e.plan) if side==0 else e.force_right*s.corps.total(v)/maxi(e.other,1)
		# Manual battles apply wall efficiency on impact. Remove the automatic penalty here.
		if against_wall(s,e,side):
			f*=s.economy.assault_weight(v,false)/maxf(.001,s.economy.assault_weight(v,true))
		var power=f/maxi(1,s.corps.total(v))/s.growth.loss(e.plan if side==0 else e.enemy_plan)
		out.append({side=side,mix=v,names=e.right if side else e.left,index=-1,angle=0.,power=power})
	for i in e.aids.size():
		var r=e.aids[i]
		if r.on:out.append({side=r.side,mix=s.corps.portion(troop(s,source(s,r)),r.n),names=r.names,index=i,angle=r.angle,power=strength(s,r)/r.n})
	return out
func odds(s,e):
	var power=[e.force_left*s.growth.factor(e.plan),e.force_right*(e.other+e.get("reserve",0))/maxi(1,e.other)]
	for r in e.aids:
		if not r.on:continue
		var amount=strength(s,r)
		if against_wall(s,e,r.side):
			var mix=troop(s,source(s,r))
			amount*=s.economy.assault_weight(mix,true)/maxf(.001,s.economy.assault_weight(mix,false))
		power[r.side]+=amount
	return clampi(roundi(100.*power[0]/maxf(1,power[0]+power[1])),1,99)
func prepare(s,e,manual):
	scan(s,e)
	var attacking=1 if e.get("protect",false) else 0
	var lead=primary(s,e)[attacking]
	if lead.has("op32") and lead.op32==e.p and e.p in s.cities and (e.f==-1 or e.get("protect",false)) and not e.get("sortie",false):
		s.strategy.count(s,"assaults")
		var attached=e.aids.filter(func(r):return r.on and not r.town and r.side==attacking and s.armies[r.key].get("op32",-1)==e.p and s.armies[r.key].side==lead.side)
		if attached:s.strategy.count(s,"joint_assaults")
	for o in primary(s,e):
		if o.has("squads"):s.cities[o.p].aided=s.state.day
		else:o.aided=s.state.day
	if not e.aids.any(func(r):return r.on):return manual
	for i in e.aids.size():
		var r=e.aids[i]
		if not r.on:continue
		var o=source(s,r)
		var won=manual.win==(r.side==0)
		var v=troop(s,o)
		var part=s.corps.portion(v,r.n)
		var left=manual.survivors[i]
		r.loss=r.n-s.corps.total(left)
		o.mix=s.corps.add(s.corps.add(v,part,-1),left)
		o.aided=s.state.day
		s.growth.battle(s,r.names,won)
		for n in r.names:s.heroes[n].energy=maxi(0,s.heroes[n].energy-12)
		if r.town:o.guard-=r.loss
		else:
			o.men-=r.loss
			s.trim_grain(o)
			if o.side==s.player and not o.has("block"):s.stop(o)
			else:o.rest=2.
			o.pos=s.point(o.p)
			o.morale=clampi(o.morale+(4 if won else -17),10,100)
			if o.men<=0:
				s.war.clear(s,o)
				var fates={}
				s.casualties(o.names,true,true,o.side,primary(s,e)[1-r.side].side,o.p,fates)
				r.fates=fates
				s.armies.erase(o.id)
	manual.aids=e.aids.duplicate(true)
	return manual

func bots(s,a,b,p):
	var town=b.has("guard")
	if a.side==s.player or b.side==s.player or (town and b.guard<=0):return {}
	var d=s.economy.line(s,b) if town else {}
	var ns=d.names if town else b.names
	var plan=s.growth.best(s,ns)
	var e={bots=true,kind="提示",p=p,id=a.id,f=-1 if town else b.id,own=a.men,other=d.men if town else b.men,plan=s.growth.best(s,a.names),force_left=s.economy.army_force(s,a,b if town else null),force_right=(d.power if town else s.economy.army_force(s,b))*s.growth.factor(plan)}
	if town:e.reserve=b.guard-d.men
	scan(s,e)
	if not e.aids.any(func(r):return r.on):return prepare(s,e,{})
	e.left=a.names
	e.right=ns
	e.enemy_plan=plan
	var groups=detachments(s,e)
	for group in groups:group.slot=group.index if group.index>=0 else -1-group.side
	var forecast={own=e.own,other=e.other+e.get("reserve",0),chance=odds(s,e)}
	var outcome=s.encounter.background(groups,forecast,s.rng)
	if not outcome:
		push_error("Invalid reinforcement result")
		return {}
	return prepare(s,e,outcome)
