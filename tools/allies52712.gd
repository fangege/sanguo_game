extends SceneTree
const FILE="user://allies52712.save"
const MATES=["cao","shao","ma"]
var tests=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,name):
	tests+=1
	if not ok:
		print("FAIL ",name)
		failures+=1

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("dong","190")
	var ui=load("res://game/controls_test.gd").new()
	var s=g.sim
	var a=s.alliance
	var me=s.player
	if OS.get_cmdline_user_args().has("baseline"):
		a.ratify(s,me,"cao")
		s.economy.rules.ai.active=false
		for i in 4:s.daily()
		var ok=s.save_game(FILE)
		print("OLD SAVE ",ok)
		quit(int(not ok))
		return
	if FileAccess.file_exists(FILE):
		check(s.load_game(FILE) and a.remaining(s,me,"cao")==6 and a.linked(s,"cao",me),"old save period")
		check(a.ratify(s,me,"ma") and a.remaining(s,me,"cao")==6 and a.remaining(s,me,"ma")==10,"independent terms")
		print("MIGRATION ",a.partners(s,me)," remaining ",a.remaining(s,me,"cao")," ",a.remaining(s,me,"ma"))
		s.state.day=10
		a.daily(s)
		check(a.pending(s).get("side")=="cao","only due")
		a.answer(s,false)
		check(a.partners(s,me)==["ma"] and a.remaining(s,me,"ma")==4,"other preserved")
	s.reset(me,"190",false,true)
	var money=s.economy.funds[me]
	for side in MATES:
		check(a.ratify(s,me,side),"add "+side)
		check(a.linked(s,side,me) and a.linked(s,me,side),"bilateral")
		check(s.sight.shared(s,side) and s.sight.seen(s.by_id[s.cfg.starts[side].capital]),"fog "+side)
		check(s.borrowed(me,s.by_id[s.cfg.starts[side].capital]),"passage "+side)
	check(not a.linked(s,"cao","ma") and not a.linked(s,me,me),"nontransitive")
	check(not a.ratify(s,me,"cao") and not a.ratify(s,me,"cao",true),"duplicate")
	check(not a.ratify(s,me,"jian") and not a.ratify(s,"jian",me),"cap both ways")
	check("已满" in a.propose(s,"jian",500) and s.economy.funds[me]==money,"no lost gold")
	check(a.valid(s.state,s.cfg.starts),"valid triple")
	var bad=s.state.duplicate(true)
	bad.allies[me].jian=10
	bad.allies.jian={dong=10}
	check(not a.valid(bad,s.cfg.starts),"over cap save")
	bad=s.state.duplicate(true)
	bad.allies.cao[me]=5
	check(not a.valid(bad,s.cfg.starts),"asymmetry")
	g.diplomacy.open(g)
	g.action("议和/jian")
	await ui.draw(g)
	check(not g.hud.buttons.any(func(row):return row[1]=="提出结盟"),"blocked button")
	g.action("天下关系")
	await ui.draw(g)
	check(g.diplomacy.relation(s,me,"ma")=="同盟 10","matrix")
	g.action("关闭")
	s.peace.record(s,"ma","bei",{win=true,lost=20,kill=30})
	check(a.war(s,me,"bei") and not a.war(s,"cao","bei"),"direct allies only")
	check(s.side_name("bei") not in a.risks(s,"cao",me),"exclude indirect war from preview")
	check(s.side_name("bei") in a.risks(s,"cao","ma"),"preview direct war")
	s.state.truces={s.peace.key(me,"bei"):5}
	check(not a.war(s,me,"bei") and a.war(s,"ma","bei"),"truce priority")
	s.state.truces.clear()
	a.eliminate(s,"ma")
	check(not a.war(s,me,"bei") and a.partners(s,me).size()==2 and not s.sight.shared(s,"ma"),"defeat removal")
	check(a.ratify(s,me,"jian"),"slot reused")
	a.eliminate(s,me)
	check(not s.state.allies,"all three removed")
	s.reset(me,"190",false,true)
	s.state.renewal_seed=3 # Exercise two accepts and one manual rejection deterministically.
	var active=s.economy.rules.ai.active
	s.economy.rules.ai.active=false
	for side in [me]+MATES:
		s.peace.record(s,side,"jian",{win=true,lost=100,kill=300})
	for side in MATES:
		var reply=a.propose(s,side,500)
		print("OFFER ",side," ",reply)
		check(a.linked(s,me,side),"paid proposal "+side)
	check(s.economy.funds[me]==money-1500,"gold charged once")
	for i in 10:s.daily()
	var cash=s.economy.funds[me]
	check(s.save_game(FILE) and s.load_game(FILE),"save on triple expiry")
	g.diplomacy.open(g)
	var seen=[]
	for i in 3:
		var q=a.pending(s)
		if not q:break
		check(g.panel=="外交" and q.renew and q.side not in seen,"renewal queue")
		seen.append(q.side)
		await ui.draw(g)
		g.action("拒绝盟约" if i==1 else "接受盟约")
		if i==0:check(s.save_game(FILE) and s.load_game(FILE),"reload between answers")
	print("RENEW ",seen," retained ",a.partners(s,me))
	check(not a.pending(s) and not g.panel and seen.size()==3 and a.partners(s,me).size()==2,"queue cleared")
	if seen.size()==3:
		check(not a.linked(s,me,seen[1]) and a.remaining(s,me,seen[0])==10 and a.remaining(s,me,seen[2])==10,"individual decisions")
	check(s.economy.funds[me]==cash,"renew free")
	s.economy.rules.ai.active=active
	var peak=0
	for year in s.eras.YEARS:
		s.reset(s.eras.campaigns[year].starts.keys()[0],year)
		for day in range(1,61):
			s.state.day=day
			a.daily(s)
			for i in 4:
				if not a.pending(s):break
				a.answer(s,true)
			check(a.valid(s.state,s.cfg.starts) and not a.pending(s),"AI "+year+" "+str(day))
			for x in s.cfg.starts:
				if x!=s.player:peak=maxi(peak,a.partners(s,x).size())
		print("AI ",year," day 60 sides with allies ",s.state.get("allies",{}).size())
	check(peak==3,"AI uses all slots")
	print("ALLIES tests=",tests," failures=",failures," AI max=",peak)
	DirAccess.remove_absolute(FILE)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
