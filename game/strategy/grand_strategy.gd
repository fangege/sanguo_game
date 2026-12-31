extends RefCounted
# Per-campaign operational orders. Only plain values in state survive a save.
const Sight=preload("res://game/strategy/visibility.gd")
var operations=preload("res://game/strategy/expedition.gd").new()
var intel={}
var pressure={}
var ranks={}
var sizes={}

func plan(s,x):
	return s.state.get("plans32",{}).get(x,{})

func count(s,key,n=1):
	var b=s.state.get("record32",{})
	b[key]=b.get(key,0)+n
	s.state.record32=b

func valid(data,starts):
	if not data.get("plans32",{}) is Dictionary or not data.get("record32",{}) is Dictionary:return false
	for x in data.get("plans32",{}):
		var q=data.plans32[x]
		if x not in starts or not q is Dictionary or not q.get("bases") is Array:return false
		if q.get("enemy") not in starts and q.get("enemy")!="":return false
		if not q.get("phase") is String or not q.get("jobs") is Dictionary:return false
		for k in ["since","target","until","quota","strength","next_talk","avoid","loss","ready"]:
			if typeof(q.get(k))!=TYPE_INT:return false
		if q.target!=-1 and q.target not in data.cities:return false
		if q.phase=="进攻" and typeof(q.get("size"))!=TYPE_INT:return false
		for p in q.bases+q.jobs.keys():
			if p not in data.cities:return false
	for a in data.armies.values():
		if a.has("op32"):
			if a.op32 not in data.cities or a.get("role32") not in ["主攻","协攻","侧翼","预备","截援"]:return false
			for k in ["post32","started32","departure","wave32"]:
				if typeof(a.get(k))!=TYPE_INT:return false
		if a.has("move32") and (a.move32 not in data.cities or typeof(a.get("departure"))!=TYPE_INT):return false
	return true

func visible(s,x,p):
	return not s.state.get("fog",false) or x not in intel or p in intel[x]

func observe(s,x):
	if not s.state.get("fog",false):return
	var view=Sight.new()
	var friends=[x]+s.alliance.partners(s,x)
	for c in s.cities.values():
		if c.side in friends:view.reveal(s,c.p,4)
	for a in s.armies.values():
		if a.side in friends:view.reveal(s,s.sight.tile(s,a),3)
	for p in s.state.fords:
		if s.state.fords[p].side in friends:view.reveal(s,p,0)
	intel[x]=view.lit

func rest(s,phase,turns,avoid=-1):
	return {phase=phase,enemy="",target=-1,since=s.state.day,until=s.state.day+turns,bases=[],jobs={},quota=0,strength=0,next_talk=0,avoid=avoid,loss=0,ready=0}

func cities(s,x):
	return s.cities.values().filter(func(c):return c.side==x and c.type=="city")

func defence(s,x,d):
	if not visible(s,x,d.p):return 1200+600*d.level if d.type=="city" else 2200
	var n=s.muster.strength_at(s,d)
	for b in s.armies.values():
		if b.side==d.side and not s.stationed(b) and not b.retreat and b.port<0 and visible(s,x,b.p) and s.point(b.p).distance_to(s.point(d.p))<4*s.STEP:n+=int(b.men*.65)
	return n

