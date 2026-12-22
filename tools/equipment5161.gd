extends SceneTree
const Campaign=preload("res://game/strategy/campaign.gd")
const Board=preload("res://game/hex/board.gd")
const Gear=preload("res://game/strategy/armory.gd")
var checks=0
var failures=0
var s
var sys
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func give(n,key,q):
	var item=sys.create(s.state,key,q)
	s.state.vaults[s.player].append(item)
	check(sys.swap(s,n,Gear.slot(item),item.id),"give "+key)
	return item

func entries():
	var items=[]
	for u in s.heroes.values():items.append_array(u.loadout.values())
	for stock in s.state.vaults.values():items.append_array(stock)
	return items

func history():
	for y in ["190","196","228"]:
		s.reset("wei" if y=="228" else "cao",y)
		var st=s.state
		var items=entries()
		check(items.filter(func(i):return i.q==3).size()+st.heirlooms.size()==18,"all relics "+y)
		check(sys.valid(st,s.cfg.starts),"valid "+y)
		var rider={"190":"董卓","196":"吕布","228":"关羽"}[y]
		check(s.heroes[rider].loadout[2].key=="赤兔马","horse "+y)
		check(s.save_game("user://gear-test") and s.load_game("user://gear-test"),"save "+y)
		check(entries().size()==items.size(),"no new heirlooms")
		if y=="228":continue
		check("八阵图" in s.state.heirlooms,"wait for Zhuge")
		s.state.day=s.recruits.due(s.state,"诸葛亮")
		s.recruits.refresh(s)
		check(s.heroes["诸葛亮"].loadout[3].key=="八阵图","debut")
		sys.debut(s,"诸葛亮")
		check(entries().filter(func(i):return i.key=="八阵图").size()==1,"unique debut")
	s.reset("shu")
	var previous=s.heroes["关羽"].war
	for k in ["vaults","gear_serial","gear_seed","forged_day","heirlooms"]:s.state.erase(k)
	for u in s.heroes.values():u.erase("loadout")
	s.heroes["关羽"].kit=2
	check(s.save_game("user://gear-old") and s.load_game("user://gear-old"),"legacy")
	check(s.heroes["关羽"].war==previous+5 and s.heroes["关羽"].loadout[2].left==6,"legacy effect")

func inventory():
	s.reset("shu")
	var st=s.state
	var n="关羽"
	var u=s.heroes[n]
	var raw=u.war
	var first=give(n,"刀",0)
	first.left=2
	var second=give(n,"枪",2)
	check(u.war==raw+6 and st.vaults.shu==[first] and first.left==2,"replace")
	check(not sys.swap(s,n,2,first.id) and not sys.swap(s,"曹操",0,first.id),"slot and ownership")
	s.encounter.pending={ticket=3}
	check(not sys.swap(s,n,0,0) and not sys.assign(s,s.player),"battle lock")
	s.encounter.cancel()
	check(sys.swap(s,n,0,0) and u.war==raw,"take off")
	check(sys.assign(s,s.player)==1 and st.vaults.shu==[second],"only low-grade")
	st.vaults.shu.append(second.duplicate())
	check(not sys.valid(st,s.cfg.starts),"reject duplicate")
	st.vaults.shu.pop_back()
	var book=give("诸葛亮","兵书",1)
	var helm=give("张飞","铁甲",1)
	var e={left=[n],right=["曹操"],p=s.home(),own=1000,other=900,win=true,bench=["张飞"],aids=[{names=["诸葛亮",n],side=0,on=true},{names=["张飞"],side=0,on=false}]}
	var blade=give(n,"刀",0)
	sys.settle(s,e,"shu","wei")
	sys.settle(s,e,"shu","wei")
	check(helm.left==6 and book.left==5 and blade.left==2 and second.left==10,"active aid once and bench, vault unaffected")
	for j in 2:
		e.erase("gear_result")
		sys.settle(s,e,"shu","wei")
	check(not u.loadout.has(0) and u.war==raw and e.gear_result.broken.size()==1,"break at zero")
	var horse=give(n,"赤兔马",3)
	e.erase("gear_result")
	e.win=false
	e.fates={n:{status="逃脱"}}
	sys.settle(s,e,"shu","wei")
	check(horse.left==-1 and u.loadout[2]==horse,"escape")
	e.erase("gear_result")
	e.fates[n].status="被俘"
	e.fates["张飞"]={status="阵亡"}
	e.fates["诸葛亮"]={status="投降"}
	sys.settle(s,e,"shu","wei")
	check(not u.loadout and horse in st.vaults.wei and helm in st.vaults.wei and helm.left==6,"capture and bench casualty")
	check(s.heroes["诸葛亮"].loadout[3]==book,"direct surrender")
	for c in s.cities.values():
		if c.side=="shu":c.side="wei"
	e.erase("gear_result")
	sys.settle(s,e,"shu","wei")
	check(second in st.vaults.wei and not st.vaults.shu,"last holding")
	check(sys.valid(st,s.cfg.starts),"integrity after loot")

