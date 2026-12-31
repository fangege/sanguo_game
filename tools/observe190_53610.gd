extends SceneTree
# Read-only observation around the release methods. No change to routes, costs or orders.
class FreightLog extends "res://game/strategy/freight.gd":
	func dispatch(s,side,origin,dest,v,auto_store=true,uid=-1,k=-1):
		var order=super.dispatch(s,side,origin,dest,v,auto_store,uid,k)
		if order>0:
			print("SHIP ",JSON.stringify([s.state.day,order,side,s.cities[origin].title,"army" if uid>=0 else s.cities[dest].type,"队伍"+str(uid) if uid>=0 else s.cities[dest].title,v[4],v[3]]))
		return order

class OrderLog extends "res://game/strategy/grand_strategy.gd":
	var assigned={}
	func count(s,key,n=1):
		super.count(s,key,n)
		if key=="relief_food":
			var cart=s.state.convoys.back()
			var c=s.cities[cart.dest]
			print("AID ",JSON.stringify([s.state.day,cart.id,cart.side,c.title,n,c.get("famine",{}).get("days",0)]))
		if key=="raid_response":
			for a in s.armies.values():
				if not a.has("chase_raid") or a.departure!=s.state.day or assigned.get(a.id,-1)==a.departure:continue
				assigned[a.id]=a.departure
				var b=s.armies[a.chase_raid]
				print("CHASE ",JSON.stringify([s.state.day,a.id,a.side,s.cities[a.origin].title,s.cities[b.raid].title,a.names[0],a.men,b.id,b.side,b.names[0],b.men]))

var failures=0
var peak=0
var formations=[0,0,0,0]
var modes={}
var roles={}
var active={}
var changes=0
var windows=[]
var saved=0
var joined=0
var issued={}
var leaders={}
var assaults={}
var last={}
var record={}
func check(ok,msg):
	if not ok:
		if failures<10:print("FAIL ",msg)
		failures+=1

func sample(s,verbose):
	var names={}
	for c in s.cities.values():
		if c.p in last and last[c.p]!=c.side:changes+=1
		last[c.p]=c.side
		check(c.guard>=0 and c.grain>=0 and c.pop>=0 and c.material.min()>=0 and c.mix.min()>=0 and s.corps.total(c.mix)==c.guard,c.title)
		for n in c.pool:
			check(n not in names,"城内重复 "+n)
			names[n]=1
		if c.type!="city" or c.side==s.player:continue
		var m=s.economy.city_focus(s,c)
		modes[m]=modes.get(m,0)+1
		if s.state.has("plans32"):
			var job=s.strategy.role(s,c)
			roles[job]=roles.get(job,0)+1
	for t in s.state.convoys:check(t.cargo.min()>=0 and s.corps.total(t.get("troops",[]))==t.cargo[3],"convoy")
	for a in s.armies.values():
		for n in a.names:
			check(n not in names,"重复调将 "+n)
			names[n]=1
		check(a.grain<=s.grain_base(a),"overload "+str([s.state.day,a.id,a.men,a.grain,s.grain_base(a),a.mode]))
		check(a.men>=0 and a.grain>=0 and a.names.size() in [1,2,3] and s.corps.total(a.mix)==a.men and a.mix.min()>=0,"army "+str([s.state.day,a.id,a.men,a.grain,a.names,a.mix,a.mode]))
		if a.side==s.player:continue
		if a.has("block"):
			var siege_id=[a.id,a.get("wave32",-1),a.block]
			assaults[siege_id]=true
			if a.has("op32"):
				var nearby=s.armies.values().filter(func(b):return b.side==a.side and b.id!=a.id and b.get("op32",-1)==a.op32 and s.strategy.operations.nearby(s,b,a) and b.men>=100)
				if nearby and siege_id not in leaders:
					leaders[siege_id]=true
					joined+=1
					windows.append(s.state.day-active.get(siege_id,s.state.day))
				if siege_id not in active:active[siege_id]=s.state.day
		var ticket=[a.id,a.get("wave32",-1)]
		if ticket not in issued and a.has("op32"):
			issued[ticket]=true
			formations[a.names.size()]+=1
			check(a.men<=s.capacity(a.names),"capacity")
			if verbose:print("ORDER ",s.state.day," ",a.side," ",a.role32," ",s.cities[a.origin].title," -> ",s.cities[a.op32].title," ",a.names," ",a.men," 出发 ",a.departure)
	for x in s.state.get("plans32",{}):
		var q=s.state.plans32[x]
		if q.phase=="进攻":peak=maxi(peak,q.size)
		if verbose and s.state.day%5==0:print("PLAN ",s.state.day," ",x," ",q.phase," ",q.enemy," ",s.cities[q.target].title if q.target>=0 else ""," ",q.quota," ",q.bases)
