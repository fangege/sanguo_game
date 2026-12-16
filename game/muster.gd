extends RefCounted
func primary(s,e):
	var def=e.get("protect",false)
	var post=s.state.fords.get(e.p,s.cities.get(e.p))
	var left=post if def else s.armies[e.id]
	var right=s.armies[e.f] if e.f>=0 else post
	return [left,right]
func troop(s,a):
	if a.has("guard") or a.has("names"):return s.corps.sync(a).duplicate()
	return [a.men,0,0,0,0,0,0]
func scan(s,e):
	if e.has("aids") or e.kind!="提示":return
	e.aids=[]
	if e.other<=0:return
	var core=primary(s,e)
	for side in 2:
		var main=core[side]
		var center=e.p if not main.has("names") else main.p
		var area=s.links[center].duplicate()
		area.append(center)
		for o in s.armies.values()+s.cities.values():
			var town=o.has("guard")
			if o.side!=main.side or o.p not in area or o.get("aided",-1)==s.state.day:continue
			if o.p!=center and (not s.legal(o.p) or s.edge(o.p,center) in s.crossings):continue
			if is_same(o,core[0]) or is_same(o,core[1]):continue
			if not town and (o.port>=0 or o.retreat or not o.names):continue
			if town and o.p==e.p and e.f==-1:continue
			var size=o.guard if town else o.men
			if size<100:continue
			var names=s.economy.defenders(s,o) if town else o.names
			var amount=maxi(100,int(size*.005)*100) if town else size
			var ai=side==1 or e.get("bots",false)
			if ai and town and size<500:continue
			var angle=(s.point(o.p)-s.point(center)).angle()
			e.aids.append({side=side,town=town,key=o.p if town else o.id,p=o.p,title=o.title if town else names[0]+"队",names=names.duplicate(),max=size,n=amount,on=ai,angle=angle})
func source(s,r):return s.cities[r.key] if r.town else s.armies[r.key]
func strength(s,r):
	var o=source(s,r)
	return s.power(r.names,r.n,o.spirit if r.town else o.morale)*s.corps.weight(o,s.economy,"power")
func detachments(s,e):
	scan(s,e)
	var core=primary(s,e)
	var out=[]
	for side in 2:
		var v=troop(s,core[side])
		var f=e.force_left*s.growth.factor(e.plan) if side==0 else e.force_right*s.corps.total(v)/maxi(e.other,1)
		var power=f/maxi(1,s.corps.total(v))/s.growth.loss(e.plan if side==0 else e.enemy_plan)
		out.append({side=side,mix=v,names=e.right if side else e.left,index=-1,angle=0.,power=power})
	for i in e.aids.size():
		var r=e.aids[i]
		if r.on:out.append({side=r.side,mix=s.corps.portion(troop(s,source(s,r)),r.n),names=r.names,index=i,angle=r.angle,power=strength(s,r)/r.n})
	return out
func odds(s,e):
	var power=[e.force_left*s.growth.factor(e.plan),e.force_right*(e.other+e.get("reserve",0))/maxi(1,e.other)]
	for r in e.aids:
		if r.on:power[r.side]+=strength(s,r)
	return clampi(roundi(100.*power[0]/maxf(1,power[0]+power[1])),1,99)
func prepare(s,e,manual):
	scan(s,e)
	for o in primary(s,e):o.aided=s.state.day
	if not e.aids.any(func(r):return r.on):return manual
	var automatic=not manual
	if automatic:
		var chance=odds(s,e)
		var win=s.rng.randi_range(1,100)<=chance
		var cnt=e.other+e.get("reserve",0)
		var left=mini(e.own-1,roundi(e.own*(1.-chance*.01)*.52)) if win else e.own if e.get("protect",false) else ceili(e.own*.58)
		manual={win=win,lost=left,kill=cnt if win else mini(cnt-1,roundi(cnt*chance*.005)),automatic=true}
	for i in e.aids.size():
		var r=e.aids[i]
		if not r.on:continue
		var o=source(s,r)
		var won=manual.win==(r.side==0)
		var v=troop(s,o)
		var part=s.corps.portion(v,r.n)
		var left=manual.get("survivors",{}).get(i,part if not automatic else s.corps.portion(part,roundi(r.n*(.84 if won else .57))))
		r.loss=r.n-s.corps.total(left)
		o.mix=s.corps.add(s.corps.add(v,part,-1),left)
		o.aided=s.state.day
		s.growth.battle(s,r.names,won)
		for n in r.names:s.heroes[n].energy=maxi(0,s.heroes[n].energy-12)
		if r.town:o.guard-=r.loss
		else:
			o.men-=r.loss
			if o.side==s.player:s.stop(o)
			else:o.rest=2.
			o.pos=s.point(o.p)
			o.morale=clampi(o.morale+(4 if won else -17),10,100)
			if o.men<=0:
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
	var e={bots=true,kind="提示",p=p,id=a.id,f=-1 if town else b.id,own=a.men,other=d.men if town else b.men,plan=s.growth.best(s,a.names),force_left=s.economy.army_force(s,a),force_right=(d.power if town else s.economy.army_force(s,b))*s.growth.factor(plan)}
	if town:e.reserve=b.guard-d.men
	return prepare(s,e,{})