func production():
	s.reset("cao","190")
	var st=s.state
	var rng=RandomNumberGenerator.new()
	rng.seed=15161
	var c=s.cities[s.home()]
	var made=0
	var rarities=[0,0,0,0]
	for i in 6000:
		var item=sys.produce(s,c,0,rng)
		if item:
			made+=1
			rarities[item.q]+=1
			check(item.left==Gear.LIFE[item.q] and Gear.detail(item)!="","valid drop")
	check(made>60 and made<600 and rarities[3]==0,"production rate")
	check([sys.rate(5,10),sys.rate(5,11),sys.rate(5,21),sys.rate(5,31)]==[8.,4.,1.6,0.],"limits")
	var port=s.cities.values().filter(func(x):return x.type=="port")[0]
	check(not sys.produce(s,port,0,rng) and not sys.produce(s,c,31,rng),"no port or overflow")
	st.gear_seed=5151
	var before=s.rng.state
	for j in 160:
		st.day+=1
		sys.daily(s)
		var count=st.gear_serial
		sys.daily(s)
		check(st.gear_serial==count,"once daily")
	check(st.vaults.cao.filter(func(i):return i.q<3).size()<=31 and before==s.rng.state,"independent generation")
	check(sys.valid(st,s.cfg.starts),"AI assignments")
	print("City ",c.title," rolls=6000 counts=",rarities)

func combat():
	s.reset("shu")
	var spec=s.encounter.build(s,1)
	var n="赵云"
	var base=Board.new(spec)
	var start=base.units[15]
	var natural=s.encounter.officer(s,n)
	spec.heroes[n]=natural
	var b=Board.new(spec)
	var a=b.units[15]
	var mp=a.mp
	var spirit=a.spirit
	check(not b.can_snipe(a),"normal warrior")
	give(n,"弓",1)
	give(n,"铁甲",2)
	give(n,"赤兔马",3)
	give(n,"兵书",2)
	spec.heroes[n]=s.encounter.officer(s,n)
	var armed=Board.new(spec)
	var u=armed.units[15]
	var v=armed.units[18]
	check(armed.can_snipe(u) and u.mp==mp+1 and u.spirit==spirit and a.war==u.lead_war,"personal only")
	check(u.war==mini(110,a.war+3) and u.wit==mini(110,a.wit+6),"effective stats")
	check(armed.units[4].mp==b.units[4].mp and armed.protected_hit(100,u)==78 and armed.protected_hit(100,u,50)==89,"armor and pierce")
	check(armed.arts.chance(v,u)>b.arts.chance(b.units[18],a),"read")
	for tile in armed.land:armed.land[tile]="平地"
	u.p=armed.at(4,4)
	v.p=armed.at(5,4)
	u.skill="射将"
	var shot=armed.preview(u,v.p)
	u.skill="斩将"
	var slash=armed.preview(u,v.p)
	check(shot[1]<slash[1] and shot[2]==0,"weaker safe shot")
	var guard=armed.units[7]
	guard.p=v.p
	armed.bind_at(v)
	var counter=armed.escort_hit(u,v)
	u.gear.guard=50
	check(counter>armed.escort_hit(u,v),"guard reduction")
	var life=u.hp
	var pos=u.p
	u.skill="射将"
	check(armed.attack(u,v.p) and u.hp==life and u.p==pos,"shoot without moving")
	check(s.encounter.officer(s,n,true).gear.is_empty() and start.war==a.war,"practice isolated")
	check(s.sailing({})==s.sailing(s.armies[0]),"water speed")
	for k in Gear.RELICS:
		var item={key=k,q=3}
		check(Gear.detail(item)!="" and Gear.slot(item) in range(4),"relic effect "+k)

