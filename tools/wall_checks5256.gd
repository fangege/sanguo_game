extends SceneTree
# Inspect the actual 3D meshes, pick points and defender transforms in the exported game.
const UI=preload("res://game/hex/ui.gd")
var checks=0
var failed=0
func verify(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()

func inspect_wall(sim,theme,level):
	var ui=UI.new()
	root.add_child(ui.field)
	ui.themes.current=theme
	var req=sim.encounter.build(sim,4)
	req.city_level=level
	ui.start(req,Vector2.ZERO)
	var b=ui.b
	b.phase=0
	b.begin()
	var stage=ui.scene.stage
	stage.update_units(ui.scene)
	var normal=b.at(b.WALL_X,0)
	var ref=stage.forts[normal][0].mesh
	var ctx=theme+"/"+str(level)
	verify(b.land[b.gate]=="城门" and b.wall_max[b.gate]<b.wall_max[normal],ctx+" weaker gate")
	verify(stage.forts[b.gate][1].visible and stage.forts[b.gate][0].mesh.get_aabb().end.y>ref.get_aabb().end.y,ctx+" gatehouse")
	for y in range(9):
		var p=b.at(b.WALL_X,y)
		if p==b.gate:continue
		var parts=stage.forts[p]
		var mesh=parts[0].mesh
		var label=ctx+" row "+str(y)
		verify(b.land[p]=="城墙" and b.wall_max[p]==b.wall_max[normal],label+" ordinary wall")
		verify(not parts[1].visible and parts[0].visible,label+" no battery flag")
		verify(mesh.get_aabb().size.is_equal_approx(ref.get_aabb().size),label+" uniform dimensions")
		verify(mesh.surface_get_array_len(0)==ref.surface_get_array_len(0),label+" shared geometry")
		verify(is_equal_approx(stage.walk_point(p,b.forts).x,stage.walk_point(normal,b.forts).x),label+" straight walkway")
		verify(parts[2].position.is_equal_approx(stage.wall_base(p)),label+" rubble")
		ui.pointer=stage.canvas(ui.path_point(p))
		verify(ui.siege_pick(stage)==p,label+" mouse")
	for k in [3,6]:
		var u=b.units[k]
		var p=b.at(b.WALL_X,2 if k==3 else 6)
		verify(u.p==p and b.radius(u)==(4 if k==3 else 5),ctx+" deployment and range")
		verify(stage.bodies[k][0].position.distance_to(stage.walk_point(p,b.forts))<.05,ctx+" placement")
		b.forts[p]=0
		b.land[p]="缺口"
		stage.update_units(ui.scene)
		verify(stage.forts[p][2].visible and not stage.forts[p][0].visible and b.radius(u)==(3 if k==3 else 4),ctx+" individual breach")
		verify(b.on_wall(b.gate) and b.on_wall(b.at(b.WALL_X,p.y-1)) and b.on_wall(b.at(b.WALL_X,p.y+1)),ctx+" intact neighbours")
	print(ctx," width=",ref.get_aabb().size.x," checks=",checks," failed=",failed)
	ui.field.free()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("shu","228")
	for theme in ["jade","hero","ink"]:
		for level in range(1,6):
			inspect_wall(g.sim,theme,level)
			await process_frame
	print("CHECKS ",checks-failed,"/",checks)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
