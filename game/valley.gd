extends Node3D
var sim
const Insignia=preload("res://game/shared/insignia.gd")
var observer=""
var display_revision=-1
var light_mode=false
var materials={}
func dye(side):
	return Insignia.color(side,sim.player).to_html(false)

func refresh_display():
	observer=sim.player
	display_revision=Insignia.revision
	light_mode=style_pack.mode==4 and Insignia.economy
	for unit in mounts.values():unit.free()
	mounts.clear()
	restyle(style_pack)

var ground_paint
var ground_node
var classic_ground
const Landing=preload("res://game/landing.gd")
var landings={}
var approaches={}
func dock_point(i):
	var tip=landings[i].tip
	return Vector3(tip.x,2.9,tip.y)
var river_paint
var style_pack
func restyle(pack):
	if style_pack and (style_pack.mode==4)!=(pack.mode==4):
		for unit in mounts.values():unit.free()
		mounts.clear()
	style_pack=pack
	light_mode=pack.mode==4 and Insignia.economy
	materials.clear()
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if light_mode else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits=pack.mode==4 and not light_mode
	sun.directional_shadow_max_distance=112.
	river_paint.set_shader_parameter("simple",light_mode)
	sun.shadow_normal_bias=.23 if pack.mode==4 else .34
	life.haze.albedo_color=Color(1,.9,.68,.25) if pack.mode==4 else Color(1,.95,.84,.14)
	env.background_color=Color(pack.sky)
	env.ambient_light_color=Color(pack.air)
	env.fog_light_color=Color(pack.fog)
	ground_paint=classic_ground
	if pack.mode==4:
		ground_paint=ShaderMaterial.new()
		ground_paint.shader=preload("res://game/themes/hero_land.gdshader")
		ground_paint.set_shader_parameter("atlas",load("res://art/hero_atlas.webp"))
		ground_paint.set_shader_parameter("paths",load("res://art/hero_paths.png"))
		ground_paint.set_shader_parameter("detail_map",classic_ground.get_shader_parameter("detail_map"))
	ground_node.material_override=ground_paint
	for mat in [classic_ground,river_paint]:mat.set_shader_parameter("style_id",int(pack.mode))
	for node in active.values():node.free()
	active.clear()
	local_lod.clear()
	landmarks.clear()
	architecture.clear()
	crowns.clear()
	rev=-1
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
	# Match the two triangles in land(), including the diagonal on cliffs.
	var u=v.x-x
	var z=v.y-y
	if u+z<=1.:
		return height[a]*(1.-u-z)+height[a+1]*u+height[a+648]*z
	return height[a+649]*(u+z-1.)+height[a+1]*(1.-z)+height[a+648]*(1.-u)

# Trim only peaks intruding into the staging areas and legal land corridors.
# Read the unmodified endpoint heights first so the result is order-independent.
func clear_passes():
	var anchors={}
	var lanes=[]
	for i in sim.graph.weights:anchors[i]=logical_at(sim.point(i))
	for i in anchors:
		var a=anchors[i]
		if i in sim.cities:
			for sign_x in [-1,1]:
				var base=a+Vector3(sign_x*9,0,0)
				var exit=base+Vector3.BACK*5
				lanes.append([exit,base+Vector3.FORWARD*5,4.2])
				lanes.append([a,exit,4.2])
				# location() eases the city offset out over the first 13 units.
				for j in sim.links[i]:
					if j not in anchors:continue
					var end=a.lerp(anchors[j],13./18.)
					if exit.distance_squared_to(end)>.001:
						lanes.append([exit,end,3.2])
	for lane in lanes:clear_strip(lane[0],lane[1],lane[2])
	lanes.clear()
	# City aprons can lower the endpoint of a neighbouring road.
	for i in anchors:anchors[i]=logical_at(sim.point(i))
	for i in anchors:
		var a=anchors[i]
		for j in sim.links[i]:
			if j<=i or j not in anchors:continue
			var b=anchors[j]
			var path=Vector2(b.x-a.x,b.z-a.z)
			var side=path.orthogonal().normalized()*2.8
			# Leave rolling ground alone unless a steep shoulder enters the lane.
			for n in range(19):
				var f=n/18.
				var q=Vector2(a.x,a.z)+path*f
				var limit=lerpf(a.y,b.y,f)+2.0
				if ground(q)>maxf(a.y,b.y)+.5 or (n%3==0 and (ground(q+side)>limit or ground(q-side)>limit)):
					lanes.append([a,b,3.2])
					break
	for lane in lanes:clear_strip(lane[0],lane[1],lane[2])

