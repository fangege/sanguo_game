extends SceneTree
# Observe the production siege lifecycle. No orders or outcomes are injected.
class Probe:
	extends "res://game/strategy/blockade.gd"
	var starts=0
	var ashore=0
	var attacks=0
	var illegal=0
	var ticks=0
	func verify(s,a,p):
		if a.port>=0 or a.voyage or a.p not in s.links[p] or not s.legal(a.p) or s.edge(a.p,p) in s.crossings or s.river.water.has_point(a.p) or s.nearest(a.pos)!=a.p:
			illegal+=1
			print("INVALID ",s.state.day," ",s.cities[p].title," ",a.p," -> ",p)
	func start(s,a,c,landing=false,after_tick=false):
		var fresh=not a.has("block")
		super.start(s,a,c,landing,after_tick)
		if fresh and a.has("block"):
			starts+=1
			verify(s,a,c.p)
			if a.get("landed",-1)==s.state.day:
				ashore+=1
				print("LAND ",s.state.day," ",c.title," ",a.p," -> ",c.p)
	func tick(s):
		for a in s.armies.values():
			if a.has("block"):
				ticks+=1
				verify(s,a,a.block)
		super.tick(s)
	func launch(s,a):
		if a.has("block"):
			attacks+=1
			verify(s,a,a.block)
		super.launch(s,a)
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
	var posts={}
	while (s.state.day<40 and not s.state.ends or s.event) and guard<5000:
		guard+=1
		if s.event:
			if s.event.kind=="宣战":s.answer_conflict(true)
			elif s.event.kind=="提示":
				s.resolve()
			else:s.event={}
			continue
		s.play_step(.125,"ai")
		for a in s.armies.values():
			if a.has("ford_watch") and a.p==a.ford_watch and not a.path:posts[a.id]=true
	print("DONE ",year," ",side," ",level," ",s.state.day," starts=",probe.starts," ticks=",probe.ticks," launches=",probe.attacks," landed=",probe.ashore," watches=",s.state.get("ford_orders",0)," posted=",posts.size()," invalid=",probe.illegal)
	quit(1 if guard>=5000 or probe.illegal or s.state.day<40 or probe.starts!=s.state.get("sieges",0) else 0)