func select(s,x,towns,old,skip=-1):
	var opts=[]
	var style=s.ai.profile(s,x)
	var own=0
	var cash=s.economy.funds[x]
	var top=0
	for c in towns:
		var n=maxi(0,s.muster.strength_at(s,c)-keep(s,c))
		own+=n
		top=maxi(top,n)
	if top<1000 or cash<1600:return rest(s,"休养生息",3)
	var wars={}
	for side in s.cfg.starts:
		if x==side or s.at_peace(x,side) or side in s.state.defeated:continue
		var other=0
		for z in s.cfg.starts:
			if z not in [x,side] and s.peace.key(z,side) in s.state.get("fronts",{}):other+=1
		wars[side]=[s.peace.fighting(s,x,side),other,s.alliance.partners(s,side).size()]
	for d in s.cities.values():
		if d.p==skip or d.side not in wars or s.war.current(s,d):continue
		var info=wars[d.side]
		var need=defence(s,x,d)
		var dist=INF
		for c in towns:dist=minf(dist,s.point(c.p).distance_to(s.point(d.p))/s.STEP)
		var value=12 if d.type=="city" else 8 if d.type=="gate" else 4
		if d.id==s.cfg.starts[d.side].capital:value+=4
		var score=value+minf(25.,20.*own/maxi(1800,need+1000))+mini(15,info[1]*8)-dist*2.7
		score+=clampf(cash/3000.-dist*.4,-8.,10.)-info[2]*4+(14 if info[0] else 0)
		# Favour a reachable breach over the same heavily defended capital.
		score-=minf(42.,need*.003)+s.war.DAYS[s.war.tier(d)]*1.1
		score-=maxf(0.,need-top)*.0015
		if d.p==old.get("avoid",-1):score-=26
		if style=="guard" and not info[0]:score-=5
		if style=="ride" and d.type=="city":score+=s.corps.db.cities[d.id].horses
		if style=="rush" and d.type=="city":score+=4
		opts.append({d=d,score=score,need=need})
	opts.sort_custom(func(a,b):return a.score>b.score)
	var best={}
	var evaluated=0
	for row in opts.slice(0,10):
		if evaluated>=3:break
		var d=row.d
		var bases=[]
		var ordered=towns.duplicate()
		ordered.sort_custom(func(a,b):return s.point(a.p).distance_squared_to(s.point(d.p))<s.point(b.p).distance_squared_to(s.point(d.p)))
		for c in ordered.slice(0,8):
			if s.war.current(s,c) or pressure.get(c.p,0)>c.guard:continue
			var path=s.path(c.p,d.p,x)
			if not path or path.size()>26:continue
			var days=s.travel_days(c.p,path,c.mix)
			if days>10:continue
			bases.append({p=c.p,days=days,score=c.guard*.00055+mini(4,c.pool.size())*.55+mini(3,c.grain/5000)-days})
		if not bases:continue
		bases.sort_custom(func(a,b):return a.score>b.score)
		# Compare the nearby troops that can actually march, not national totals.
		var local=0
		var largest=0
		for base in bases:
			var c=s.cities[base.p]
			var force=mini(maxi(0,c.guard-keep(s,c)),mini(3,c.pool.size())*4000)
			for unit in s.muster.teams(s,c):force=maxi(force,unit.men)
			force=mini(force,int(c.grain*4/maxi(1,base.days+3)))
			local+=force
			largest=maxi(largest,force)
		var score=row.score+bases[0].score*2+minf(4,bases.size()*1.5)
		score+=clampf(10.*local/maxi(row.need,1200)-12.,-12.,10.)
		if largest<(s.war.minimum(d) if visible(s,x,d.p) else int(row.need*.5)):score-=18
		evaluated+=1
		if best and best.score>=score:continue
		var q=rest(s,"扩张发展",8)
		q.target=d.p
		q.enemy=d.side
		q.strength=row.need
		q.quota=clampi(ceili(row.need*1.55),1800,maxi(1800,int(own*.8)))
		if towns.size()>=4:q.quota=maxi(q.quota,mini(int(own*.65),maxi(6000,row.need*3)))
		for item in bases.slice(0,mini(3,maxi(1,ceili(towns.size()*.55)))):q.bases.append(item.p)
		best={score=score,q=q}
		if evaluated>=2 and score>row.score+10:break
	if not best:return rest(s,"休养生息",3)
	if skip<0:count(s,"plans")
	return best.q

func keep(s,c):
	var capital=c.id==s.cfg.starts[c.side].capital
	var cap=s.economy.limits(c).guard
	var floor_men=mini(2800,ceili(cap*.42)) if capital else mini(2000,ceili(cap*.28))
	return maxi(900,maxi(floor_men,mini(c.guard,pressure.get(c.p,0))))