func clear_strip(a,b,radius):
	var start=Vector2(a.x,a.z)
	var end=Vector2(b.x,b.z)
	var axis=end-start
	var inv=1./axis.length_squared()
	var margin=Vector2.ONE*(radius+4.)
	var lo=((start.min(end)-margin)/2.25).floor()+Vector2(6,6)
	var hi=((start.max(end)+margin)/2.25).ceil()+Vector2(6,6)
	for y in range(maxi(0,int(lo.y)),mini(352,int(hi.y)+1)):
		for x in range(maxi(0,int(lo.x)),mini(648,int(hi.x)+1)):
			var k=y*648+x
			if height[k]<=minf(a.y,b.y)+.24:continue
			var delta=Vector2(x-6,y-6)*2.25-start
			var f=clampf(delta.dot(axis)*inv,0.,1.)
			var d=(delta-axis*f).length()
			var ceiling=lerpf(a.y,b.y,f)+.24
			if height[k]>ceiling and d<radius+4.:
				height[k]=lerpf(ceiling,height[k],smoothstep(radius,radius+4.,d))

# Keep the formation close together on a steep shoulder. A local Y offset
# would be multiplied again by the camera-dependent scale of the parent.
func seat_mount(node,mount):
	var j=mount.get_index()
	if j==0:
		mount.position=Vector3.ZERO
		return
	var offset=node.global_basis*Vector3(-1.94 if j==1 else 1.94,0,-1.47)
	var origin=node.global_position
	var span=offset.length()
	var dir=offset/span
	var length=span
	var foot=at(logical_map(Vector2(origin.x+offset.x,origin.z+offset.z)))
	while absf(foot.y-origin.y)>.8 and length>.25:
		length=maxf(0.,length-.25)
		foot=at(logical_map(Vector2(origin.x+dir.x*length,origin.z+dir.z*length)))
	mount.global_position=foot

# Logical hexes remain stable for saves, movement costs, and the atlas.
# Bend the texture, terrain and every object together, without stretching models.
const NORTH=247.5
const SOUTH=405.
const BASE=1.18
const EXTRA=.38
var bends=PackedVector2Array()
func shape_map():
	bends.resize(648*352)
	for j in 352:
		var z=(j-6)*2.25
		for i in 648:
			var x=(i-6)*2.25
			var sway=2.25*sin(z*.086+x*.019)+.74*sin(z*.197-x*.041)+3.2*sin(z*.036-x*.012)
			var drift=2.48*sin(x*.081-z*.024)+.83*sin(x*.191+z*.032)+3.4*sin(x*.033+z*.013)
			bends[j*648+i]=Vector2(sway,drift)

func bend(p):
	var q=(p/2.25+Vector2(6,6)).clamp(Vector2.ZERO,Vector2(647,351))
	var x=mini(int(q.x),646)
	var z=mini(int(q.y),350)
	var k=x+648*z
	var u=q.x-x
	var v=q.y-z
	if u+v<=1.:return bends[k]*(1.-u-v)+bends[k+1]*u+bends[k+648]*v
	return bends[k+649]*(u+v-1.)+bends[k+1]*(1.-v)+bends[k+648]*(1.-u)

func stretched(z):
	return z*BASE+clampf(z-NORTH,0.,SOUTH-NORTH)*EXTRA
func project_map(p):
	return Vector2(p.x,stretched(p.y))+bend(p)
func logical_map(q):
	var p=q
	# Invert the same two ground triangles used by the renderer.
	for n in 12:
		var v=q-bend(p)
		var z=v.y/BASE-clampf(v.y-NORTH*BASE,0.,(SOUTH-NORTH)*(BASE+EXTRA))*EXTRA/((BASE+EXTRA)*BASE)
		var next=Vector2(v.x,z)
		if p.distance_squared_to(next)<.0000001:return next
		p=next
	return p
