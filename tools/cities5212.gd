extends SceneTree
const Board=preload("res://game/hex/board.gd")
var checks=0
var failures=0

func _initialize():
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.difficulty=1
	g.battles.open(g,"hex",3)
	var ui=g.rts
	for index in [2,3]:
		var req=ui.samples[index].duplicate(true)
		for level in range(1,6):
			req.city_level=level
			for hp in [0,910,1050,1090,1225,1360,1450,1800]:
				req.gate_hp=hp
				var b=Board.new(req)
				var door=roundi(hp*0.65)
				check(b.city_rank==level and b.forts[b.gate]==door,"gate durability")
				for p in b.forts:
					if p!=b.gate:check(b.forts[p]==hp,"intact base value")
				check(b.breached()==(hp==0),"pre-breached")
				if level>=4:
					var bridge=b.at(6,4)
					var kind="木吊桥" if level==4 else "石拱桥"
					check(b.land[bridge]==kind and b.land.values().count(kind)==1,"one crossing")
					check(b.arts.near_water(b,bridge) and b.land.values().count("护城河")==8,"water")
				else:check(not b.moat and b.land.values().count("护城河")==0,"dry")
			req.gate_hp=1050
			var gate_hits=volleys(req,4)
			var wall_hits=volleys(req,1)
			check(gate_hits<wall_hits,"gate opens sooner")
			print("side ",index," city ",level," volleys ",gate_hits," / ",wall_hits)
	for style in ["jade","hero","ink"]:
		ui.themes.choose(style)
		var last_height=0.
		for level in range(1,6):
			var req=ui.samples[2].duplicate(true)
			req.gate_hp=1050
			req.city_level=level
			ui.start(req,Vector2.ZERO)
			var b=ui.b
			var stage=ui.scene.stage
			stage.update_units(ui.scene)
			var info=ui.display_state(null,b.gate,false)
			check("65%" in info.hint and "683 / 683" in info.label,"door tooltip")
			check(stage.forts[b.gate][0].mesh.get_surface_count()>0,"gate mesh")
			for p in b.platforms:
				var pos=stage.bodies[b.occupant(p)][0].position
				check(is_equal_approx(pos.y,stage.terrain.place(p).y+stage.deck(p).y),"deployed on deck")
				check(stage.deck(p).y>last_height,"tier height")
			last_height=stage.deck(b.platforms[0]).y
			for zoom in 2:
				ui.pointer=ui.point(b.gate)
				check(ui.pick()==b.gate,"gate pick")
				ui.command("镜头")
	print("CITIES5212 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))

func volleys(req,y):
	var b=Board.new(req)
	var gun=b.units[b.army.attacker*7+6]
	gun.p=b.at(5,y)
	var target=b.at(8,y)
	var hits=0
	while b.forts[target]>0 and hits<10:
		b.begin()
		if not b.attack(gun,target):
			check(false,"siege attack")
			break
		hits+=1
	check(b.land[target]=="缺口" and b.wall_hp(target)==0,"open tile")
	for p in b.forts:
		if p!=target:check(b.forts[p]==b.wall_max[p],"neighbor preserved")
	return hits
