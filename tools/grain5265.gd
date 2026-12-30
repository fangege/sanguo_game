extends SceneTree
var checks=0
var failed=0
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func run():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var e=s.economy
	var f=s.freight
	var ui=load("res://game/turns.gd").new()
	for i in 5:
		var city={type="city",agri=1,pop=[22000,30000,50000,70000,100000][i]}
		var cap=16000+8000*i
		check(s.Works.storage(city)==cap,"warehouse "+str(i))
		city.structures={"粮仓":3}
		check(s.Works.storage(city)==cap*(1.+.25*mini(3,i+1)),"granary "+str(i))
	for i in 7:
		var v=[0,0,0,0,0,0,0]
		v[i]=1000
		var price=[100,120,120,120,180,240,150][i]
		for rate in [60,90,120,180]:
			check(e.upkeep(1000,v,e.FOOD,rate)==int(price*mini(rate,120)/60),"army "+str(i)+" @"+str(rate))
		check(e.provisions(1000,v)==15*price,"initial provisions")
	check(e.upkeep(7,[1,1,1,1,1,1,1],e.FOOD)==2,"round after summing")
	var gate
	var ports=0
	var gates=0
	for c in s.cities.values():
		var l=e.raw_ledger(s,c)
		check(l.mouths==ceili(c.pop*.005) and l.army-l.posted_food==ceili(c.guard*.05),"rations "+c.title)
		if c.type=="gate":
			gates+=1
			if c.side==s.player:gate=c
			check(c.grain==16000 and f.limits(s,c)[4]==40000 and l.crop==0 and l.coin==0 and s.corps.depot(c)==[3000,10000,15000],"gate "+c.title)
		elif c.type=="port":
			ports+=1
			check(f.limits(s,c)[4]==32000 and l.crop>0,"port "+c.title)
		else:check(c.grain*4<=s.Works.storage(c)*3,"opening "+c.title)
	check(ports>0 and gates>0 and gate!=null,"all types")
	var town=s.cities[s.home()]
	town.gov=""
	town.structures={"水利":2}
	var row=e.raw_ledger(s,town)
	check(row.crop==250+roundi(.5*roundi(row.z.crop*1.2)),"harvest after irrigation")
	town.grain=s.Works.storage(town)+3000
	var stock=town.grain
	check(e.ledger(s,town).food==0 and f.free_space(s,town)[4]==0,"no deposits above capacity")
	e.close_books(s)
	check(town.grain==stock,"no confiscation")
	town.grain=s.Works.storage(town)-13
	check(e.ledger(s,town).food==13 and f.free_space(s,town)[4]==13,"fill only available room")
	check(e.deposit(town,0,500)==13 and e.deposit(town,0,5)==0 and town.grain==s.Works.storage(town),"return limited by free space")
	var b=e.raw_ledger(s,gate)
	var use=-b.food
	gate.grain=use*9
	s.gate_warning(gate,b)
	check(not gate.has("grain_warning"),"nine turns")
	gate.grain-=use
	var n=s.state.get("bulletins",[]).size()
	s.gate_warning(gate,b)
	s.gate_warning(gate,b)
	check(s.state.bulletins.size()==n+1 and s.state.gate_warning_day==s.state.day and "8 回合" in s.state.gate_warning_note,"warn once")
	check(ui.tasks(s).any(func(t):return t.p==gate.p and t.category=="缺粮"),"military agenda")
	gate.grain=40000
	s.gate_warning(gate,b)
	check(not gate.has("grain_warning") and f.free_space(s,gate)[4]==0,"full depot rearms warning")
	gate.grain=use-1
	s.gate_warning(gate,b)
	check(s.state.bulletins.size()==n+2 and "不足" in s.state.gate_warning_note,"urgent alarm")
	b.stage=1
	check(e.gate_turns(gate,b)==-1,"siege uses its own accountant")
	print("GRAIN checks=",checks," failed=",failed," gates=",gates," ports=",ports)
	quit(1 if failed else 0)
