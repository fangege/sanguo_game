extends SceneTree
class Probe:
	extends "res://game/corps.gd"
	var gross=[0,0,0]
	var filled=[0,0,0]
	var spent=[0,0,0]
	var refunds=[0,0,0]
	var sites=[{},{},{}]
	var calls=0
	var recruited=[0,0,0,0,0,0,0]
	var illegal=0
	func produce(c,bonus,booked=[0,0,0]):
		var before=c.material.duplicate()
		super.produce(c,bonus,booked)
		if c.type!="city":return
		var y=output(c,bonus)
		for j in 3:
			gross[j]+=y[j]
			filled[j]+=c.material[j]-before[j]
	func record(c,before):
		if c.type!="city":return
		for j in 3:
			var diff=c.material[j]-before[j]
			spent[j]+=maxi(0,-diff)
			refunds[j]+=maxi(0,diff)
			if diff<0:sites[j][c.id]=1
	func equip(c,v,old=ZERO):
		var before=c.material.duplicate()
		if conflict(c,v,old):illegal+=1
		if c.type=="city":
			for j in 7:recruited[j]+=maxi(0,v[j]-old[j])
		super.equip(c,v,old)
		calls+=1
		record(c,before)
	func recover_material(c,v):
		var before=c.material.duplicate()
		super.recover_material(c,v)
		record(c,before)
var s
var p
func report():
	var a=[]
	for c in s.cities.values():
		if c.type!="city":continue
		var d=s.corps.db.cities[c.id]
		a.append([c.title,c.side,c.material,p.depot(c),[d.horses,d.iron,d.wood],c.guard,c.pop,p.output(c),c.level])
	print(JSON.stringify({turn=s.state.day,recruited=p.recruited,illegal=p.illegal,stock=a,gross=p.gross,actual=p.filled,spent=p.spent,refund=p.refunds,sites=p.sites.map(func(t):return t.size()),calls=p.calls,battles=s.state.ai_battles,conquests=s.state.conquests,sieges=s.state.get("sieges",0)}))
func _initialize():
	var args=OS.get_cmdline_user_args()
	s=load("res://game/strategy/campaign.gd").new()
	p=Probe.new()
	s.corps=p
	s.economy.corps=p
	seed(int(args[2]))
	s.reset(args[1],args[0],args[1]=="")
	s.rng.seed=int(args[2])
	s.ai.configure(s,0,{},int(args[2]))
	s.state.difficulty=1
	var guard=0
	var last=-1
	while s.state.day<60 and not s.state.ends and guard<10000:
		guard+=1
		if s.event:
			if s.event.kind=="宣战":s.answer_conflict(true)
			elif s.event.kind=="提示":s.resolve()
			else:s.event={}
			continue
		if last!=s.state.day:
			last=s.state.day
			if last in [0,5,10,20,30,40,50]:report()
		s.play_step(.125,"ai")
	report()
	quit(1 if p.illegal or s.state.day<60 else 0)
