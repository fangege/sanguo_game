extends SceneTree
# Run with "write" on 5.36.11, then "before" on 5.36.11 and "read" on 5.36.12.
var count=0
var failed=0
func check(ok,label):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",label)

func _initialize():
	var mode=OS.get_cmdline_user_args()[0]
	var s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		s.reset("wei" if year=="228" else "cao",year,true,false)
		var path="user://storage"+year+".dat"
		if mode=="write":
			var c=s.cities[s.by_id.ja]
			c.pop=109565
			c.structures={"粮仓":3}
			s.war.update(c)
			if year=="190":
				var origin=s.cities[s.by_id.cd]
				origin.grain=12000
				s.economy.funds[c.side]=200000
				c.grain=10000
				check(s.freight.dispatch(s,c.side,origin.p,c.p,[0,0,0,0,1000])>=0,"in transit")
				var bags=[586,1021,584]
				for town in s.cities.values():
					if town.side!=c.side:continue
					while bags and town.pool.size():
						var name=town.pool.pop_back()
						town.leaders.erase(name)
						if town.gov==name:town.gov=""
						var a=s.armies[s.spawn(c.p,[name],1000,c.side,"普通步兵",bags.pop_front())]
						a.mix=[1000,0,0,0,0,0,0]
						s.regent.stand(s,a,c)
				check(not bags,"three squads")
			c.grain=82782
			var home=s.cities[s.home()]
			home.grain=s.Works.storage(home)+1
			var neighbour=s.cities[s.by_id.cd]
			neighbour.grain=10020
			check(s.save_game(path),"save "+year)
			continue
		check(s.load_game(path),"read "+year)
		var c=s.cities[s.by_id.ja]
		var home=s.cities[s.home()]
		print(year," ",c.title," ",c.grain," / ",s.Works.storage(c))
		check(s.Works.storage(c)==48997 and c.grain==(82782 if mode=="before" else 48997),"Jianwei")
		check(home.grain==s.Works.storage(home)+int(mode=="before"),"one above cap")
		check(s.cities[s.by_id.cd].grain==10020,"under limit preserved")
		if year=="190":
			var bags=[]
			for a in s.armies.values():
				if a.p==c.p and s.stationed(a):bags.append(a.grain)
			bags.sort()
			var limit=s.economy.provisions(1000,[1000,0,0,0,0,0,0])
			check(bags==[584,586,mini(1021,limit)],"independent baggage limit")
			check(s.state.convoys.size()==1 and s.state.convoys[0].cargo[4]==1000,"cargo intact")
		if mode=="before":continue
		check(s.save_game("user://again.dat") and s.load_game("user://again.dat"),"save reload")
		c=s.cities[s.by_id.ja]
		check(c.grain==48997 and c.pop==109565,"no extra deductions")
		check(s.Works.order(s,c,c.side,"","粮仓") and c.grain==37690,"dismantle")
		c.structures={"粮仓":3}
		c.grain=48997
		s.economy.funds[c.side]=200000
		check(s.Works.order(s,c,c.side,"水利","粮仓") and c.grain==37690,"replace")
		c.erase("project")
		c.structures={"粮仓":3}
		c.grain=48997
		s.war.damage(s,c,{},true,3000)
		check(c.level==4 and c.grain==37089,"battle downgrade")
	if mode=="read":
		for pop in [20000,30000,50000,70000,100000]:
			for tier in 4:
				var c={type="city",agri=4,pop=pop,grain=0,structures={"粮仓":tier} if tier else {}}
				var cap=s.Works.storage(c)
				for delta in [-100,0,1,100000]:
					c.grain=cap+delta
					s.Works.limit_grain(c)
					check(c.grain==cap+mini(delta,0),"capacity boundaries")
		var c=s.cities[s.by_id.ja]
		c.pop=109565
		c.structures={"粮仓":3}
		c.grain=19782
		c.siege_food=63000
		s.war.reserve(s,c)
		check(c.siege_food==48997 and c.grain==0,"split siege reserve")
		c.pop=95000
		s.war.update(c)
		check(c.siege_food==37089 and not c.grain,"besieged downgrade")
		s.war.release_reserve(c)
		check(c.grain==37089 and not c.has("siege_food"),"no refund exploit")
		c.grain=12000
		c.siege_food=10000
		s.war.release_reserve(c)
		check(c.grain==22000,"split under capacity")
	print("STORAGE ",mode," ",count," checks ",failed," errors")
	quit(int(failed>0))