func at(p):
	var q=project_map(p)
	return Vector3(q.x,ground(p),q.y)
func logical_at(p):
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
			var warped=Vector2(p.x,stretched(p.y))+bends[k]
			vertices.push_back(Vector3(warped.x,height[k],warped.y))
			uvs.push_back(Vector2(i/648.,j/352.))
			if i<647 and j<351:indices.append_array([k,k+1,k+648,k+1,k+649,k+648])
	for j in 352:
		for i in 648:
			var k=j*648+i
			var east=vertices[k+int(i<647)]-vertices[k-int(i>0)]
			var south=vertices[k+648*int(j<351)]-vertices[k-648*int(j>0)]
			normals.push_back(south.cross(east).normalized())
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	var mat=ShaderMaterial.new()
	mat.shader=load("res://game/earth.gdshader")
	mat.set_shader_parameter("ground_map",load("res://art/basin.jpg"))
	var detail=Image.create(256,256,false,Image.FORMAT_RGB8)
	var noise=FastNoiseLite.new()
	noise.frequency=.037
	noise.fractal_octaves=5
	var cloud=noise.get_seamless_image(256,256,false,false,.2)
	for j in 256:
		for i in 256:
			detail.set_pixel(i,j,Color(cloud.get_pixel(i,j).r,cloud.get_pixel(j,255-i).r,cloud.get_pixel((i+96)%256,(j+71)%256).r))
	detail.generate_mipmaps()
	var noise_tex=ImageTexture.create_from_image(detail)
	mat.set_shader_parameter("detail_map",noise_tex)
	ground_paint=mat
	classic_ground=mat
	ground_node=node
	node.material_override=mat
	add_child(node)
	var water=MeshInstance3D.new()
	# Share the shoreline triangulation and UVs. The water vertex shader flattens it.
	water.mesh=mesh
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ShaderMaterial.new()
	m.shader=load("res://game/water.gdshader")
	var depth=PackedByteArray()
	for h in height:depth.append(clampi(roundi(h*63.75+127.5),0,255))
	m.set_shader_parameter("bottom",ImageTexture.create_from_image(Image.create_from_data(648,352,false,Image.FORMAT_R8,depth)))
	m.set_shader_parameter("detail_map",noise_tex)
	river_paint=m
	water.material_override=m
	add_child(water)
func part(p,size,col,kind="box",rot=0.0):
	var key=[col,kind]
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(Basis(Vector3.UP,rot).scaled_local(size),p))
var crowns={}
var canopy=preload("res://game/themes/canopy.gd").new()
func flush(parent):
	for k in batches:
		var mesh
		if k[1] in ["grain","reed","flowers","tuft","scree","palm"]:
			if not crowns.has(k[1]):crowns[k[1]]=preload("res://game/themes/field_detail.gd").new().make(k[1])
			mesh=crowns[k[1]]
		elif k[1]=="box":mesh=BoxMesh.new()
		elif k[1] in ["pine","leaf"]:
			if not crowns.has(k[1]):
				if style_pack.mode==4:crowns[k[1]]=preload("res://game/themes/hero_crown.gd").new().make(k[1]=="pine")
				else:crowns[k[1]]=preload("res://game/grove.gd").new().make(k[1]=="pine",int(style_pack.mode))
			mesh=crowns[k[1]]
		elif k[1]=="stone" and style_pack.mode==4:
			if not crowns.has("crag"):crowns.crag=preload("res://game/grove.gd").new().crag()
			mesh=crowns.crag
		elif k[1]=="stone":
			mesh=SphereMesh.new()
			mesh.radial_segments=11
			mesh.rings=6
			mesh.height=1
		else:
			mesh=CylinderMesh.new()
			mesh.height=1
			mesh.top_radius=.42
			mesh.radial_segments=8
		var mat
		if materials.has(k):mat=materials[k]
		elif k[1] in ["grain","reed","flowers","tuft","scree","palm"]:mat=mesh.surface_get_material(0)
		elif k[1] in ["pine","leaf"]:
			mat=ShaderMaterial.new()
			if style_pack.mode==4:
				mat.shader=preload("res://game/themes/hero_leaf.gdshader")
				mat.set_shader_parameter("sprays",load("res://art/hero_boughs.webp"))
				mat.set_shader_parameter("tint",Color(k[0])*Color(style_pack.leaves))
			else:
				mat.shader=load("res://game/wind.gdshader")
				mat.set_shader_parameter("tint",Color(k[0])*Color(style_pack.leaves))
		elif style_pack.mode==4 and k[1]=="stone":
			mat=ShaderMaterial.new()
			mat.shader=preload("res://game/themes/hero_rock.gdshader")
			mat.set_shader_parameter("atlas",load("res://art/hero_atlas.webp"))
		else:
			mat=StandardMaterial3D.new()
			mat.albedo_color=Color(k[0])
		materials[k]=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=batches[k].size()
		for j in mm.instance_count:mm.set_instance_transform(j,batches[k][j])
		var mi=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.material_override=mat
		if style_pack.mode==4:
			if parent.get_meta("far",false) or k[1] in ["grain","reed","flowers","tuft","scree"] or light_mode:
				mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k[1] in ["tuft","scree"]:mi.visibility_range_end=112.
			if k[1] in ["reed","flowers"]:mi.visibility_range_end=105. if light_mode else 155.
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
	standard(group,c,place(c.p)+Vector3.UP*8.6)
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
			if i in sim.cities and not mount_city(group,sim.cities[i]):build_city(sim.cities[i],group)
			if i in landings:
				var landing=landings[i]
				var pier=MeshInstance3D.new()
				pier.mesh=landing.mesh
				pier.name="Landing_"+str(i)
				pier.position=Vector3(landing.base.x,0,landing.base.y)
				pier.rotation.y=atan2(landing.axis.x,landing.axis.y)
				group.add_child(pier)
			if i in sim.state.buildings:facility(place(i),sim.state.buildings[i])
		forests(key,group,span>2)
