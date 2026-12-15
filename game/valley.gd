extends Node3D
var sim
var height=FileAccess.get_file_as_bytes("res://data/height30.bin").to_float32_array()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var towns=Node3D.new()
var moving=Node3D.new()
var mounts={}
var vessels={}
var batches={}
var rng=RandomNumberGenerator.new()
var rev=-1
var life=preload("res://game/life.gd").new()
var weather
var hulls=[]
var wind
func ground(p):
	var v=(p*(48.0/18)+Vector2(36,36))/6
	v=v.clamp(Vector2.ZERO,Vector2(647,351))
	var x=clampi(int(v.x),0,646)
	var y=clampi(int(v.y),0,350)
	var a=x+y*648
	return lerpf(lerpf(height[a],height[a+1],v.x-x),lerpf(height[a+648],height[a+649],v.x-x),v.y-y)
func at(p):
	return Vector3(p.x,ground(p),p.y)
func place(i):return at(sim.point(i))
func land():
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices=PackedVector3Array()
	var uvs=PackedVector2Array()
	var indices=PackedInt32Array()
	var normals=PackedVector3Array()
	for j in 352:
		for i in 648:
			var k=j*648+i
			var p=(Vector2(i,j)*6-Vector2(36,36))*.375
			vertices.push_back(Vector3(p.x,height[k],p.y))
			uvs.push_back(Vector2(i/648.,j/352.))
			normals.push_back(Vector3(height[maxi(k-1,0)]-height[mini(k+1,height.size()-1)],4.5,height[maxi(k-648,0)]-height[mini(k+648,height.size()-1)]).normalized())
			if i<647 and j<351:indices.append_array([k,k+1,k+648,k+1,k+649,k+648])
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=load("res://art/basin.jpg")
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	add_child(node)
	var water=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(1457,791)
	plane.subdivide_depth=147
	plane.subdivide_width=280
	water.mesh=plane
	water.position=Vector3(715,-.05,382)
	var m=ShaderMaterial.new()
	m.shader=load("res://game/water.gdshader")
	water.material_override=m
	add_child(water)
func part(p,size,col,kind="box",rot=0.0):
	var key=[col,kind]
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(Basis(Vector3.UP,rot).scaled_local(size),p))
func flush(parent):
	for k in batches:
		var mesh
		if k[1]=="box":mesh=BoxMesh.new()
		elif k[1] in ["stone","leaf"]:
			mesh=SphereMesh.new()
			mesh.radial_segments=10 if k[1]=="leaf" else 7
			mesh.rings=5 if k[1]=="leaf" else 3
			mesh.height=1
		else:
			mesh=CylinderMesh.new()
			mesh.height=1
			mesh.top_radius=.42
			mesh.radial_segments=8
		var mat
		if k[1]=="leaf":
			mat=ShaderMaterial.new()
			mat.shader=load("res://game/wind.gdshader")
			mat.set_shader_parameter("tint",Color(k[0]))
		else:
			mat=StandardMaterial3D.new()
			mat.albedo_color=Color(k[0])
		mesh.material=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=batches[k].size()
		for j in mm.instance_count:mm.set_instance_transform(j,batches[k][j])
		var mi=MultiMeshInstance3D.new()
		mi.multimesh=mm
		parent.add_child(mi)
	batches.clear()
const CHUNK=96
var zones={}
var active={}
var last_zone=Vector2i(-999,-999)
var stream_radius=0
var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/models.json"))
var landmarks={}
var model_dir=""
var templates={}
func external_catalog(folder):
	var file=folder.path_join("models.json")
	if not FileAccess.file_exists(file):return
	var entries=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not entries is Dictionary:return
	model_dir=folder
	for id in entries:
		var cfg=entries[id]
		if not cfg is Dictionary or not cfg.get("model") is String:continue
		var valid=true
		for field in ["distance","scale","rotation","lift"]:
			if cfg.has(field) and typeof(cfg[field]) not in [TYPE_FLOAT,TYPE_INT]:valid=false
		if not valid or cfg.get("scale",1.)<=0:continue
		if external_model(cfg.model)!=null:catalog[id]=cfg
