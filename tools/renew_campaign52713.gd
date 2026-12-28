extends SceneTree
# Observer works with the previous and new production builds.
class Observe:
	extends "res://game/strategy/alliance.gd"
	func record(s,x,y,ok):
		var stats=situation(s)
		var fronts=s.state.get("fronts",{})
		var group="normal"
		var kind="AP" if s.player in [x,y] else "AA"
		if s.player==x:
			var other=y
			y=x
			x=other
		var shared="none"
		for z in stats:
			if z in [x,y] or z in s.state.defeated or s.at_peace(x,z) or s.at_peace(y,z):continue
			if s.peace.key(x,z) in fronts and s.peace.key(y,z) in fronts:
				shared="direct"
				if stats[z].men>maxi(stats[x].men,stats[y].men):group="strong"
			elif shared=="none" and war(s,x,z) and war(s,y,z):shared="indirect"
		print("RESULT ",kind," ",group," ",int(not ok)," ",s.state.day," ",x," ",y," ",shared)
	func ratify(s,x,y,renew=false):
		if renew and linked(s,x,y) and remaining(s,x,y)==0:record(s,x,y,true)
		var ok=super.ratify(s,x,y,renew)
		if renew and not ok:print("ERROR ratification")
		return ok
	func end(s,x,y):
		if x not in s.state.defeated and y not in s.state.defeated and remaining(s,x,y)==0 and linked(s,x,y) and s.total(x)>0 and s.total(y)>0:record(s,x,y,false)
		super.end(s,x,y)
func _initialize():
	var args=OS.get_cmdline_user_args()
	var s=load("res://game/strategy/campaign.gd").new()
	var a=Observe.new()
	s.alliance=a
	var me=args[1]
	s.reset(me,args[0])
	var key=int(args[2]) if args.size()>2 else 52712
	s.rng.seed=key
	s.ai.configure(s,0,{},key)
	s.state.difficulty=1
	var i=0
	while (s.state.day<40 and not s.state.ends or s.event or a.pending(s)) and i<5000:
		i+=1
		if s.event:
			if s.event.kind=="宣战":s.answer_conflict(true)
			elif s.event.kind=="提示":s.resolve()
			else:s.event={}
			continue
		if a.pending(s):
			a.answer(s,true)
			continue
		s.play_step(.125,"ai")
	print("DONE ",args," ",s.state.day," ",s.state.ends," ",i)
	quit(int(i>=5000))