func staging_area(b):
	# A formation deployed at a city stands nine units to either side.
	var tile=chunk(b)
	if tile in approaches:
		var loc=project_map(b)
		for site in approaches[tile]:
			if Geometry2D.get_closest_point_to_segment(loc,site.base,site.tip).distance_squared_to(loc)<12.25:return true
	for x in range(tile.x-1,tile.x+2):
		for z in range(tile.y-1,tile.y+2):
			for p in muster.get(Vector2i(x,z),[]):
				var d=(b-p).abs()
				if d.x<13.8 and d.y<9.5:return true
	return false
var muster={}
func climate_at(b):
	var x=b.x+sin(b.y*.037)*15.
	var z=b.y+sin(b.x*.031)*14.
	if x>1060. and z<133.:return "snow"
	if x<508. and z<257. and (x<350. or z>116.):return "gobi"
	if x<970. and z<123.:return "steppe"
	if x>560. and z>530.:return "palm"
	if x>700. and z<320.:return "plain"
	return "green"

func forests(key,group,far_zone):
	if muster.is_empty():
		for i in sim.cities:
			var p=sim.point(i)
			var k=chunk(p)
			if not muster.has(k):muster[k]=[]
			muster[k].append(p)
	if style_pack.mode==4:canopy.attach(self,key,group,not far_zone and not light_mode)
	rng.seed=319+key.x+key.y*100
	for i in zones[key]:
		var t=sim.cells[i]
		if t=="~":continue
		var a=sim.point(i)
		if t=="t" and not far_zone and style_pack.mode==4:
			var field=a+Vector2(-4.4,4.9)
			var clear_plot=not staging_area(field) and ground(field)>.1
			for other in sim.links[i]:
				if sim.roads.has(sim.edge(i,other)) and Geometry2D.get_closest_point_to_segment(field,a,sim.point(other)).distance_to(field)<3.8:clear_plot=false
			if clear_plot:
				part(at(field),Vector3.ONE,"crop","grain",.07*sin(i))
		elif t=="t" and not far_zone:
			for j in 11:
				var loc=a+Vector2(-6+j*.57,4.2)
				part(at(loc)+Vector3.UP*.13,Vector3(.46,.23,4.6),"c69c41" if j%3 else "9c8a39")
		var count=41 if t in ["F","f"] else 15 if t=="m" else 6
		if style_pack.mode==4:
			if t in ["F","f"]:count=19
			if light_mode:count=ceili(count*.59)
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
			if road or staging_area(b):continue
			var f=rng.randf_range(.65,1.35)
			var climate=climate_at(b) if style_pack.mode==4 else ""
			if climate=="gobi" and p.y>.56 and p.y<6.:
				if not far_zone and j%3==0:part(p,Vector3(1.7,.82,1.28)*f,"947342","stone",j)
				if j%11!=1:continue
			if climate in ["steppe","plain"] and p.y<3. and t not in ["F","f"] and j%3!=1:
				if not far_zone and not light_mode:part(p,Vector3.ONE*f,"grass","tuft",j)
				continue
			if climate=="palm" and p.y<4.5 and j%3!=0:
				part(p,Vector3.ONE*f,"coconut","palm",j*2.4)
				continue
			if far_zone and climate=="snow":
				part(p+Vector3.UP*1.94*f,Vector3(2.3,3.6,2.3)*f,"28513c","pine",j)
				continue
			if far_zone:
				part(p+Vector3.UP*1.6*f,Vector3(2.4,3.8,2.4)*f,"305b34","leaf")
				continue
			if style_pack.mode==4:
				# Cosmetic undergrowth uses the existing road, city and deployment exclusions.
				# No RNG calls here: the established tree placements must remain stable.
				if not light_mode and climate not in ["snow","gobi"]:
					if p.y<.56 or p.y>4.2:
						if j%3==0:part(p,Vector3.ONE*f,"grit","scree",j*.76)
					elif not (t=="t" and b.x<a.x and b.y>a.y):
						if j%2==0:part(p,Vector3.ONE*f,"grass","tuft",j*1.71)
				if p.y<.56:
					part(p,Vector3.ONE*f,"rush","reed",j)
					continue
				if t=="t" and b.x<a.x and b.y>a.y:continue
				if p.y<4.2 and j%5==2 and climate not in ["snow","gobi"]:
					part(p,Vector3.ONE*f,"bloom","flowers",j)
					if j%2==0:part(p+Vector3.UP*.35,Vector3(1.7,.98,1.52)*f,"60843b","leaf",j)
					continue
			var wooded=climate in ["green","palm","plain"] and p.y>4. and j%4!=0
			if (p.y>8 and not wooded) or j%13==0:
				part(p,(Vector3(1.63,.86,1.38) if style_pack.mode==4 and p.y<8 else Vector3(3.8,3.74,3.35) if style_pack.mode==4 else Vector3(2.7,1.33,2.1))*f,["888371","756b59","a39a80"][j%3],"stone",j)
				continue
			var pine=p.y>4.5 or (a.y<300 and j%4!=0) or j%5==1
			if climate=="snow":pine=true
			elif wooded:pine=j%3==1
			elif climate=="palm":pine=false
			part(p+Vector3.UP*.68*f,Vector3(.18,1.76,.18)*f,"59422d","trunk")
			if style_pack.mode==4 and j%4==0 and climate not in ["snow","gobi"]:
				part(p+Vector3(.86,.33,.61),Vector3(1.46,1.18,1.34)*f,"83aa39","leaf",j)
			if style_pack.mode==4:f*=1.18
			if pine:
				part(p+Vector3.UP*2.03*f,Vector3(2.28,3.55,2.28)*f,["28513c","345e48","38564a"][j%3],"pine",j)
			else:
				part(p+Vector3.UP*1.92*f,Vector3(2.9,2.62,2.88)*f,["557c36","8d9638","60843b","456e40","356644","bb7432" if i%7==0 else "809442"][(i+j)%6],"leaf",j)
	flush(group)
