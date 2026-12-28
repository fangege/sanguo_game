extends SceneTree
var s
var n=0
var failed=0
func check(ok,label):
	n+=1
	if not ok:
		print("FAIL ",label)
		failed+=1

func setup(year,player_attack,guard,wall,men=4000):
	var owner={"190":"dong","196":"ma","228":"shu"}[year]
	var attacker={"190":"ma","196":"cao","228":"wei"}[year]
	s.reset(attacker if player_attack else owner,year)
	var c=s.cities[s.by_id.n4]
	var from_city=s.cities[s.by_id[s.cfg.starts[attacker].capital]]
	var q=s.links[c.p].filter(func(p):return s.war.land_edge(s,p,c.p) and p not in s.cities and not s.armies.values().any(func(b):return b.p==p))[0]
	var a=s.armies[s.spawn(q,[from_city.pool.pop_back()],men,attacker,"普通步兵",90000)]
	a.mix=[men,0,0,0,0,0,0]
	a.objective=c.p
	a.path=[c.p]
	c.guard=guard
	c.wall=wall
	c.grain=50000
	s.corps.sync(c)
	return [a,c]

func arrive(a,c,last=false):
	s.interactive_step=true
	if a.side==s.player:s.contact(a,c.p)
	else:s.regent.move(s,a,.125,last)
	if s.event.get("kind")=="宣战":s.answer_conflict(true)
	s.interactive_step=false

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	for year in ["190","196","228"]:
		for pair in [[500,60],[0,60],[0,0]]:
			var f=setup(year,false,pair[0],pair[1])
			var a=f[0];var c=f[1]
			var before=c.side
			arrive(a,c)
			print(year," ",c.title," guard=",pair[0]," wall=",pair[1]," owner=",before,"->",c.side," siege=",a.has("block")," event=",s.event.get("kind","-"))
			check(before==c.side and s.war.current(s,c)==a and not s.event,"no arrival capture")
			check(s.muster.teams(s,c).is_empty() and a.elapsed==0 and a.need==2,"two turns without teams")
			check(load("res://game/turns.gd").new().defense_checks(s).any(func(row):return row.p==c.p and row.days==2),"alert")
			s.war.tick(s)
			check(c.wall==pair[1] and a.elapsed==0 and c.side==before and not s.event,"free response")
			s.war.tick(s)
			check(a.elapsed==1 and c.side==before and not s.event,"no early conquest")
	for year in ["190","196","228"]:
		for player in [false,true]:
			for wall in [0,60]:
				for rank in range(1,6):
					var f=setup(year,player,0,wall)
					var a=f[0];var c=f[1]
					c.level=rank
					c.wall=mini(wall,s.war.WALL[rank-1])
					var before=c.side
					var original=c.wall
					var rounds=s.war.supply_rounds(s,c,a.mix,a.men)
					arrive(a,c)
					check(a.get("need",0)==rank and c.side==before,"rank minimum")
					if not a.has("block"):continue
					s.war.launch(s,a)
					check(c.side==before and not s.event and s.war.current(s,c)==a,"early launch denied")
					s.war.tick(s)
					check(a.get("elapsed",-1)==0 and c.wall==original and not s.event,"arrival")
					var spent=0
					var hp=[c.wall]
					while a.has("block") and spent<14:
						spent+=1
						s.war.tick(s)
						hp.append(c.wall)
						check(c.side==before or (spent>=rank and c.wall==0),"no capture before minimum and zero wall")
						if c.side==before:check(not s.event,"no empty battle prompt")
					check(spent==rounds-1 and c.side==a.side and s.war.current(s,c)==null and not a.has("block"),"finished siege "+year+str([player,wall,rank,hp,spent,c.side,s.event.get("kind","")]))
					check(s.stationed(a),"winner stationed")
					if rank==2 and year=="196":print("RANK2 player_attack=",player," wall=",hp," spent=",spent)
	for player in [false,true]:
		var f=setup("196",player,0,60,999)
		arrive(f[0],f[1])
		check(not f[0].has("block") and f[1].side=="ma" and not s.event,"below minimum")
		f=setup("196",player,0,60)
		arrive(f[0],f[1])
		f[0].grain=0
		s.war.tick(s)
		check(not f[0].has("block") and f[1].side=="ma" and f[1].wall==60,"starvation")
		f=setup("196",player,0,60)
		arrive(f[0],f[1])
		s.war.tick(s)
		s.war.tick(s)
		var path="user://tianshui5287.sav"
		var saved=s.save_game(path) and s.load_game(path)
		check(saved,"save and load")
		if saved:
			var c=s.cities[s.by_id.n4]
			var a=s.war.current(s,c)
			check(a and a.elapsed==1 and a.need==2 and c.wall==58,"saved progress")
			# Reinforcement after arrival cancels the empty-city resolution.
			c.guard=500
			s.corps.sync(c)
			s.war.tick(s)
			check(c.side=="ma" and not a.get("wall_phase",false),"reinforcement restores defense")
			check(s.event.get("protect",false) if not player else a.id in s.war.notices(s),"real defenders receive decision")
	var late=setup("196",false,0,60)
	arrive(late[0],late[1],true)
	check(late[0].get("elapsed",-1)==0 and not late[0].has("arrival") and late[1].side=="ma","last step after settlement")
	s.war.tick(s)
	check(late[0].elapsed==1 and late[1].side=="ma","one full response")
	for year in ["190","196","228"]:
		s.reset("shu" if year=="228" else "ma",year)
		for town in s.cities.values():
			var vacant=town.duplicate(true)
			vacant.guard=0
			vacant.squads=[]
			check(s.war.required(s,vacant)==(town.type=="city"),"empty site "+town.title)
			if town.type=="city":
				var opponent="wei" if year=="228" else "cao"
				check(s.war.defended_bank(s,opponent,vacant.p)==(town.side!=opponent and not s.at_peace(opponent,town.side)),"landing")
	# Real settlement includes the economy, food, automatic training and AI.
	var daily=setup("196",false,0,60)
	var town=daily[1]
	var column=daily[0]
	arrive(column,town)
	var curve=[town.wall]
	for day in 5:
		s.daily()
		curve.append(town.wall)
		if day<4:check(town.side=="ma" and not s.event,"real day "+str(day))
	print("DAILY ",curve," owner=",town.side)
	check(curve==[60,60,58,32,6,0] and town.side==column.side,"real daily cycle")
	var posted=setup("196",false,0,60)
	var place=posted[1]
	var team=s.armies[s.spawn(place.p,[place.pool.pop_back()],500,place.side,"普通步兵",8000)]
	team.mix=[500,0,0,0,0,0,0]
	team.station=place.p
	arrive(posted[0],place)
	check(not posted[0].get("wall_phase",false) and s.muster.strength_at(s,place)==500,"posted troops count")
	for i in 3:s.war.tick(s)
	check(s.event.get("protect",false) and place.side=="ma","posted troops get battle")
	print("CHECKS ",n," failed=",failed)
	quit(1 if failed else 0)