func campaign():
	s.reset("shu","228")
	var team=s.armies[0]
	var city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var n=team.names.front()
	var friend=give(n,"弓",0)
	var foe=city.pool.filter(func(name):return not s.ruler(name))[0]
	city.pool.erase(foe)
	var rival=s.heroes[foe]
	rival.loyal=90
	var prize=sys.create(s.state,"木甲",1)
	rival.loadout[1]=prize
	var id=s.spawn(city.p,[foe],200,"wei","普通步兵",200)
	s.armies[id].mix=[200,0,0,0,0,0,0]
	s.contact(team,city.p,id)
	var event=s.event
	event.aids=[]
	var req=s.encounter.build(s)
	var b=Board.new(req)
	check(req.heroes[n].gear.has("shot") and b.units[18].gear.armor==10,"campaign snapshot")
	b.units.erase(18)
	b.check_rout(1)
	var answer=b.result()
	var rng=RandomNumberGenerator.new()
	for number in 100:
		rng.seed=number
		for name in team.names:rng.randi_range(0,99)
		if s.fate(foe,rng.randi_range(0,99),true,true,true)=="被俘":
			s.rng.seed=number
			break
	check(s.encounter.accept(s,answer,"hex"),"battle accepted")
	check(not s.encounter.accept(s,answer,"hex"),"reject replay")
	check(friend.left==2 and prize.left==5 and prize in s.state.vaults.shu,"charge then loot")
	check(event.gear_result.taken.has("漆木甲") and not rival.loadout and rival.status=="被俘","captured")
	check(s.state.bulletins.any(func(row):return row.get("report",{}).get("gear_result",{}).get("taken",[]).has("漆木甲")),"archive")
	s.event={}
	check(s.save_game("user://after-loot") and s.load_game("user://after-loot"),"loot save")
	check(prize in s.state.vaults.shu and s.heroes[foe].loadout.is_empty(),"no dup after reload")

func special():
	s.reset("shu")
	var b=Board.new(s.encounter.build(s,1))
	var u=b.units[15]
	var v=b.units[18]
	for tile in b.land:b.land[tile]="平地"
	u.p=b.at(4,4)
	v.p=b.at(5,4)
	u.plans=["火攻"]
	u.skill="火攻"
	check(not b.arts.target(b,u,v.p),"normal hero safe from fire")
	v.gear=Gear.effects({key="藤甲",q=3})
	check(b.arts.target(b,u,v.p),"flammable target")
	var impact=b.arts.forecast(b,u,v.p)
	check(impact.hp>0,"fire damage")
	b.arts.resolve(b,u,impact)
	check(v.hp<100 and u.used.has("火攻"),"fire resolution")

func _initialize():
	s=Campaign.new()
	sys=s.armory
	history()
	inventory()
	production()
	combat()
	campaign()
	special()
	print("Equipment checks=",checks," failures=",failures)
	quit(1 if failures else 0)