func house(p,s,stories,side):
	var tint=sim.map.strategy.factions.get(side,dye(side))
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
var architecture={}
var local_lod={}
func facing(c):
	if c.type=="gate":
		if c.id in ["tg","hl","sg"]:return PI*.5
		if c.id=="yg":return -atan2(18.,stretched(sim.point(c.p).y+sim.DZ)-stretched(sim.point(c.p).y-sim.DZ))
		return 0.
	var origin=sim.point(c.p)
	var best=INF
	var bearing=0.
	if c.type=="port":
		var axis=landings[c.p].axis
		bearing=atan2(axis.x,axis.y)
	else:
		for i in sim.links[c.p]:
			if not sim.roads.has(sim.edge(i,c.p)):continue
			var d=project_map(origin.lerp(sim.point(i),.32))-project_map(origin)
			var yaw=atan2(d.x,d.y)
			if absf(yaw)<best:best=absf(yaw);bearing=yaw
	return bearing
func catalog_capital(id):
	for side in sim.cfg.starts:
		if id==sim.cfg.starts[side].capital:return true
	return false
func standard(parent,c,p):
	var banner=MeshInstance3D.new()
	var flag_key="hero_flag_"+c.side
	if not architecture.has(flag_key):architecture[flag_key]=preload("res://game/themes/hero_town.gd").new().standard(c.side,dye(c.side))
	banner.mesh=architecture[flag_key]
	banner.position=p
	parent.add_child(banner)

