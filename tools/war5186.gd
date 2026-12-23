extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<=10:push_error(label)

func _initialize():
	run.call_deferred()

func run():
	var s=Campaign.new()
	s.economy.rules.ai.active=false
	var file="user://war5186_%d.test"%OS.get_process_id()
	for year in ["legacy","190","196","228"]:
		var sides=s.eras.campaigns[year].starts.keys()
		s.reset(sides[0],year)
		var other=sides[1]
		s.declare(other,s.home(),year=="190")
		for i in 100:
			s.daily()
			check(s.peace.fighting(s,s.player,other) and not s.at_peace(s.player,other),"lost war "+year)
			check(not s.new_conflict(other),"second declaration")
			if i in [4,49,99]:
				check(s.save_game(file) and s.load_game(file),"round trip "+year)
				check(s.peace.fighting(s,other,s.player),"lost war after reload")
		print(year," day=",s.state.day," war=",s.peace.fighting(s,s.player,other))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	negotiation(s)
	allies(s)
	defeat(s)
	if "--previous" in OS.get_cmdline_user_args():previous(s)
	print("war checks=",checks," failures=",failures)
	quit(int(failures>0))

func negotiation(s):
	s.reset("wei","228")
	var pair=s.peace.key("wei","shu")
	var p=s.by_id[s.cfg.starts.shu.capital]
	var a=s.armies[0]
	a.p=s.links[p].filter(func(i):return s.legal(i) and i not in s.cities)[0]
	a.pos=s.point(a.p)
	s.peace.record(s,"wei","shu",{win=true,kill=800,lost=50})
	s.state.day=4
	check(s.peace.restriction(s,"shu",-100)=="","fresh claim")
	s.state.day=5
	s.peace.expire(s)
	check("近 5 回合" in s.peace.restriction(s,"shu",-100),"stale claim")
	s.peace.seek_relief(s,"shu")
	s.peace.seek_relief(s,"wei")
	check(pair in s.state.fronts and not s.at_peace("wei","shu"),"no AI truce for player")
	for c in s.cities.values():
		if c.side=="shu":c.guard=90000
	s.economy.funds.wei=10000
	var reply=s.peace.propose(s,"shu",0)
	check("拒绝" in reply and s.peace.fighting(s,"wei","shu"),"rejection")
	s.state.day=100
	s.peace.expire(s)
	check(s.peace.fighting(s,"wei","shu"),"rejection lasts")
	reply=s.peace.propose(s,"shu",8000)
	check("议和十回合" in reply and pair not in s.state.fronts,"accepted truce")
	for i in 10:
		check(s.peace.remaining(s,"wei","shu")==10-i and not s.peace.fighting(s,"wei","shu"),"truce")
		s.state.day+=1
		s.peace.expire(s)
	check(not s.peace.fighting(s,"wei","shu") and s.new_conflict("shu"),"no automatic restart")
	s.declare("shu",p,false)
	check(s.peace.fighting(s,"wei","shu") and s.state.fronts[pair].loss==0,"new war")
	var malformed=s.state.fronts[pair]
	malformed.day=s.state.day+1
	check(not s.peace.valid_fronts(s.state,s.cfg.starts),"reject future timestamp")
	print("claims, refusal, signed truce and new declaration verified")

func allies(s):
	s.reset("shu","228")
	s.peace.record(s,"wu","wei",{win=false,lost=800,kill=50})
	s.alliance.ratify(s,"shu","wu")
	check(s.peace.fighting(s,"shu","wei"),"ally supplies derived war")
	s.alliance.end(s,"shu")
	check(not s.peace.fighting(s,"shu","wei"),"no invented bilateral war")
	s.alliance.ratify(s,"shu","wu")
	var c=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var a=s.armies[0]
	c.guard=500
	s.corps.sync(c)
	a.men=3000
	s.contact(a,c.p)
	check(a.has("block"),"successful siege")
	s.war.cancel(s,a)
	s.alliance.end(s,"shu")
	s.state.day=80
	s.peace.expire(s)
	check(s.peace.fighting(s,"shu","wei") and not a.has("block"),"siege retained after breakup")
	check(s.peace.fighting(s,"wu","wei"),"AI pair retained")
	print("siege withdrawal and alliance exit verified")

func defeat(s):
	s.reset("wei","228")
	s.declare("shu",s.home(),false)
	s.declare("wu",s.home(),false)
	s.peace.engage(s,"wu","shu")
	for c in s.cities.values():
		if c.side=="shu":c.side="wei"
	s.outcomes()
	check("shu" in s.state.defeated and s.state.fronts.size()==1,"elimination")
	check(s.peace.fighting(s,"wei","wu"),"other war remains")

func previous(s):
	s.reset("wei","228")
	check(s.load_game("user://5186_old_war.test"),"load old active war")
	s.daily()
	check(s.state.day==5 and s.peace.fighting(s,"wei","shu"),"old active war retained")
	check(s.load_game("user://5186_old_expired.test") and not s.peace.fighting(s,"wei","shu"),"no resurrection")
	check(s.load_game("user://5186_old_siege.test"),"load old siege")
	s.war.cancel(s,s.armies[0])
	check(s.peace.fighting(s,"wei","shu"),"old siege survives withdrawal")
	print("3 prior version saves verified")
