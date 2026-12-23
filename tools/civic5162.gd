extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const Gear=preload("res://game/strategy/armory.gd")
var checks=0
var failures=0
var s
var ec
var sys

func check(test,label):
	checks+=1
	if not test:
		failures+=1
		push_error(label)

func equip(n,kind,q):
	var item=sys.create(s.state,kind,q)
	s.state.vaults[s.player].append(item)
	check(sys.swap(s,n,3,item.id),"equip "+kind)
	return item

func grants():
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year)
		for side in s.state.vaults:
			var books=s.state.vaults[side].filter(func(i):return i.key in Gear.CIVIC)
			check(books.size()==1 and books[0].q==0,"one ordinary book "+year+side)
		var serial=s.state.gear_serial
		sys.init(s)
		check(serial==s.state.gear_serial,"idempotent grant")
		check(s.save_game("user://civic.save") and s.load_game("user://civic.save"),"new save")
		check(s.state.gear_serial==serial,"no repeat grant")
		for side in s.state.vaults:
			s.state.vaults[side]=s.state.vaults[side].filter(func(i):return not i.key in Gear.CIVIC)
		s.state.erase("civic_grant")
		check(s.save_game("user://civic.old") and s.load_game("user://civic.old"),"pre-civic archive")
		check(s.state.gear_serial==serial+s.cfg.starts.size(),"old campaign grant")
		check(s.save_game("user://civic.save") and s.load_game("user://civic.save") and s.state.gear_serial==serial+s.cfg.starts.size(),"migration survives reload")

func ledger():
	s.reset("cao","190")
	var c=s.cities[s.home()]
	var n=c.gov
	var u=s.heroes[n]
	var wit=u.wit
	var other=s.cities.values().filter(func(t):return t.side==s.player and t.p!=c.p and t.type=="city")[0]
	var ref=ec.raw_ledger(s,other)
	c.focus="均衡"
	var before=ec.raw_ledger(s,c)
	var normal=ec.outlook(s,c,before)
	var d=s.corps.db.cities[c.id]
	var base=maxf(10.,c.pop*ec.natural_rate(d)*(1.-float(c.pop)/before.z.pop))
	var bonus=1.+ec.governor_bonus(wit)
	print(c.title," normal crop / coin / growth ",[before.crop,before.coin,normal.growth])
	var last=null
	for kind in ["农书","民书","商书"]:
		for q in 3:
			var item=equip(n,kind,q)
			var factor=[1.05,1.10,1.15][q]
			var l=ec.raw_ledger(s,c)
			var f=ec.outlook(s,c,l)
			check(u.wit==wit and u.loadout[3].id==item.id,"slot and no military buff")
			check(not last or last in s.state.vaults.cao,"same slot return")
			last=item
			check(l.crop==roundi(l.z.crop*bonus*factor) if kind=="农书" else l.crop==before.crop,"crop")
			check(l.coin==roundi(l.z.coin*bonus*factor) if kind=="商书" else l.coin==before.coin,"coin")
			check(f.growth==roundi(base*bonus*factor) if kind=="民书" else f.growth==normal.growth,"population")
			check(f.additions==normal.additions and f.rate==normal.rate,"no recruit bonus")
			check(ec.raw_ledger(s,other)==ref,"other city unchanged")
			check(item.left==[3,6,10][q] and str(Gear.CIVIC_RATE[q])+"%" in Gear.detail(item),"quality")
			if q==2:print(kind," ",[l.crop,l.coin,f.growth])
			check(s.armory.valid(s.state,s.cfg.starts),"archive validity")
			var growth_before=c.pop
			var estimate=ec.forecast(s,c)
			var accounts=ec.accounts(s)
			var gold=ec.funds.cao
			var grain=ec.grain.cao
			for town in s.cities.values():
				if town.side==s.player:
					gold+=accounts[town.p].gold
					grain+=accounts[town.p].food
			var closed=ec.close_books(s)
			check(gold==ec.funds.cao and grain==ec.grain.cao,"net balances")
			var copy=c.duplicate(true)
			ec.collect(s,copy,closed[c.p])
			check(copy.pop-growth_before==estimate.growth and estimate.growth==f.growth,"preview vs collection")
			check(item.left==Gear.LIFE[q],"no civic wear")
	check(sys.swap(s,n,3,0) and ec.raw_ledger(s,c)==before,"remove")
	var book=equip(n,"民书",2)
	c.focus="发展"
	check(ec.forecast(s,c).growth==roundi(base*bonus*1.15*1.5),"development")
	c.focus="征兵"
	check(ec.forecast(s,c).growth==0,"levy blocks births")
	c.focus="均衡"
	var row=ec.raw_ledger(s,c)
	row.shortage=true
	check(ec.outlook(s,c,row).growth==0,"food shortage")
	var pop=c.pop
	c.pop=row.z.pop-1
	check(ec.forecast(s,c).growth==1,"population limit")
	c.pop=pop
	u.injury=1
	check(not ec.raw_ledger(s,c).book,"injury")
	u.injury=0
	c.gov=""
	check(not ec.raw_ledger(s,c).book,"no governor")
	c.gov=n
	var port=s.cities.values().filter(func(t):return t.side==s.player and t.type=="port")[0]
	equip(port.gov,"商书",2)
	check(not ec.raw_ledger(s,port).book,"port")
	var enemy=s.spawn(c.p,[],3000,"dong","普通步兵",3000)
	s.armies[enemy].block=c.p
	c.besieger=enemy
	for kind in Gear.CIVIC:
		equip(n,kind,2)
		var l=ec.raw_ledger(s,c)
		check(l.stage==1 and l.crop==0 and l.coin==0 and ec.outlook(s,c,l).growth==0,"siege "+kind)
	check(book in s.state.vaults.cao,"reserve")
	s.armies.erase(enemy)
	c.erase("besieger")
	check(s.save_game("user://equipped") and s.load_game("user://equipped"),"save equipped")
	check(sys.civic_book(s.heroes[n]).key=="商书" and ec.ledger(s,s.cities[s.home()]).book.q==2,"reload equipped")

func allocation():
	for side in ["cao","bei"]:
		s.reset("cao","190")
		var stock=s.state.vaults[side]
		stock.clear()
		for kind in Gear.CIVIC:
			for q in 3:stock.append(sys.create(s.state,kind,q))
		var towns=sys.governors(s,side)
		var count=sys.assign(s,side)
		check(count>0,"automatic assignment")
		for n in sys.roster(s,side):
			var item=sys.civic_book(s.heroes[n])
			if not item:continue
			check(n in towns and (side!=s.player or item.q<2),"governors only")
			check(sys.slot(item)==3,"shared slot")
		check(sys.valid(s.state,s.cfg.starts),"no duplicates after auto")
	var rng=RandomNumberGenerator.new()
	rng.seed=5162
	var names={}
	var c=s.cities[s.home()]
	for i in 20000:
		var drop=sys.produce(s,c,0,rng)
		if drop and drop.key in Gear.CIVIC:names[Gear.title(drop)]=true
	check(names.size()==9,"all nine books obtainable")
	print("Dropped ",names.keys())

func _initialize():
	s=Campaign.new()
	ec=s.economy
	sys=s.armory
	grants()
	ledger()
	allocation()
	print("Civic checks=",checks," failures=",failures)
	quit(1 if failures else 0)
