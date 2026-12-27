extends SceneTree
# Observe the production siege lifecycle. No orders or outcomes are injected.
class Probe:
	extends "res://game/strategy/blockade.gd"
	var rows=[]
	var active={}
	var pending_report={}
	func start(s,a,c,landing=false,after_tick=false):
		var fresh=not a.has("block")
		super.start(s,a,c,landing,after_tick)
		if fresh and a.has("block") and a.side!=s.player:
			var r={"city":c.title,"type":c.type,"day":s.state.day,"def":c.side,"att":a.side,"need":a.need,"result":"ongoing","sorties":0,"odds":[],"men":a.men,"guard":s.muster.strength_at(s,c)}
			rows.append(r)
			active[a.id]=r
	func estimate(s,a,c,early=false):
		var n=super.estimate(s,a,c,early)
		if not early and a.get("id",-1) in active:active[a.id].odds.append(n)
		return n
	func sortie(s,c,forced=false):
		var a=current(s,c)
		if a and a.id in active:active[a.id].sorties+=1
		super.sortie(s,c,forced)
	func launch(s,a):
		var r=active.get(a.id,{})
		if not r or not a.has("block"):
			super.launch(s,a)
			return
		var c=s.cities[a.block]
		var guarded=s.muster.strength_at(s,c)>0
		var low=a.grain<=s.economy.ration(a,s)
		var ready=a.get("ready",false)
		super.launch(s,a)
		if a.has("block") or r.result in ["cancel","starved"]:return
		r.result="assault" if guarded else "empty"
		r.low=low
		r.ready=ready
		if guarded:
			if r.elapsed<r.need:push_error("premature assault")
			if c.side==s.player and s.event:pending_report=r
			else:r.won=c.side==r.att
	func cancel(s,a):
		if a.id in active:active[a.id].result="starved" if a.grain<=0 else "cancel"
		super.cancel(s,a)
	func clear(s,a):
		if a.id in active:
			var r=active[a.id]
			r.elapsed=a.get("elapsed",-1)
			r.end=s.state.day
			r.grain=a.grain
			if r.result=="ongoing":r.result="other"
			active.erase(a.id)
		super.clear(s,a)
func _initialize():
	var args=OS.get_cmdline_user_args()
	var year=args[0]
	var side=args[1]
	var level=int(args[2])
	var key=int(args[3]) if args.size()>3 else 1234
	var s=load("res://game/strategy/campaign.gd").new()
	var probe=Probe.new()
	s.war=probe
	s.economy.war=probe
	s.reset(side,year,side=="")
	s.rng.seed=key
	s.ai.configure(s,0,{},key)
	s.state.difficulty=level
	var guard=0
	while (s.state.day<40 and not s.state.ends or s.event) and guard<5000:
		guard+=1
		if s.event:
			if s.event.kind=="宣战":s.answer_conflict(true)
			elif s.event.kind=="提示":
				var p=s.event.p
				s.resolve()
				if probe.pending_report:
					probe.pending_report.won=s.cities[p].side==probe.pending_report.att
					probe.pending_report={}
			else:s.event={}
			continue
		s.play_step(.125,"ai")
		if s.state.day and s.state.day%10==0 and s.state.clock==0:print("DAY ",s.state.day)
	for r in probe.rows:print("ROW ",JSON.stringify(r))
	print("DONE ",year," ",side," ",level," ",s.state.day," ",probe.rows.size()," ",s.state.get("sieges",0))
	quit(1 if guard>=5000 or probe.pending_report else 0)
