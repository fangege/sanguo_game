# Exercise actual embedded resources, not a source checkout.
extends SceneTree
const Assets=preload("res://game/themes/gallery_assets.gd")
const Rider=preload("res://game/themes/gallery_rider.gd")
var checks=0
var failures=0
func check(ok,msg):
	checks+=1
	if not ok:
		push_error(str(msg))
		failures+=1
func _initialize():run.call_deferred()
func run():
	check(Assets.lookup("赵云")[0]=="HERO-401","Zhao")
	check(Assets.lookup("诸葛亮")[0]=="HERO-403","Zhuge")
	check(Assets.lookup("王平")[0]=="HERO-506","Wang")
	check(Assets.lookup("无此人").is_empty(),"fallback")
	var unique={}
	var clips=0
	for person in Assets.roster:
		var id=Assets.lookup(person)[0]
		check(Assets.portrait(person)!=null,person)
		if unique.has(id):continue
		unique[id]=true
		var rider=Rider.new()
		check(rider.build(person,"ab1031"),id)
		for close in [false,true]:
			rider.pose(close,.23,1.,0.,0.)
			check(rider.mesh.get_meta("model_id")==id and rider.clip_name=="奔跑",id)
			check(rider.mesh.get_surface_count()==1 and rider.mesh.get_aabb().size.y>2.4,id)
			var a=rider.mesh.surface_get_arrays(0)
			check(a[Mesh.ARRAY_CUSTOM0].size()==a[Mesh.ARRAY_VERTEX].size()*2,"face UV")
			var bones=rider.motion_data.joints
			for v in a[Mesh.ARRAY_TEX_UV]:
				if v.x<0 or v.x>=bones:
					check(false,"bad joint "+id)
					break
		check(rider.near_mesh.surface_get_array_index_len(0)>rider.far_mesh.surface_get_array_index_len(0),"LOD "+id)
		for clip in rider.motion_data.clips:
			rider.pose(true,.5,0.,0.,0.,clip[0],.75)
			check(rider.clip_name==clip[0] and rider.clip_phase==.75,"clip "+id)
			clips+=1
		rider.free()
	check(unique.size()==67 and Assets.roster.size()==400 and clips==544,"coverage")
	print("OFFICERS ",unique.size()," names ",Assets.roster.size()," clips ",clips)
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.begin("shu")
	var s=g.sim
	var w=g.world
	var selected=g.selected.duplicate()
	for key in ["classic","scroll","hero"]:
		g.styles.apply(key,false)
		var counts={}
		for c in s.cities.values():
			var mesh_id=Assets.site_id(w.style_pack.renderer,c,w.catalog_capital(c.id),c.id)
			counts[c.type]=counts.get(c.type,0)+1
			for near in [true,false]:
				var mesh=Assets.site(w.style_pack.renderer,mesh_id,near,w.renderer)
				if mesh_id=="MAP-135":mesh=w.renderer.city_pair()[0 if near else 1]
				check(mesh!=null and mesh.get_meta("model_id")==mesh_id and mesh.surface_get_material(0)!=null,c.id)
		# Check actual streamed nodes, including fallback / naming mistakes.
		var observed={}
		for c in s.cities.values():
			if observed.has(c.id):continue
			g.smooth=s.point(c.p)
			w.update(.3,w.place(c.p)+Vector3.UP*35.)
			for code in w.local_lod:
				var pair=w.local_lod[code]
				if not is_instance_valid(pair[0]):continue
				var site=s.cities[pair[0].get_meta("plot")]
				var want=Assets.site_id(w.style_pack.renderer,site,w.catalog_capital(code),code)
				check(pair[1].mesh.get_meta("model_id","")==want and pair[2].mesh.get_meta("model_id","")==want,code+" "+want)
				observed[code]=true
		check(observed.size()==s.cities.size(),"stream "+key)
		print("STREAM ",key," ",observed.size())
		check(g.selected==selected and counts.has_all(["city","gate","port"]),key)
		print(key," ",counts)
	g.battles.themes.path=""
	g.panel="选国"
	g.battles.open(g,"hex",1)
	var ui=g.rts
	for key in ["jade","hero","ink"]:
		ui.themes.choose(key)
		ui.build_view(true)
		var stage=ui.scene.stage
		check(stage.medium.size()==14 and stage.engines.is_empty(),key+" troops")
		for u in ui.b.units.values():
			if u.k!=7:continue
			var rider=stage.bodies[u.id][1]
			check(rider.rider is Rider and rider.rider.model_id==Assets.lookup(u.title)[0],u.title)
			rider.animate(.2,true,"冲锋",.5)
			check(rider.rider.clip_name=="冲锋" and rider.banner!=null,u.title)
	print("GALLERY5230 ",checks," checks ",failures," failures")
	quit(int(failures>0))
