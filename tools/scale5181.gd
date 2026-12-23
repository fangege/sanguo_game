extends SceneTree

const Board=preload("res://game/hex/board.gd")
const UI=preload("res://game/hex/ui.gd")
const Blockade=preload("res://game/strategy/blockade.gd")
var checks=0
var failures=0

func check(condition,label):
	checks+=1
	if not condition:
		failures+=1
		push_error(label)

func ticket(level,kind="city",defending=false):
	var groups=[]
	for side in 2:
		groups.append({side=side,slot=-1-side,index=-1,names=[],mix=[800,900,600,800,500,300,100],power=1.})
	return {city_level=level,city_kind=kind,gate_hp=600,siege=kind!="field",defending=defending,
		groups=groups,heroes={},practice=false,branches=["民兵","盾兵","枪兵","弓兵","轻骑","重骑","投石"],factions=["cao","liu"]}

func layouts():
	for row in [[29999,1,1],[30000,2,3],[59999,2,3],[60000,4,5],[99999,4,5],[100000,5,7]]:
		var c={type="city",pop=row[0],wall=100}
		Blockade.new().update(c)
		check(c.level==row[1],"population boundary")
		for defending in [false,true]:
			for terrain in 4:
				var req=ticket(c.level,"city",defending)
				req.ground=terrain
				req.ground_seed=381
				var b=Board.new(req)
				check(b.city_cells.size()==row[2] and b.city in b.city_cells,"city size")
				check(b.forts.size()==c.level and b.limit==16+4*c.level,"camps and limit")
				var seen={}
				for p in b.structure_tiles():
					check(p not in seen and p in b.land,"structure collision")
					seen[p]=true
					check(b.protected_site(p,b.phase) and not b.protected_site(p,1-b.phase),"side")
					check(b.stronghold(p),"sortie exclusion")
					if p in b.city_cells:
						check(b.dist(b.city,p)<=1 and b.wall_hp(p)==600,"shared keep")
					else:check(b.land[p]=="碉堡" and b.wall_hp(p)==270,"independent camp")
				check(seen.size()==row[2]+c.level-1,"unique tiles")
	for row in [["port",1,20],["gate",3,28],["field",0,40]]:
		var b=Board.new(ticket(5,row[0]))
		check(b.structure_tiles().size()==row[1] and b.limit==row[2],"special site")
		check(b.city_cells.size()==mini(1,row[1]),"special footprint")
	var legacy=Board.new(ticket(3))
	check(legacy.city_cells.size()==3 and legacy.limit==28,"legacy level")

func breach(defending):
	var b=Board.new(ticket(5,"city",defending))
	var offset=7*b.phase
	var gun=b.units[offset+6]
	var foot=b.units[offset+1]
	var front=b.at(9,4)
	var camp=b.at(8,3)
	var other=7-offset
	b.units[other+1].p=b.at(12,4)
	b.units[other+3].p=b.at(12,2)
	gun.p=b.at(6,4)
	foot.p=b.at(8,4)
	check(front not in b.reach(foot) and not b.can_enter(foot,front),"no walking through wall")
	check(b.target(gun,front)=="破墙" and not b.target(gun,b.city),"legal perimeter shot")
	check(b.brain.attacks(b,1).any(func(o):return o.id==gun.id and o.p==front),"AI sees empty perimeter")
	check(b.attack(gun,front),"hit front")
	check(b.wall_hp(front)==220 and b.wall_hp(b.city)==220 and b.wall_hp(camp)==270,"one HP pool")
	b.begin()
	gun.p=b.at(7,3)
	check(b.attack(gun,camp) and b.wall_hp(camp)==0 and b.wall_hp(front)==220,"camp isolated")
	b.begin()
	check(b.attack(gun,b.at(9,3)),"breach on another face")
	check(b.city_cells.all(func(p):return not b.wall_hp(p)) and b.units[14].done and not b.army.wall,"collapse")
	check(b.wall_hp(b.at(8,5))==270 and b.winner<0,"other camp remains")
	check(not b.can_enter(gun,b.city) and not b.can_enter(b.units[offset+3],b.city),"melee only")
	check(b.move(foot,front) and b.winner<0,"ward alone does not win")
	b.begin()
	check(b.move(foot,b.city) and b.winner==b.army.attacker and b.reason=="占领主城","take keep")

func rout():
	var req=ticket(5)
	req.groups[1].names=["张辽"]
	req.heroes={"张辽":{war=94,wit=80}}
	var b=Board.new(req)
	b.units.erase(18)
	b.check_rout(1)
	check(b.winner<0 and not b.surrendered,"last general before breach")
	b.units[6].p=b.at(6,4)
	b.army.count[6]=200
	check(b.attack(b.units[6],b.at(9,4)) and b.surrendered and b.winner==0,"surrender after breach")

func autoplay(superior=false):
	for level in [1,2,4,5]:
		for difficulty in 3:
			var req=ticket(level,"city",difficulty==1)
			req.difficulty=difficulty
			if superior:req.groups[int(req.defending)].mix=[2400,2700,1800,2400,1500,900,300]
			var b=Board.new(req)
			var ticks=0
			while b.winner<0 and ticks<2000:
				b.brain.step(b)
				ticks+=1
			print("3x=",superior," level=",level," AI=",difficulty," turns=",b.turn," winner=",b.winner," ",b.reason," HP=",b.wall_hp(b.city))
			if superior:check(b.winner==b.army.attacker,"superior attack")
			check(b.winner in [0,1] and b.turn<=b.limit,"AI terminates")
			check(b.winner!=b.army.attacker or not b.wall_hp(b.city),"no premature victory")

func visuals():
	for theme in ["jade","ink"]:
		for level in [1,2,4,5]:
			var ui=UI.new()
			root.add_child(ui.field)
			ui.themes.current=theme
			var req=ticket(level)
			req.gate_hp=200
			ui.start(req,Vector2.ZERO)
			var b=ui.b
			var stage=ui.scene.stage
			ui.command("换城重开")
			check(ui.b==b and ui.themes.current==theme,"campaign cannot change footprint")
			check(stage.forts.size()==b.structure_tiles().size(),"3D footprint")
			var front=b.city if level==1 else b.at(9,4)
			b.units[6].p=front+Vector2i.LEFT*3
			var saved=ui.scene.snapshot()
			check(b.attack(b.units[6],front),"animated hit")
			ui.scene.animate(saved)
			stage.update_units(ui.scene)
			check(b.city_cells.all(func(p):return stage.forts[p][0].visible),"before impact")
			ui.scene.tick(1.32)
			stage.update_units(ui.scene)
			check(b.city_cells.all(func(p):return not stage.forts[p][0].visible and stage.forts[p][2].visible),"collapse all wards")
			check(b.forts.keys().all(func(p):return p==b.city or stage.forts[p][0].visible),"camp survives animation")
			if level>1:
				check("主城中心" in ui.display_state(null,front,false).label,"breach hint")
			ui.field.free()
	var trial=UI.new()
	root.add_child(trial.field)
	var sample=ticket(3)
	sample.practice=true
	trial.start(sample,Vector2.ZERO)
	for size in [5,7,1,3]:
		trial.command("换城重开")
		check(trial.b.city_cells.size()==size and sample.city_level==3,"trial restart")
	trial.field.free()

func _initialize():
	run.call_deferred()

func run():
	layouts()
	breach(false)
	breach(true)
	rout()
	autoplay()
	autoplay(true)
	visuals()
	print("Scale checks=",checks," failures=",failures)
	quit(int(failures>0))