# Axis of travel is local +Z. Tie the parapets into the actual projected slope.
func pass_wings(c,pivot):
	for flank in [-1,1]:
		var radius=7.1
		var top=pivot.position.y+2.25
		while radius<18.:
			var p=pivot.position+pivot.basis.x*(flank*radius)
			var y=ground(logical_map(Vector2(p.x,p.z)))
			if y<-.48 or y>top+.55:break
			top=clampf(y+2.05,top-.24,top+.38)
			var low=minf(y-1.6,pivot.position.y-1.)
			p.y=(low+top)*.5
			part(p,Vector3(1.34,top-low,1.43),"827a69","box",pivot.rotation.y)
			p.y=top
			part(p,Vector3(1.3,.19,1.62),"b4aa91","box",pivot.rotation.y)
			for edge in [-.56,.56]:
				part(p+pivot.basis.z*edge+Vector3.UP*.29,Vector3(.68,.48,.42),"a49b88","box",pivot.rotation.y)
			radius+=1.18

const SHOWCASES=["n7","n8","cd"]
func showcase(id):
	var key="blender_"+id
	if architecture.has(key):return architecture[key]
	var path="res://data/city_"+id+".bin"
	if not FileAccess.file_exists(path):return null
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes(path),"",state)!=OK:return null
	var scene=doc.generate_scene(state)
	if scene==null:return null
	var node=scene if scene is MeshInstance3D else scene.find_child("*",true,false)
	var mesh=node.mesh if node is MeshInstance3D else null
	scene.free()
	# A missing or unreadable palette must fall back to the themed city.
	if mesh==null or mesh.get_surface_count()!=1:return null
	var mat=mesh.surface_get_material(0)
	if not mat is StandardMaterial3D or mat.albedo_texture==null:return null
	if not (mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV):return null
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.vertex_color_use_as_albedo=false
	architecture[key]=mesh
	return mesh

