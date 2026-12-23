extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<8:push_error(label)

func _initialize():
	run.call_deferred()

func run():
	var s=Campaign.new()
	replay(s)
	for mode in ["发展","均衡","征兵"]:cycles(s,mode)
	cross_town(s)
	matrix(s)
	print("Population checks=",checks," failures=",failures)
	quit(int(failures>0))

func send(s,c,n):
	var uid=s.dispatch(c,[c.pool.front()],n,"普通步兵")
	check(uid>=0,"dispatch")
	if uid>=0:check(s.command(s.armies[uid],c.p,false,"入城"),"station")
	return uid

func replay(s):
	s.reset("cao","190")
	var c=s.cities[s.home()]
	c.focus="征兵"
	check([c.pop,c.guard]==[41250,2967],"Chenliu opening")
	for rounds in [0,2,2]:
		var uid=send(s,c,200)
		if uid<0:return
		check(c.pop==41250 and c.guard==2767,"no second charge on dispatch")
		for i in rounds:
			var forecast=s.economy.forecast(s,c)
			var pop=c.pop
			s.daily()
			check(c.pop==pop-forecast.men and c.pop+c.guard==44017,"daily recruit accounting")
		var plan=s.disband_plan(c,s.armies[uid])
		print("Chenliu day ",s.state.day," before=",c.pop,"/",c.guard," kept=",plan.kept," retired=",plan.retired)
		check(s.disband(uid) and not s.disband(uid),"once only")
		check(c.pop==41250 and c.guard==2967,"round trip")

# Isolate the town ledger from war and random events, with enough treasury to repeat.
func cycles(s,mode):
	s.reset("cao","190")
	var c=s.cities[s.home()]
	c.focus=mode
	var e=s.economy
	e.funds[s.player]=1000000
	e.grain[s.player]=1000000
	var initial=c.pop+c.guard
	var births=0
	var enlisted=0
	var returned=0
	for i in 100:
		var uid=send(s,c,200)
		if uid<0:return
		for j in 2:
			var l=e.ledger(s,c)
			l.shortage=false
			l.unpaid=false
			var fc=e.outlook(s,c,l)
			var old=c.pop
			var troops=c.guard
			e.collect(s,c,l)
			births+=fc.growth
			enlisted+=fc.men
			check(c.pop-old==fc.growth-fc.men and c.guard-troops==fc.men,"forecast")
			check(c.guard<=e.limits(c).guard and c.pop<=e.limits(c).pop,"limits")
		var plan=s.disband_plan(c,s.armies[uid])
		returned+=plan.gain
		check(s.disband(uid),"cycle disband")
		check(c.pop+c.guard==initial+births and c.pop==41250+births-enlisted+returned,"no surplus")
		if mode=="征兵":check(c.pop==41250 and c.guard==2967,"no population farm")
	check((births==0)==(mode=="征兵") and (enlisted==0)==(mode=="发展"),"policy")
	print(mode," 100 cycles: growth=",births," enlisted=",enlisted," returned=",returned," pop=",c.pop," guard=",c.guard," surplus=",c.pop+c.guard-initial-births)

func cross_town(s):
	s.reset("cao","190")
	var c=s.cities[s.home()]
	c.focus="征兵"
	var other=s.cities.values().filter(func(t):return t.side==s.player and t.p!=c.p and t.pool.size()<s.economy.limits(t).staff).front()
	other.guard=s.economy.limits(other).guard
	s.corps.sync(other)
	var initial=c.pop+c.guard+other.pop+other.guard
	var uid=send(s,c,200)
	if uid<0:return
	for i in 2:
		var l=s.economy.ledger(s,c)
		l.shortage=false
		l.unpaid=false
		s.economy.collect(s,c,l)
	# Relocate without simulating travel. Use real arrival, preview, persistence and disband.
	var a=s.armies[uid]
	a.p=other.p
	a.pos=s.point(a.p)
	a.mode="入城"
	s.arrive(a)
	var path="user://population5185.test"
	check(s.save_game(path) and s.load_game(path),"save/load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c=s.cities[c.p]
	other=s.cities[other.p]
	var plan=s.disband_plan(other,s.armies[uid])
	check(plan.gain>0 and s.disband(uid),"cross town demobilization")
	check(initial==c.pop+c.guard+other.pop+other.guard+plan.overflow,"cross town conservation")
	print("Cross town ",c.title," to ",other.title," gain=",plan.gain," lost=",plan.overflow)

func matrix(s):
	var sites=0
	for era in ["legacy","190","196","228"]:
		s.reset("wu" if era=="legacy" else s.eras.campaigns[era].starts.keys()[0],era)
		var e=s.economy
		for c in s.cities.values():
			sites+=1
			var cap=e.limits(c).pop
			var floor_pop=c.get("population_floor",ceili(cap*.2))
			for pop in [floor_pop,floor_pop+1,cap-1,cap]:
				c.pop=pop
				c.guard=0
				c.mix=s.corps.ZERO.duplicate()
				c.focus="征兵"
				var l=e.raw_ledger(s,c)
				l.shortage=false
				l.unpaid=false
				var old=c.duplicate(true)
				var fc=e.outlook(s,c,l)
				check(old==c and e.outlook(s,c,l)==fc,"preview is read-only")
				e.collect(s,c,l)
				check(c.pop==pop+fc.growth-fc.men and c.guard==fc.men and c.guard==s.corps.total(c.mix),"matrix ledger")
				check(c.pop>=floor_pop and c.pop<=cap and c.guard<=e.limits(c).guard,"matrix caps")
				var caps=s.corps.limits(c)
				for i in 7:check(c.mix[i]<=caps[i],"branch capacity")
				for flag in ["stage","shortage","unpaid"]:
					var blocked=l.duplicate()
					blocked[flag]=true
					var paused=e.outlook(s,c,blocked)
					check(not paused.men and paused.net==paused.growth,"no phantom charge")
	print("Site-scenario pairs=",sites)
