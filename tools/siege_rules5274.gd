extends SceneTree
var checks=0
var failed=0
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	var w=s.war
	check(w.decide(0,55,0,4,9,false,false,false,false)==1,"basic 55")
	check(w.decide(0,54,0,4,9,false,false,false,false)!=1,"basic below 55")
	check(w.decide(1,50,0,4,9,false,false,false,false)==1,"standard 50")
	check(w.decide(1,50,0,5,1,false,false,false,false)==0,"outlast garrison")
	check(w.decide(1,50,0,1,1,false,false,false,false)==1,"last safe opportunity")
	check(w.decide(1,47,1,2,7,false,false,false,false)<0,"avoid costly marginal assault")
	check(w.decide(1,48,1,2,7,false,false,false,false)>0,"ordinary second opportunity")
	check(w.decide(1,44,0,4,8,true,false,false,false)==0,"wait for real support")
	check(w.decide(2,49,0,5,8,false,true,false,false)==1,"preempt relief")
	check(w.decide(2,49,0,5,8,false,false,true,false)==1,"siege engines")
	check(w.decide(2,49,0,5,8,false,false,false,true)==1,"weak walls")
	check(w.decide(2,49,0,5,8,false,false,false,false)!=1,"sound wall")
	for lv in 4:
		for odds in range(0,101):
			check(w.decide(lv,odds,0,1,1,true,false,true,true)!=0,"no waiting into starvation")
		check(w.decide(lv,20,0,5,9,false,false,false,false)<0,"break off")
		check(w.decide(lv,75,0,4,9,false,false,false,false)==1,"decisive advantage")
		for tier in range(1,6):
			s.reset("wei","228")
			s.state.difficulty=lv
			var c=s.cities[s.home()]
			var base=s.cities[s.by_id[s.cfg.starts.shu.capital]]
			var p=s.links[c.p].filter(func(q):return s.legal(q) and q not in s.cities)[0]
			var a=s.armies[s.spawn(p,[base.pool.pop_back()],8000,base.side,"普通步兵",90000)]
			a.mix=[8000,0,0,0,0,0,0]
			c.level=tier
			c.wall=w.WALL[tier-1]
			c.guard=500
			c.grain=50000
			s.corps.sync(c)
			w.start(s,a,c)
			check(w.current(s,c)==a,"start")
			w.tick(s)
			check(a.get("elapsed",-1)==0 and not s.event,"arrival")
			var n=a.need
			check(n==maxi(1,tier-1),"minimum for city level")
			check(w.days(c,[6400,0,0,0,0,0,1600],8000)==maxi(1,tier-4),"engine minimum")
			for i in n-1:w.tick(s)
			check(a.has("block") and not s.event and a.elapsed==n-1,"no early breach")
			w.tick(s)
			check(s.event.get("protect",false) and not s.event.get("sortie",false) and not a.has("block"),"player gets defense decision")
			s.event={}
			s.reset("wei","228")
			s.state.difficulty=lv
			c=s.cities[s.home()]
			base=s.cities[s.by_id[s.cfg.starts.shu.capital]]
			a=s.armies[s.spawn(p,[base.pool.pop_back()],2500,base.side,"普通步兵",9900)]
			a.mix=[2500,0,0,0,0,0,0]
			c.level=tier
			c.wall=w.WALL[tier-1]
			c.guard=4500
			c.grain=50000
			s.corps.sync(c)
			w.start(s,a,c)
			a.erase("arrival")
			a.elapsed=a.need-1
			a.grain=s.economy.ration(a,s)
			w.tick(s)
			check(a.grain>0 and not a.has("block") and not c.has("besieger") and not c.has("siege_food"),"orderly withdrawal")
			check(a.get("returning",false) and a.id in s.armies,"real return trip")
	print("SIEGE checks=",checks," failed=",failed)
	quit(1 if failed else 0)