func _initialize():
	var args=OS.get_cmdline_user_args()
	var year=args[0]
	var limit=int(args[1])
	var difficulty=int(args[2])
	var key=int(args[3])
	var me=args[4] if args.size()>4 and args[4]!="all" else ""
	seed(key)
	var s=load("res://game/strategy/campaign.gd").new()
	s.freight=FreightLog.new()
	s.reset(me,year,me=="",args.has("fog"))
	s.strategy=OrderLog.new()
	s.rng.seed=key
	s.ai.configure(s,1,{},key)
	s.state.difficulty=difficulty
	var steps=0
	var day=-1
	while s.state.day<limit and not s.state.ends and steps<limit*200:
		steps+=1
		if s.event:
			if s.event.kind=="宣战":s.answer_conflict(true)
			elif s.event.kind=="提示":s.resolve()
			elif s.event.kind=="战报":s.event={}
			else:check(false,s.event.kind);break
			continue
		if s.alliance.pending(s):
			s.alliance.answer(s,steps%2==0)
			continue
		if day!=s.state.day:
			day=s.state.day
			snapshot(s)
			sample(s,args.has("verbose"))
			if me and day%10==0:
				if s.save_game("user://test5327.dat") and s.load_game("user://test5327.dat"):saved+=1
				else:check(false,"save/load "+str(day))
			if day%20==0:print("STEP ",day," ",s.state.get("record32",{})," ",changes)
		s.play_step(.125,"ai")
	snapshot(s)
	sample(s,false)
	check(steps<limit*200,"timeout")
	print("RESULT ",JSON.stringify({year=year,level=difficulty,key=key,me=me,turns=s.state.day,ends=s.state.ends,steps=steps,peak=peak,formations=formations,changes=changes,besiegers=assaults.size(),joined=joined,delays=windows,roles=roles,modes=modes,record=s.state.get("record32",{}),errors=failures,loads=saved}))
	quit(1 if failures else 0)
func snapshot(s):
	var rows={}
	var sites={}
	var famine=[]
	var raids=[]
	for c in s.cities.values():
		if c.has("famine"):famine.append([c.side,c.title,c.famine.days,c.famine.guard,c.famine.pop])
	for a in s.armies.values():
		if s.raid.active(s,a):raids.append([a.id,a.side,s.cities[a.raid].title,a.raid_enemy,a.men,not not s.war.current(s,s.cities[a.raid]),a.has("raid_goal")])
	for x in s.cfg.starts:
		rows[x]={name=s.side_name(x),city=0,gate=0,port=0,guard=0,army=0,convoy=0,food=0,field=0}
	for c in s.cities.values():
		var f=rows[c.side]
		f[c.type]+=1
		f.guard+=c.guard
		f.food+=c.grain
		sites[c.title]=[c.side,c.type,c.guard]
	for a in s.armies.values():
		rows[a.side].army+=a.men
		if not s.stationed(a):rows[a.side].field+=a.men
	for v in s.state.convoys: rows[v.side].convoy+=v.cargo[3]
	for x in rows:
		var r=rows[x]
		r.men=r.guard+r.army+r.convoy
		check(s.total(x)==r.city+r.gate+r.port,"site count")
		check((x in s.state.defeated)==(s.total(x)==0),"status "+str(x))
	print("OBS ",JSON.stringify({turn=s.state.day,raids=raids,famine=famine,ends=s.state.ends,rows=rows,sites=sites,record=s.state.get("record32",{}),defeated=s.state.defeated}))