func external_model(file):
	if not file is String or file.get_file()!=file or not file.to_lower().ends_with(".glb"):return null
	if templates.has(file):return templates[file]
	var path=model_dir.path_join(file)
	if not FileAccess.file_exists(path):return null
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_file(path,state)!=OK:return null
	var root=doc.generate_scene(state)
	if root==null:return null
	var scene=PackedScene.new()
	var success=scene.pack(root)==OK
	root.free()
	if not success:return null
	templates[file]=scene
	return scene
func city_mesh(path):
	if not path is String:return null
	if path.begins_with("res://art/cities/") and ResourceLoader.exists(path):return load(path)
	return external_model(path)
func mount_city(group,c):
	if not catalog.has(c.id):return false
	var cfg=catalog[c.id]
	var model=city_mesh(cfg.model)
	if model==null:return false
	var pivot=Node3D.new()
	group.add_child(pivot)
	pivot.position=place(c.p)+Vector3.UP*cfg.get("lift",0.)
	pivot.scale=Vector3.ONE*cfg.get("scale",1.)
	pivot.rotation_degrees.y=cfg.get("rotation",0.)
	var near_node=model.instantiate()
	pivot.add_child(near_node)
	var far_node=null
	var far_model=city_mesh(cfg.get("far"))
	if far_model!=null:
		far_node=far_model.instantiate()
		pivot.add_child(far_node)
	landmarks[c.id]=[pivot,near_node,far_node]
	for i in c.built.size():
		var q=sim.point(c.p)+Vector2(-6+i*2.4,8.8)
		facility(at(q),c.built[i])
	return true
func chunk(p):
	return Vector2i(floori(p.x/CHUNK),floori(p.y/CHUNK))
func stream():
	if get_parent().before_map:return
	var center=chunk(get_parent().smooth)
	var radius=clampi(ceili(get_parent().distance*1.35/CHUNK),2,5)
	if center==last_zone and radius==stream_radius and rev==sim.revision:return
	last_zone=center
	stream_radius=radius
	for key in active.keys():
		var delta=(key-center).abs()
		var span=maxi(delta.x,delta.y)
		if rev!=sim.revision or span>radius or active[key].get_meta("far")!=(span>2):
			active[key].free()
			active.erase(key)
	rev=sim.revision
	for key in zones:
		var delta=(key-center).abs()
		var span=maxi(delta.x,delta.y)
		if active.has(key) or span>radius:continue
		var group=Node3D.new()
		group.set_meta("far",span>2)
		active[key]=group
		towns.add_child(group)
		for i in zones[key]:
			if i in sim.cities and not mount_city(group,sim.cities[i]):build_city(sim.cities[i])
			if i in sim.state.buildings:facility(place(i),sim.state.buildings[i])
		forests(key,group,span>2)
func forests(key,group,far_zone):
	rng.seed=319+key.x+key.y*100
	for i in zones[key]:
		var t=sim.cells[i]
		if t=="~":continue
		var a=sim.point(i)
		if t=="t" and not far_zone:
			for j in 11:
				var loc=a+Vector2(-6+j*.57,4.2)
				part(at(loc)+Vector3.UP*.13,Vector3(.46,.23,4.6),"c69c41" if j%3 else "9c8a39")
		var count=41 if t in ["F","f"] else 15 if t=="m" else 6
		for j in (ceili(count*.25) if far_zone else count):
			var b=a+Vector2(rng.randf_range(-8,8),rng.randf_range(-7.7,7.7))
			var p=at(b)
			if i in sim.cities and sim.cities[i].id in catalog:continue
			var to_city=b.distance_to(sim.point(sim.by_id.cd))
			if to_city<11:continue
			if p.y<.08 or (sim.legal(i) and b.distance_to(a)<6.5) or (i in sim.cities and b.distance_to(a)<8):continue
			var road=false
			for other in sim.links[i]:
				if sim.roads.has(sim.edge(i,other)) and Geometry2D.get_closest_point_to_segment(b,a,sim.point(other)).distance_to(b)<2.4:road=true
			if road:continue
			var f=rng.randf_range(.65,1.35)
			if far_zone:
				part(p+Vector3.UP*1.6*f,Vector3(2.4,3.8,2.4)*f,"305b34","leaf")
				continue
			if to_city<28 or (a.y>332 and j%3==0) or (a.y<270 and a.x<500):
				part(p+Vector3.UP*.62*f,Vector3(.14,1.58,.14)*f,"58402d","trunk")
				for u in 6:
					var offset=Vector3(.44*sin(u*2.4),1.12+u*.15,.44*cos(u*2.4))
					part(p+offset*f,Vector3(1.17,1.24,1.14)*f,["214535","2d5b42","45663c","567944","668646","7d984c"][u],"leaf",u)
				continue
			if p.y>6 or j%11==0:
				part(p,Vector3(2.7,1.33,2.1)*f,["888371","756b59","a39a80"][j%3],"stone",j)
				continue
			part(p+Vector3.UP*.97*f,Vector3(.25,2.43,.25)*f,"58402d","trunk")
			for u in 4:
				var w=2.62-u*.39
				part(p+Vector3.UP*(1.52+.56*u)*f,Vector3(w,1.34-u*.06,w*.93)*f,["1f4a33","305b34","466c36","5c7a3b","92843b"][(i+j)%4],"leaf",j+u)
	flush(group)
