extends SceneTree
const Colors=preload("res://game/shared/insignia.gd")
# Capture transforms on the CPU, before the headless renderer discards them.
class Probe extends "res://game/valley.gd":
	var palms=0
	var misplaced=0
	func part(p,size,col,kind="box",rot=0.0):
		if kind=="palm":
			palms+=1
			if climate_at(logical_map(Vector2(p.x,p.z)))!="palm":misplaced+=1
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
				var stands=0
				for zone in w.active.values():
					if zone.get_meta("far"):continue
					for node in zone.get_children():
						if node.name=="Canopy":
							assert(node.mesh.get_surface_count()==1)
							stands+=1
						if not node is MultiMeshInstance3D:continue
						for kind in ["palm","pine","leaf","tuft","scree","crag"]:
							if node.multimesh.mesh==w.crowns.get(kind):
								stats[kind]=stats.get(kind,0)+node.multimesh.instance_count
				if city in ["cd","n20","jl"]:assert(stands>0)
				if simple:assert(not stats.has("tuft") and not stats.has("scree"))
				if checks[city]=="palm":assert(stats.has("palm"))

				if checks[city]=="snow":assert(stats.pine>stats.get("leaf",0))
				if zoom==54.:print(city," ",stands," stands ",simple," ",stats)
	var owned={}
	var sprays=0
	var wood=0
	var cold=0
	var broad=0
	for key in w.canopy.roots:
		var data=w.canopy.cache[key].surface_get_arrays(0)
		var sites=w.canopy.roots[key]
		for p in sites:
			assert(w.chunk(p)==key and not owned.has(p))
			owned[p]=true
			assert(w.canopy.clearance(w,p)>.06)
		var uv=data[Mesh.ARRAY_TEX_UV]
		var shades=data[Mesh.ARRAY_COLOR]
		var vertices=data[Mesh.ARRAY_VERTEX]
		assert(vertices.size()==uv.size() and data[Mesh.ARRAY_INDEX].size()*2==vertices.size()*3)
		for k in range(0,vertices.size(),4):
			assert(uv[k].y>.98 and uv[k+1].y<.02)
			assert(vertices[k].distance_to(vertices[k+1])<6.)
			if shades[k].a<.1:
				wood+=1
				continue
			if shades[k].b>.9:cold+=1
			if uv[k].x>.5:broad+=1
			sprays+=1
	assert(owned.size()>1000 and wood==owned.size()*2)
	assert(sprays>=19*owned.size() and cold>0 and broad>0)
	print("root sites ",owned.size()," foliage sprays ",sprays," snow ",cold," broadleaf ",broad)
	assert(w.palms>0 and w.misplaced==0)
	Colors.economy=false
	g.styles.apply("classic",false)
	w.update(0,g.cam.position)
	assert(w.ground_paint==w.classic_ground and not w.crowns.has("palm"))
	for zone in w.active.values():assert(not zone.has_node("Canopy"))
	print("PASS regions482 nine sites, three zooms, two quality settings")
	quit()
