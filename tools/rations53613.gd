extends SceneTree
# Run "write" with the 5.36.12 pack and "read" with the 5.36.13 pack, same user directory.
var count=0
var failed=0
func check(ok,label):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",label)

func team(s,c,amount,men=1000):
	var n=c.pool.pop_back()
	c.leaders.erase(n)
	if c.gov==n:c.gov=""
	var a=s.armies[s.spawn(c.p,[n],men,c.side,"普通步兵",amount)]
	a.mix=[men,0,0,0,0,0,0]
	return a

func move(s,a,p):
	a.erase("station")
	a.p=p
	a.pos=s.point(p)

func exits(s,c):
	return s.links[c.p].filter(func(p):return p not in s.cities and s.legal(p) and s.freight.route(s,c.side,c.p,p,false,true).size()==1)

func _initialize():
	var mode=OS.get_cmdline_user_args()[0]
	var s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year,true,false)
		var path="user://oldgrain"+year+".dat"
		if mode=="write":
			s.state.court={}
			var c=s.cities[s.home()]
			var other=s.cities.values().filter(func(x):return x.side!=s.player and x.pool.size()>=2 and x.type=="city")[0]
			var a=team(s,c,47550)
			s.regent.stand(s,a,c)
			team(s,c,586)
			var b=team(s,other,901)
			team(s,other,900)
			c.grain=6000
			s.economy.funds[c.side]=200000
			move(s,b,exits(s,other)[0])
			check(s.freight.dispatch(s,c.side,c.p,-1,[0,0,0,0,3000])>0,"cargo")
			check(s.save_game(path),"save "+year)
			continue
		check(s.load_game(path),"load "+year)
		var bags=[]
		for a in s.armies.values():bags.append(a.grain)
		print(year," ",bags)
		check(bags==[900,586,900,900],"old excess removed, exact and smaller preserved")
		check(s.cities[s.home()].grain==3000 and s.state.convoys[0].cargo[4]==3000,"no refund or cargo loss")
		check(s.save_game(path) and s.load_game(path),"resave "+year)
		for a in s.armies.values():check(a.grain==bags.pop_front(),"idempotent")
	if mode=="read":exercise(s)
	print("RATIONS ",mode," ",count," checks ",failed," errors")
	quit(int(failed>0))

func exercise(s):
	s.reset("cao","190",true,false)
	var e=s.economy
	var f=s.freight
	for k in 7:
		var mix=[0,0,0,0,0,0,0]
		mix[k]=15000
		for bonus in [0.,.086]:
			check(e.provisions(15000,mix,bonus)==6*e.field_food(15000,mix,90,bonus),"six turns")
	check(e.provisions(15000,[0,15000,0,0,0,0,0])==16200,"shield limit")
	var home=s.cities[s.home()]
	var a=team(s,home,890)
	s.regent.stand(s,a,home)
	var tr=load("res://game/transfer.gd").new()
	tr.uid=a.id
	tr.city=home.p
	tr.soldiers=a.men
	tr.food=901
	check(tr.bounds(s,a.names,false)[1]==900 and "最多携粮" in tr.issue(s,a.names),"manual overload")
	tr.food=900
	check(not tr.issue(s,a.names),"exact")
	var peer=team(s,home,800)
	s.regent.stand(s,peer,home)
	var ex=load("res://game/strategy/exchange.gd").new()
	var draft=ex.draft(s,a.id,peer.id)
	for amount in [901,789]:
		draft.left[7]=amount
		check("携粮上限" in ex.issue(s,draft) and a.grain==890 and peer.grain==800,"exchange limit")
	draft.left[7]=900
	check(not ex.issue(s,draft),"exchange exact")
	check(not ex.issue(s,ex.merged(draft,a.id)),"merge")
	var id=f.dispatch(s,s.player,home.p,-1,[0,0,0,0,1000],true,a.id)
	var cart=f.find(s,id)
	check(a.grain==900 and cart and cart.cargo[4]==990 and cart.partial,"partial player delivery")
	check(s.save_game("user://partial.dat") and s.load_game("user://partial.dat"),"save partial")
	check(f.find(s,id).cargo[4]==990,"residual")
	a=s.armies[a.id]
	e.court.commit(s,s.player,{"太尉":a.names[0]})
	check(a.grain==s.grain_base(a) and a.grain<900,"court change")
	e.court.commit(s,s.player,{})
	check(a.grain<900,"no refund")
	a.men=500
	s.corps.sync(a)
	s.trim_grain(a)
	check(a.grain==450,"losses")
	a.men=0
	s.trim_grain(a)
	check(not a.grain,"no men")
	var c=s.cities[s.by_id.cd]
	for town in s.strategy.cities(s,c.side):town.grain=0
	c.grain=s.Works.storage(c)
	e.funds[c.side]=100000
	var stock=c.grain
	var b=team(s,c,900)
	var road=exits(s,c)
	move(s,b,road[0])
	var cash=e.funds.duplicate()
	f.supply.field_supply(s,cash)
	check(c.grain==stock,"full")
	b.grain=200
	s.regent.stand(s,b,c)
	f.supply.field_supply(s,cash)
	check(c.grain==stock,"posted")
	move(s,b,road[0])
	var distant=-1
	for town in s.cities.values():
		if town.side!=b.side or town==c:continue
		var path=f.route(s,b.side,c.p,town.p,false,true)
		if path and f.estimate(c.p,path,[0,0,0,0,1000]).days>1:
			distant=town.p
			break
	check(distant>=0,"distant fixture")
	if distant>=0:
		move(s,b,distant)
		b.grain=1
		f.supply.field_supply(s,cash)
		check(c.grain==stock,"skip late convoy")
		b.grain=200
		move(s,b,road[0])
	f.supply.field_supply(s,{})
	check(c.grain==stock,"no available budget")
	f.supply.field_supply(s,cash)
	check(c.grain==stock-1000 and b.grain==200 and s.state.record32.field_food==1,"field manifest")
	f.supply.field_supply(s,cash)
	check(c.grain==stock-1000 and s.state.convoys.size()==2,"duplicate")
	check(f.timely_supply(s,b),"inbound")
	move(s,b,road[1])
	f.advance(s)
	check(b.grain==900 and s.state.record32.field_delivered==1 and s.state.record32.field_grain==700,"moving target")
	# A short return leg may finish with movement points left from delivery.
	if s.state.convoys.size()==2:
		check(s.state.convoys.back().cargo[4]==300 and s.state.convoys.back().dest==c.p,"return order")
	else:check(c.grain==stock-700,"same-turn return")
	f.advance(s)
	check(c.grain==stock-700 and s.state.convoys.size()==1 and e.funds[c.side]<100000,"actual return")