func build_city(c,parent):
	var style=1 if sim.point(c.p).y>360 else 2 if sim.point(c.p).x<480 else 0
	var pivot=Node3D.new()
	parent.add_child(pivot)
	pivot.position=place(c.p)
	pivot.rotation.y=facing(c)
	var models=[pivot]
	var hero=style_pack.mode==4
	var capital=catalog_capital(c.id)
	var region=c.id if capital else ["north","water","west"][style]
	var flag_at=Vector3(-3.42,5.35,-2.66) if c.type=="port" else Vector3(-5.65,7.12,0.) if c.type=="gate" else Vector3(0,8.6 if capital else 7.12 if c.level>=3 else 5.86,-.32*(3.45+.53*c.level))
	if c.type=="gate":pass_wings(c,pivot)
	var sample=showcase(c.id) if hero and c.id in SHOWCASES else null
	if sample!=null:
		flag_at=Vector3(0,sample.get_aabb().end.y-.12,-1.47)
	standard(pivot,c,flag_at)
	for near in [true,false]:
		var key=[c.type,c.level,c.side,near,capital,region] if hero else [c.type,c.level,style,near]
		if near and sample!=null:key="blender_"+c.id
		if not architecture.has(key):
			if hero:architecture[key]=preload("res://game/themes/hero_town.gd").new().landmark(c.type,c.level,c.side,near,capital,region,dye(c.side))
			else:architecture[key]=preload("res://game/citadel.gd").new().make(c.type,c.level,style,near,int(style_pack.mode))
		var node=MeshInstance3D.new()
		node.mesh=architecture[key]
		pivot.add_child(node)
		models.append(node)
	local_lod[c.id]=models
	var r=3.45+.53*c.level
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
	shape_map()
	clear_passes()
	for i in sim.river.docks:
		landings[i]=Landing.locate(self,i)
		Landing.grade(self,i,landings[i])
		var key=chunk(sim.point(i))
		for x in range(key.x-1,key.x+2):
			for y in range(key.y-1,key.y+2):
				var tile=Vector2i(x,y)
				if not approaches.has(tile):approaches[tile]=[]
				approaches[tile].append(landings[i])
	for i in landings:
		landings[i].mesh=Landing.new().build(self,i,landings[i])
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
	sun.directional_shadow_max_distance=112
	sun.shadow_normal_bias=.34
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
	if observer!=sim.player or display_revision!=Insignia.revision:refresh_display()
	stream()
	for id in local_lod.keys():
		var pair=local_lod[id]
		if not is_instance_valid(pair[0]):
			local_lod.erase(id)
			continue
		pair[1].visible=eye.distance_to(pair[0].global_position)<72.
		pair[2].visible=not pair[1].visible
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
	sun.light_color=Color("9caede").lerp(Color("ffefd1"),(light+1)*.5)*Color(style_pack.sun)
	sun.light_energy=(.94+light*.24) if style_pack.mode==4 else .65+light*.29
	sun.rotation_degrees.x=-39-light*18
	if style_pack.mode==4:
		var daylight=(light+1.)*.5
		sun.rotation_degrees.x=-36.-light*10.
		sun.rotation_degrees.y=-46.+light*13.
		river_paint.set_shader_parameter("hero_day",daylight)
		sun.directional_shadow_max_distance=clampf(get_parent().distance*1.65,46.,88. if light_mode else 168.)
		env.ambient_light_color=Color(style_pack.air)*Color("8faae2").lerp(Color("d6e5fa"),daylight)
		env.fog_light_color=Color(style_pack.fog).lerp(Color("dd945a"),.24*(1.-absf(light)))
	else:sun.rotation_degrees.y=-38.
	env.ambient_light_energy=(.47+light*.055)*style_pack.ambient
	env.fog_density=(.004 if sim.state.weather=="雾" else .0011)*style_pack.mist*minf(1,70/maxf(eye.y,1))
	for uid in mounts.keys():
		if not sim.armies.has(uid) or mounts[uid].get_meta("group")!=sim.armies[uid].names or mounts[uid].get_meta("side")!=sim.armies[uid].side:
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
			var boat=project_map(sea_point(a))
			vessels[a.id].position=Vector3(boat.x,.32,boat.y)
			vessels[a.id].rotation.y=atan2(a.dir.x,a.dir.y)
		if not mounts.has(a.id):
			var root=Node3D.new()
			moving.add_child(root)
			root.set_meta("group",a.names.duplicate())
			root.set_meta("side",a.side)
			mounts[a.id]=root
			for j in a.names.size():
				var m=preload("res://game/mount.gd").new()
				root.add_child(m)
				m.build(a.names[j],a.side,j==0,style_pack.mode==4,dye(a.side))
		var node=mounts[a.id]
		node.position=at(get_parent().location(a))
		node.scale=(Vector3(1.19,1.09,1.14) if style_pack.mode==4 else Vector3.ONE)*clampf(get_parent().distance/51,1,2.05)
		var heading=project_map(a.pos+a.dir)-project_map(a.pos-a.dir)
		node.rotation.y=atan2(heading.x,heading.y)
		node.visible=a.port<0 and not sim.stationed(a) and eye.distance_to(node.position)<cam_limit()
		if node.visible:
			for mount in node.get_children():
				seat_mount(node,mount)
				var turn=get_parent().turns
				var running=(not turn.active or turn.finishing) and sim.moving(a) if a.side==sim.player else turn.active and not turn.finishing and not a.path.is_empty()
				mount.animate(t,running and not sim.event and not get_parent().panel)

func cam_limit():return maxf(480.,get_parent().distance*2.35)