func house(p,s,stories,side):
	var tint=sim.map.strategy.factions.get(side,"#897352")
	for i in stories:
		var a=p+Vector3.UP*i*1.72*s
		part(a+Vector3.UP*.77*s,Vector3(3,1.55,2.05)*s,"b2482c")
		for z in [-1,1]:
			for x in 5:part(a+Vector3((x-2)*.612,.88,z*1.045)*s,Vector3(.4,.91,.075)*s,"f4c684" if x%2 else "392720")
		for k in 6:
			part(a+Vector3.UP*(1.56+k*.137)*s,Vector3(4.58-k*.413,.18,3.28-k*.54)*s,"be8a43" if k==0 else "354451")
		for x in [-1,1]:
			for z in [-1,1]:part(a+Vector3(x*2.13,1.8,z*1.44)*s,Vector3(.29,.46,.29)*s,"c8a054")
		for d in [-1,1]:
			part(a+Vector3(d*1.38,2.49,0)*s,Vector3(.38,.44,.22)*s,"d7a64b")
		part(a+Vector3.UP*2.4*s,Vector3(2.96,.12,.25)*s,"e3ae57")
	part(p+Vector3(1.42,1.5,1.24)*s,Vector3(.09,3,.09)*s,"513320")
	part(p+Vector3(1.89,2.53,1.24)*s,Vector3(.91,.83,.11)*s,tint)
func build_city(c):
	var p=place(c.p)
	var r=2.9+c.level*.63
	if c.type=="port":
		for i in 13:part(p+Vector3(0,.25,i*.43),Vector3(5,.5,.39),"926440")
		house(p,1,1,c.side)
	else:
		for d in [-1,1]:
			var h=1.8+c.level*.3
			for z in [-1,1]:
				part(p+Vector3(d*(r*.5+.58),h*.5-.52,z*r),Vector3(r-1,h+1,.81),"918774")
				for k in 6:part(p+Vector3(d*(1.35+k*(r-1.4)/5),h+.21,z*r),Vector3(.38,.56,.71),"b4a489")
			part(p+Vector3(d*r,h*.5-.53,0),Vector3(.78,h+1,r*2),"827969")
			part(p+Vector3(0,h-.28,r*d),Vector3(2.58,.68,1),"ac9873")
			house(p+Vector3(0,h,r*d),.69,1,c.side)
			if c.level>=3:
				for z in [-1,1]:house(p+Vector3(d*r,h,z*r),.58,1,c.side)
		house(p+Vector3.UP*.06,1.09+c.level*.14,1+int(c.level/2),c.side)
		for j in c.level*2:
			var offset=Vector2(1,0).rotated(j*2.4)*(r+1.4)
			house(at(sim.point(c.p)+offset),.44,1,c.side)
	for j in c.built.size():
		var q=sim.point(c.p)+Vector2(1,0).rotated(j*1.04)*(r+2.5)
		facility(at(q),c.built[j])
func facility(p,t):
	match t:
		"矿场":
			for j in 6:part(p+Vector3(cos(j),.45,sin(j)),Vector3(2,2+cos(j),2),"777066","stone")
		"农田":
			for j in 10:part(p+Vector3(j*.42-2,.17,0),Vector3(.33,.33,4),"d5ad51")
		"烽火台":
			part(p+Vector3.UP*2,Vector3(1.53,4,1.53),"736653")
			house(p+Vector3.UP*4,.61,1,"wei")
		_:
			house(p,.8,1,"wei")
			if t=="兵营" or t=="营寨":house(p+Vector3(2,0,2),.55,1,"wei")