func focus(s,c,z):
	var job=role(s,c)
	var emergency=job=="急防"
	var ratio=float(c.pop)/maxi(1,z.pop)
	var occupied=float(c.guard)/maxi(1,z.guard)
	var mark={"急防":1.,"集结":.95,"前线":.8,"都城":.7,"兵源":.62,"发展":.27}.get(job,.3)
	if not emergency:
		if ratio<.3:return "发展"
		if s.economy.funds[c.side]<400 or c.grain<1000:return "发展" if ratio<1. else "均衡"
		if ratio<.5 and occupied>.32:return "发展" if job=="发展" else "均衡"
		if c.level<s.Works.POP.size() and c.pop<s.Works.POP[c.level] and s.Works.POP[c.level]-c.pop<1400 and occupied>.45:return "发展"
	if occupied<mark and (job in ["急防","集结","兵源"] or occupied<mark*.85):return "征兵"
	if job=="发展" and ratio<1.:return "发展"
	if occupied>=mark and ratio<.8 and job not in ["急防","集结"]:return "发展"
	return "均衡"

func role(s,c):
	return plan(s,c.side).get("jobs",{}).get(c.p,"发展")

func priorities(s,c,v,data):
	match role(s,c):
		"急防","前线":v[0]+=65;v[8]+=68;v[1]+=40
		"集结":v[1]+=80;v[5]+=50;v[10]+=60;v[0]+=35
		"兵源":v[5]+=54;v[4]+=38;v[1]+=24
		"都城":v[3]+=45;v[7]+=50;v[0]+=40
		_:v[4]+=58;v[2]+=9*data.agri;v[3]+=10*data.commerce;v[7]+=30
	if data.horses>=4:v[6]+=46
	if data.iron>=4:v[9]+=48

func assign(s,x,towns,q):
	q.jobs={}
	var cap=s.cfg.starts[x].capital
	var rear=[]
	for c in towns:
		var job="发展"
		if ranks.get(c.p,0)==2 or pressure.get(c.p,0)>0:job="急防"
		elif c.p in q.bases:job="集结"
		elif c.p in ranks:job="前线"
		elif c.id==cap:job="都城"
		else:rear.append(c)
		q.jobs[c.p]=job
	if rear.size()>=2 and q.target>=0:
		rear.sort_custom(func(a,b):return a.pop+8000*s.Works.level(a,"校场")>b.pop+8000*s.Works.level(b,"校场"))
		for c in rear.slice(0,ceili(rear.size()*.32)):q.jobs[c.p]="兵源"

func daily(s):
	if not s.economy.modern or not s.economy.rules.ai.active or s.state.ends:return
	if not s.state.has("plans32"):s.state.plans32={}
	intel.clear()
	pressure={}
	sizes={}
	for x in s.cfg.starts:
		if x!=s.player and x not in s.state.defeated:observe(s,x)
	ranks=s.freight.supply.frontlines.classify(s)
	for p in ranks:
		if ranks[p]!=2:continue
		var c=s.cities[p]
		var area=s.freight.supply.frontlines.area(s,p)
		for a in s.armies.values():
			if a.side!=c.side and a.men>0 and not a.retreat and a.port<0 and area.get(a.p,99)<=4 and visible(s,c.side,a.p) and s.peace.fighting(s,c.side,a.side):
				pressure[p]=pressure.get(p,0)+a.men
	for x in s.cfg.starts:
		if x==s.player or x in s.state.defeated:continue
		var towns=cities(s,x)
		sizes[x]=towns.size()
		var q=plan(s,x)
		# Local relief is handled by the regent. A large realm need not abandon
		# an ongoing siege at the first attack on an outlying town.
		var threatened=towns.filter(func(c):return s.war.current(s,c))
		var crisis=towns.any(func(c):return c.id==s.cfg.starts[x].capital and (s.war.current(s,c) or pressure.get(c.p,0)>c.guard*1.25))
		if threatened and (threatened.size()*4>=towns.size() or q.get("phase","")!="进攻"):crisis=true
		if q and q.target>=0:
			var d=s.cities[q.target]
			q.bases=q.bases.filter(func(p):return s.cities[p].side==x)
			var live=operations.columns(s,x,q)
			var active=q.phase=="进攻"
			if crisis or d.side!=q.enemy or s.at_peace(x,q.enemy) or not q.bases or (active and (not live or s.state.day>q.until)):
				operations.recall(s,live)
				q=rest(s,"战略防御" if crisis else "战后恢复" if d.side==x else "战略撤退",3,q.target)
			elif not active:
				q.phase="战争准备"
				q.strength=defence(s,x,d)
				if s.state.day>q.until:q=rest(s,"休养生息",1,q.target)
		if crisis and (not q or q.target<0):q=rest(s,"战略防御",2)
		if not q or (q.target<0 and s.state.day>=q.until):q=select(s,x,towns,q)
		s.state.plans32[x]=q
		assign(s,x,towns,q)
		if q.phase=="战争准备":talk(s,x,q)
		if q.phase=="进攻":operations.review(s,x,q)
		if q.target>=0:
			for p in q.bases:ranks[p]=maxi(1,ranks.get(p,0))

