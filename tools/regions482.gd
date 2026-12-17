extends SceneTree
const Colors=preload("res://game/shared/insignia.gd")
# Capture transforms on the CPU, before the headless renderer discards them.
class Probe extends "res://game/valley.gd":
	var palms=0
	var misplaced=0
	func part(p,size,col,kind="box",rot=0.0):
		if kind=="palm":
			palms+=1
			if climate_at(Vector2(p.x,p.z))!="palm":misplaced+=1
		super.part(p,size,col,kind,rot)
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	for unused in [g.world.sun,g.world.towns,g.world.moving,g.world.life]:unused.free()
	g.world.free()
	g.world=Probe.new()
	root.add_child(g)
	g.set_process(false)
	g.begin("shu","228")
	g.follow=false
	var w=g.world
	var day=g.sim.state.day
	var checks={"n20":"snow","n21":"snow","n2":"gobi","n22":"steppe","n14":"plain","n28":"palm","n26":"palm","cd":"green","jl":"green"}
	for simple in [false,true]:
		Colors.economy=simple
		g.styles.apply("hero",false)
		for city in checks:
			g.focus=g.sim.point(g.sim.by_id[city])
			g.smooth=g.focus
			assert(w.climate_at(g.focus)==checks[city],city)
			for zoom in [24.,54.,160.]:
				g.distance=zoom
				g.zoom=zoom
				g.camera(1.)
				w.update(0,g.cam.position)
				assert(g.sim.state.day==day)
				var stats={}
				for zone in w.active.values():
					if zone.get_meta("far"):continue
					for node in zone.get_children():
						if not node is MultiMeshInstance3D:continue
						for kind in ["palm","pine","leaf","tuft","scree","crag"]:
							if node.multimesh.mesh==w.crowns.get(kind):
								stats[kind]=stats.get(kind,0)+node.multimesh.instance_count
				if simple:assert(not stats.has("tuft") and not stats.has("scree"))
				if checks[city]=="palm":assert(stats.has("palm"))

				if checks[city]=="snow":assert(stats.pine>stats.get("leaf",0))
				if zoom==54.:print(city," ",simple," ",stats)
	assert(w.palms>0 and w.misplaced==0)
	Colors.economy=false
	g.styles.apply("classic",false)
	w.update(0,g.cam.position)
	assert(w.ground_paint==w.classic_ground and not w.crowns.has("palm"))
	print("PASS regions482 nine sites, three zooms, two quality settings")
	quit()