func build(s):
	sim=s
	if OS.has_feature("windows") and not OS.has_feature("editor"):
		external_catalog(OS.get_executable_path().get_base_dir().path_join("cities"))
	add_child(towns)
	add_child(moving)
	land()
	for i in sim.cells.size():
		var key=chunk(sim.point(i))
		if not zones.has(key):zones[key]=[]
		zones[key].append(i)
	add_child(sun)
	sun.rotation_degrees=Vector3(-54,-38,0)
	sun.light_color=Color("ffe5bb")
	sun.shadow_enabled=true
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.5
	sun.directional_shadow_max_distance=123
	var we=WorldEnvironment.new()
	we.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b9ced5")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9ebff")
	env.ambient_light_energy=.68
	env.fog_enabled=true
	env.fog_light_color=Color("c1d6df")
	env.fog_density=.0021
	add_child(we)
	add_child(life)
	life.start(self)
func sea_point(a):
	var pos=a.pos
	if ground(pos)<0:return pos
	var nearest=pos
	var best=INF
	for p in a.get("outbound",[]):
		if sim.cells[p]!="~":continue
		var q=sim.point(p)
		if pos.distance_squared_to(q)<best:
			best=pos.distance_squared_to(q)
			nearest=q
	return nearest
func update(t,eye):
	stream()
	for id in landmarks.keys():
		var nodes=landmarks[id]
		if not is_instance_valid(nodes[0]):
			landmarks.erase(id)
			continue
		if nodes[2]!=null:
			nodes[1].visible=eye.distance_to(nodes[0].global_position)<catalog[id].get("distance",52)
			nodes[2].visible=not nodes[1].visible
	var light=sin((sim.state.day+sim.state.clock/sim.cfg.initial.daySeconds)*.785+1.2)
	life.step(t)
	sun.light_color=Color("9caede").lerp(Color("ffefd1"),(light+1)*.5)
	sun.light_energy=.33+light*.235
	sun.rotation_degrees.x=-39-light*18
	env.ambient_light_energy=.32+light*.055
	env.fog_density=(.005 if sim.state.weather=="雾" else .0017)*minf(1,70/maxf(eye.y,1))
	for uid in mounts.keys():
		if not sim.armies.has(uid) or mounts[uid].get_meta("group")!=sim.armies[uid].names:
			mounts[uid].free()
			mounts.erase(uid)
	for uid in vessels.keys():
		if not sim.armies.has(uid) or sim.armies[uid].port<0:
			vessels[uid].free()
			vessels.erase(uid)
	for a in sim.armies.values():
		if a.port>=0:
			if not vessels.has(a.id):
				var ship=life.ships[0].duplicate()
				moving.add_child(ship)
				vessels[a.id]=ship
				ship.scale=Vector3.ONE*1.42
			vessels[a.id].position=Vector3(sea_point(a).x,.32,sea_point(a).y)
			vessels[a.id].rotation.y=atan2(a.dir.x,a.dir.y)
		if not mounts.has(a.id):
			var root=Node3D.new()
			moving.add_child(root)
			root.set_meta("group",a.names.duplicate())
			mounts[a.id]=root
			for j in a.names.size():
				var m=preload("res://game/mount.gd").new()
				root.add_child(m)
				m.build(a.names[j],a.side,j==0)
				m.position=Vector3([0,-1.94,1.94][j],0,0 if j==0 else -1.47)
		var node=mounts[a.id]
		node.position=at(get_parent().location(a))
		node.scale=Vector3.ONE*clampf(get_parent().distance/51,1,2.05)
		node.rotation.y=atan2(a.dir.x,a.dir.y)
		node.visible=a.port<0 and not sim.stationed(a) and eye.distance_to(node.position)<cam_limit()
		if node.visible:
			for mount in node.get_children():
				var p=mount.global_position
				mount.position.y=ground(Vector2(p.x,p.z))-node.position.y
				var turn=get_parent().turns
				var running=(not turn.active or turn.finishing) and sim.moving(a) if a.side==sim.player else turn.active and not turn.finishing and not a.path.is_empty()
				mount.animate(t,running and not sim.event and not get_parent().panel)

func cam_limit():return maxf(480.,get_parent().distance*2.35)