func talk(s,x,q):
	if q.next_talk>s.state.day or s.event:return
	q.next_talk=s.state.day+(4 if s.ai.level(s)==0 else 2)
	for y in s.cfg.starts:
		if y in [x,q.enemy] or y in s.state.defeated or s.at_peace(x,y):continue
		if s.peace.key(x,y) not in s.state.get("fronts",{}):continue
		if not (s.peace.reach(s,x,y,false) or s.peace.reach(s,y,x,false)):continue
		if s.alliance.pending(s).get("peace32",false) and s.alliance.pending(s).side==x and y==s.player:continue
		var gift=mini(1200,maxi(0,int((s.economy.funds[x]-3000)*.06)))
		if y==s.player:
			if not s.alliance.pending(s) and s.state.day>=s.state.get("talk_after32",0) and s.alliance.partners(s,y).all(func(z):return s.alliance.remaining(s,y,z)>1):
				s.state.invitation={side=x,renew=false,peace32=true,gift=gift}
				s.state.talk_after32=s.state.day+8
				count(s,"offers")
			continue
		var interest=plan(s,y).get("enemy","")
		var stats=s.alliance.situation(s)
		var balance=stats[x].men-float(stats[y].men)
		var value=balance*.05+gift+(700 if interest and interest!=x else -1150 if interest==x else 0)
		if s.cities.values().any(func(c):return c.side==x and s.war.current(s,c) and s.war.current(s,c).side==y):value-=1400
		count(s,"talks")
		if value>=300 and not (interest==x and plan(s,y).get("phase")=="进攻"):ratify_peace(s,x,y,gift)
		else:q.loss=1
		return

func ratify_peace(s,x,y,gift):
	if s.at_peace(x,y) or not s.peace.fighting(s,x,y) or s.economy.funds[x]<gift or gift<0:return false
	if not (s.peace.reach(s,x,y,false) or s.peace.reach(s,y,x,false)):return false
	var k=s.peace.key(x,y)
	if not s.state.has("truces"):s.state.truces={}
	s.state.get("fronts",{}).erase(k)
	s.state.truces[k]=s.state.day+s.peace.LENGTH
	s.economy.funds[x]-=gift
	s.economy.funds[y]+=gift
	for a in s.armies.values():
		if a.side in [x,y] and s.peace.conflicts(s,a):s.peace.cancel(s,a)
	count(s,"treaties")
	s.revision+=1
	return true

func affinity(s,x,y):
	var enemy=plan(s,x).get("enemy","")
	if not enemy or x==s.player:return 0
	if y==enemy or s.alliance.linked(s,y,enemy):return -200
	if s.peace.fighting(s,y,enemy):return 40
	return 12 if s.ai.level(s)>0 else 0
