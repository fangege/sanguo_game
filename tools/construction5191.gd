extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const W=preload("res://game/strategy/construction.gd")
const Board=preload("res://game/hex/board.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():run.call_deferred()
func run():
	var s=Campaign.new()
	s.reset("ma","190")
	if "--previous" in OS.get_cmdline_user_args():
		check(s.load_game("user://city5191_old.test"),"previous save")
		check(not s.cities[s.home()].has("structures"),"migration")
	var c=s.cities[s.home()]
	var side=s.player
	var e=s.economy
	var file="user://construction_%d.test"%OS.get_process_id()
	e.funds[side]=80000
	c.steward=true
	check(W.order(s,c,side,"粮仓"),"start")
	check(not W.order(s,c,side,"水利") and e.funds[side]==79000,"duplicate")
	var left=c.project.left
	check(s.save_game(file) and s.load_game(file),"load")
	c=s.cities[s.home()]
	check(c.project.left==left and c.steward,"preserve")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	for i in left:W.tick(s)
	check(W.level(c,"粮仓")==1,"completion")
	for i in 4:
		c.pop=[29999,30000,60000,100000][i]
		s.war.update(c)
		check(W.slots(c)==2+i and W.ceiling(c)==mini(3,i+1),"rank")
	for tier in [2,3]:
		var before=e.funds[side]
		check(W.order(s,c,side,"粮仓") and e.funds[side]==before-W.PRICE[tier],"upgrade")
		check(W.level(c,"粮仓")==tier-1,"active during upgrade")
		for i in c.project.days:W.tick(s)
		check(W.level(c,"粮仓")==tier,"upgraded")
	check(not W.order(s,c,side,"粮仓"),"highest")
	var balance=e.funds[side]
	check(W.order(s,c,side,"学宫","粮仓") and e.funds[side]==balance+2000 and not c.structures.has("粮仓"),"replace")
	for i in c.project.days:W.tick(s)
	e.funds[side]=699
	check(not W.order(s,c,side,"校场","学宫") and W.level(c,"学宫")==1 and e.funds[side]==699,"insufficient")
	check(W.order(s,c,side,"","学宫") and e.funds[side]==999 and not W.order(s,c,side,"","学宫"),"refund once")
	W.automate(s,e.accounts(s))
	check(not c.has("project"),"budget")
	e.funds[side]=40000
	c.structures={"民居":3,"集市":2,"水利":3,"马厩":2,"校场":1}
	check(not W.order(s,c,side,"学宫") and W.order(s,c,side,"城墙"),"wall independent")
	for i in c.project.days:W.tick(s)
	check(not W.order(s,c,side,"","城墙") and not W.order(s,c,side,"粮仓","城墙"),"wall fixed")
	check(W.order(s,c,side,"学宫","校场"),"full replacement")
	c.pop=20000
	W.tick(s)
	check(W.paused(s,c)=="城级不足" and W.level(c,"民居")==1 and W.level(c,"水利")==0,"suspension")
	c.pop=100000
	for i in c.project.days:W.tick(s)
	check(W.level(c,"学宫")==1 and W.level(c,"水利")==3,"resume")
	check(not W.valid({"type":"city","structures":{"城墙":4}}),"save tier")
	check(not W.valid({"type":"city","project":{kind="水利",days=2,left=0,tier=1}}),"save progress")
	effects(s,c)
	var before=forts(0)
	var after=forts(3)
	check(after.main==roundi(1.6*before.main) and after.main>0,"keep")
	check(before.other==after.other and before.other.size()>0,"outposts")
	print("construction checks=",checks," failures=",failures)
	quit(int(failures>0))
func effects(s,c):
	var e=s.economy
	c.structures={}
	c.pop=70000
	s.war.update(c)
	c.guard=0
	c.mix=s.corps.ZERO.duplicate()
	c.focus="均衡"
	var base=e.raw_ledger(s,c)
	var normal=e.forecast(s,c)
	var before=s.corps.limits(c)
	var days=s.war.store_turns(c)
	var cap=W.capacity(s,c.side)
	c.structures={"集市":3,"水利":3,"校场":3,"民居":3}
	var plus=e.raw_ledger(s,c)
	var active=e.forecast(s,c)
	check(plus.coin>base.coin and plus.crop>base.crop,"commerce irrigation")
	check(active.growth>normal.growth and active.men>normal.men and active.net==active.growth-active.men,"housing and drill")
	c.structures={"学宫":1,"粮仓":3,"马厩":3}
	var n=c.gov
	var xp=s.heroes[n].xp
	for i in 2:W.teach(s,c,n,2)
	check(s.heroes[n].xp==xp+5 and W.RATE[7]==25,"academy")
	var now=s.corps.limits(c)
	check(now[4]>before[4] and now[5]>before[5] and now[6]==before[6],"horses")
	c.mix[4]=now[4]
	c.guard=now[4]
	check(W.order(s,c,c.side,"","马厩") and c.mix[4]==now[4] and e.forecast(s,c).additions[4]==0,"no losses")
	check(W.capacity(s,c.side)>cap and s.war.store_turns(c)>days,"granary")
	e.grain[c.side]=cap+3000
	check(W.order(s,c,c.side,"","粮仓") and e.grain[c.side]==cap+3000,"grain preserved")
	e.close_books(s)
	check(e.grain[c.side]==cap+3000,"no extra")
func forts(tier):
	var s=Campaign.new()
	s.reset("wei","228")
	var c=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var a=s.armies[0]
	c.pop=110000
	s.war.update(c)
	c.guard=500
	s.corps.sync(c)
	a.men=3000
	if tier:c.structures={"城墙":tier}
	c.steward=true
	check(W.order(s,c,c.side,"水利"),"pre-siege")
	var ticks=c.project.left
	s.contact(a,c.p)
	W.tick(s)
	check(c.project.left==ticks and W.paused(s,c)=="围城中" and not W.order(s,c,c.side,"集市"),"besieged")
	a.elapsed=a.need
	s.war.launch(s,a)
	var b=Board.new(s.encounter.build(s))
	var hp=b.forts[b.city]
	b.forts.erase(b.city)
	s.encounter.settlement.occupy(s,a,c,[],{},"测试")
	check(c.side==s.player and not c.has("steward") and c.project.left==ticks and W.level(c,"城墙")==tier,"capture")
	return {main=hp,other=b.forts.values()}
