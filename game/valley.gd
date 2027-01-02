extends Node3D
const Gallery=preload("res://game/themes/gallery_assets.gd")
const MediumMount=preload("res://game/themes/medium_mount.gd")
const Profile=preload("res://game/shared/profile.gd")
var sim
var freight_view=preload("res://game/freight_view.gd").new()
const Insignia=preload("res://game/shared/insignia.gd")
var fog_map=preload("res://game/fog_map.gd").new()
var site_nodes={}
var observer=""
var display_revision=-1
var light_mode=false
var materials={}
func dye(side):
	return Insignia.color(side,sim.player).to_html(false)

func refresh_display():
	observer=sim.player
	display_revision=Insignia.revision
	light_mode=renderer.detailed and (Profile.lite or Insignia.economy)
	for unit in mounts.values():unit.free()
	mounts.clear()
	restyle(style_pack)

var geography=preload("res://game/themes/geography.gd").new()
var ground_paint
var ground_node
var classic_ground
const Landing=preload("res://game/landing.gd")
var landings={}
var approaches={}
func dock_point(i):
	var tip=landings[i].tip
	return Vector3(tip.x,landings[i].level+2.9,tip.y)
var river_paint
var renderer=preload("res://game/themes/standard_renderer.gd").new()
var style_pack
func restyle(pack):
	var next=preload("res://game/themes/registry.gd").renderer(pack)
	if style_pack and renderer.get_script()!=next.get_script():
		for unit in mounts.values():unit.free()
		mounts.clear()
	renderer=next
	style_pack=pack
	light_mode=renderer.detailed and (Profile.lite or Insignia.economy)
	materials.clear()
	renderer.setup(self,pack)
	sun.shadow_opacity=.78 if pack.renderer=="jade" else 1.
	geography.apply(self)
	geography.material.set_shader_parameter("jade_valley",pack.renderer=="jade")
	river_paint.set_shader_parameter("jade",pack.get("renderer","")=="jade")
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
# Local height controls coastlines and habitat. Apply regional elevation
# after grading, so structures and water share the exact same triangles.
var elevation=PackedFloat32Array()
var local_height=PackedFloat32Array()
var max_elevation=0.

func raise_terrain():
	var raw=FileAccess.get_file_as_bytes("res://data/relief.bin")
	assert(raw.size()==height.size()*2)
	local_height=height.duplicate()
	elevation.resize(height.size())
	for i in height.size():
		elevation[i]=raw.decode_half(i*2)
		height[i]+=elevation[i]
		max_elevation=maxf(max_elevation,height[i])
	# The river grazes the walls here. Retain the navigable channel but
	# support both outer corners at the height of the courtyard.
	for id in ["n6","ls"]:
		var center=sim.point(sim.by_id[id])
		var base=(center/2.25).round()
		var floor_y=ground(center)
		for j in range(-3,4):
			for i in range(-4,5):
				var v=base+Vector2(i,j)
				var k=int(v.y+6)*648+int(v.x+6)
				height[k]=floor_y
				local_height[k]=height[k]-elevation[k]
	# A broad range can introduce a new crest on a previously clear road.
	# Cut the saddle only where it rises above both ends.
	var seats={}
	for p in sim.graph.weights:seats[p]=logical_at(sim.point(p))
	for i in seats:
		var a=seats[i]
		var point_a=Vector2(a.x,a.z)
		for j in sim.links[i]:
			if j<=i or j not in seats:continue
			var b=seats[j]
			var limit=maxf(a.y,b.y)+.5
			for n in range(1,18):
				if ground(point_a.lerp(Vector2(b.x,b.z),n/18.))>limit:
					clear_strip(a,b,3.2)
					break

func level(p):
	return 0. if elevation.is_empty() else sample_grid(p,elevation)
func relief(p):
	return sample_grid(p,height if local_height.is_empty() else local_height)
func ground(p):
	return sample_grid(p,height)
func surface(p):
	return maxf(ground(p),level(p)-.05)
func sample_grid(p,grid):
	var v=(p*(48.0/18)+Vector2(36,36))/6
	v=v.clamp(Vector2.ZERO,Vector2(647,351))
	var x=clampi(int(v.x),0,646)
	var y=clampi(int(v.y),0,350)
	var a=x+y*648
	# Match the two triangles in land(), including the diagonal on cliffs.
	var u=v.x-x
	var z=v.y-y
	if u+z<=1.:
		return grid[a]*(1.-u-z)+grid[a+1]*u+grid[a+648]*z
	return grid[a+649]*(u+z-1.)+grid[a+1]*(1.-z)+grid[a+648]*(1.-u)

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
				var cut=lerpf(ceiling,height[k],smoothstep(radius,radius+4.,d))
				if not elevation.is_empty():
					# Don't move the wetted bed. A dry cut changes the local
					# datum only if its bottom would otherwise reveal water.
					if local_height[k]<.08:continue
					elevation[k]=minf(elevation[k],cut-.08)
					local_height[k]=cut-elevation[k]
				height[k]=cut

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
	var contours=PackedVector2Array()
	var indices=PackedInt32Array()
	var normals=PackedVector3Array()
	for j in 352:
		for i in 648:
			var k=j*648+i
			var p=(Vector2(i,j)*6-Vector2(36,36))*.375
			var warped=Vector2(p.x,stretched(p.y))+bends[k]
			vertices.push_back(Vector3(warped.x,height[k],warped.y))
			uvs.push_back(Vector2(i/648.,j/352.))
			contours.push_back(Vector2(elevation[k],local_height[k]))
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
	arrays[Mesh.ARRAY_TEX_UV2]=contours
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	var mat=ShaderMaterial.new()
	mat.shader=load("res://game/earth.gdshader")
	if not Profile.lite:mat.set_shader_parameter("ground_map",load("res://art/basin.jpg"))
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
	mat.set_shader_parameter("ground_types",sim.Terrain.texture(sim))
	ground_paint=mat
	classic_ground=mat
	ground_node=node
	node.material_override=mat
	add_child(node)
	var water=MeshInstance3D.new()
	# Share the shoreline triangulation and UVs. UV2 carries river stage and signed bank height.
	water.mesh=mesh
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ShaderMaterial.new()
	m.shader=load("res://game/water.gdshader")
	var depth=PackedByteArray()
	for h in local_height:depth.append(clampi(roundi(h*63.75+127.5),0,255))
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
func flush(parent):renderer.flush(self,parent)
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
	if cfg.model.begins_with("res://"):return false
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
const Shoal=preload("res://game/themes/shoal.gd")
var shoals={}
var produce=preload("res://game/themes/produce.gd").new()
func stream():
	if get_parent().before_map:return
	var center=chunk(get_parent().smooth)
	var radius=clampi(ceili(get_parent().distance*1.35/CHUNK),2,5)
	# Population changes can cross a tier without a map revision.
	for pair in local_lod.values():
		var pivot=pair[0]
		if not is_instance_valid(pivot):continue
		var plot=pivot.get_meta("plot")
		var c=sim.cities.get(plot)
		if c==null or c.side!=pivot.get_meta("owner") or c.level!=pivot.get_meta("tier"):
			var k=chunk(sim.point(plot))
			if active.has(k):
				active[k].free()
				active.erase(k)
				stream_radius=-1
	if center==last_zone and radius==stream_radius and rev==sim.revision:return
	last_zone=center
	stream_radius=radius
	for key in active.keys():
		var delta=(key-center).abs()
		var span=maxi(delta.x,delta.y)
		if rev!=sim.revision or span>radius or active[key].get_meta("far")!=(span>2):
			active[key].free()
			active.erase(key)
	if muster.is_empty():
		for i in sim.cities:
			var p=sim.point(i)
			var k=chunk(p)
			if not muster.has(k):muster[k]=[]
			muster[k].append(p)
	if produce.prepare(self) and style_pack.renderer=="jade":renderer.placements.clear()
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
			if i in sim.cities:
				var site=Node3D.new()
				group.add_child(site)
				site_nodes[i]=site
				if not mount_city(site,sim.cities[i]):build_city(sim.cities[i],site)
				produce.attach(self,site,i)
			if i in landings:
				var landing=landings[i]
				var pier=MeshInstance3D.new()
				pier.mesh=landing.mesh
				pier.name="Landing_"+str(i)
				pier.position=Vector3(landing.base.x,landing.level,landing.base.y)
				pier.rotation.y=atan2(landing.axis.x,landing.axis.y)
				group.add_child(pier)
			if i in sim.state.buildings:facility(place(i),sim.state.buildings[i])
		for spot in shoals.get(key,[]):
			var pod=Shoal.new()
			group.add_child(pod)
			pod.setup(spot[0],spot[1],light_mode)
		forests(key,group,span>2)
func staging_area(b):
	if geography.reserve(b):return true
	# A formation deployed at a city stands nine units to either side.
	if produce.reserved(self,b):return true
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

func forests(key,group,far_zone):renderer.forests(self,key,group,far_zone)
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
# Screen-facing cloth keeps the full field visible even on east-west passes.
# Main field is heraldry. The smaller cordon follows the player's colour mode.
const Cloth=preload("res://game/themes/standard_cloth.gd")
func standard(parent,c,p):
	var banner=Cloth.new()
	var word=Cloth.title(sim,c.side)
	var flag_key="hero_flag_"+c.side
	if not architecture.has(flag_key):
		architecture[flag_key]=Cloth.weave(Insignia.tint(c.side),Insignia.color(c.side,sim.player),c.side==sim.player,light_mode,word)
	banner.name="Standard"
	banner.setup(architecture[flag_key],c.p)
	banner.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	banner.shaded=false
	banner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	banner.pixel_size=.060 if c.type=="city" else .050
	banner.offset=Vector2(43,56)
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

func build_city(c,parent):
	var style=1 if sim.point(c.p).y>360 else 2 if sim.point(c.p).x<480 else 0
	var pivot=Node3D.new()
	parent.add_child(pivot)
	pivot.position=place(c.p)
	pivot.rotation.y=facing(c)
	var models=[pivot]
	var hero=renderer.detailed
	var capital=catalog_capital(c.id)
	var region=c.id if capital else ["north","water","west"][style]
	var flag_at=Vector3(-3.48,4.68,.68) if c.type=="port" else Vector3(-5.43,5.42,0.) if c.type=="gate" else Vector3(0,0,-1.)
	if c.type=="gate":pass_wings(c,pivot)
	pivot.set_meta("plot",c.p)
	pivot.set_meta("owner",c.side)
	pivot.set_meta("tier",c.level)
	var model_id=Gallery.site_id(style_pack.renderer,c,capital,region)
	var valley_city=style_pack.renderer=="jade" and c.type=="city"
	if valley_city:region=renderer.province(self,sim.point(c.p))
	var close=null if valley_city else Gallery.site(style_pack.renderer,model_id,true,renderer)
	var distant=Gallery.site(style_pack.renderer,model_id,false,renderer) if close else null
	for near in [true,false]:
		var key=[model_id,c.type,c.level,c.side,near,capital,region,style,hero]
		if valley_city:key=["ward",c.level,near,capital,region,int(c.p)%3]
		if not architecture.has(key):
			architecture[key]=(close if near else distant) if close and distant else renderer.landmark(c,style,near,capital,region,Insignia.tint(c.side).to_html(false),int(style_pack.mode))
		var node=MeshInstance3D.new()
		node.mesh=architecture[key]
		pivot.add_child(node)
		models.append(node)
	var r=([4.1,5.1,6.2,8.6,10.4][c.level-1] if c.type=="city" else 3.45+.53*c.level)
	if c.type=="city":
		flag_at=renderer.fit_city(c,models,r)
	standard(pivot,c,flag_at)
	local_lod[c.id]=models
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
	# Level the displaced city foundations without modifying navigable water.
	var graded=sim.OLD_SEATS.duplicate()
	graded.merge(sim.PRE_SPACING)
	for id in graded:
		var center=sim.point(sim.by_id[id])
		var base=(center/2.25).round()
		for j in range(-6,7):
			for i in range(-7,8):
				var v=base+Vector2(i,j)
				var k=int(v.y+6)*648+int(v.x+6)
				var d=(v*2.25-center).abs()-Vector2(9.4,7.2)
				# 吴郡与许昌的临水墙角需要补齐城基，岸线外侧仍保留原始水深。
				if id in ["wj","n8"] and d.x<=.1 and d.y<=.1:height[k]=.72
				if height[k]>.03:height[k]=lerpf(.72,height[k],smoothstep(0.,4.,maxf(d.x,d.y)))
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
	raise_terrain()
	for i in landings:
		landings[i].level=level(logical_map(landings[i].tip))
		landings[i].mesh=Landing.new().build(self,i,landings[i])
	shoals=Shoal.plan(self)
	geography.build(self)
	land()
	for i in sim.cells.size():
		var key=chunk(sim.point(i))
		if not zones.has(key):zones[key]=[]
		zones[key].append(i)
	add_child(sun)
	sun.rotation_degrees=Vector3(-54,-38,0)
	sun.light_color=Color("ffe5bb")
	sun.shadow_enabled=not Profile.lite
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
	if relief(pos)<0:return pos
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
	sim.sight.refresh(sim)
	fog_map.update(self)
	if observer!=sim.player or display_revision!=Insignia.revision:refresh_display()
	stream()
	for i in site_nodes.keys():
		if is_instance_valid(site_nodes[i]):site_nodes[i].visible=sim.sight.seen(i)
		else:site_nodes.erase(i)
	for id in local_lod.keys():
		var pair=local_lod[id]
		if not is_instance_valid(pair[0]):
			local_lod.erase(id)
			continue
		var distance=eye.distance_to(pair[0].global_position)
		pair[0].get_node("Standard").pixel_size=clampf(distance*.00055,.042,.113)
		pair[1].visible=distance<72.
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
	freight_view.update(self,t)
	geography.material.set_shader_parameter("focus_depth",get_parent().distance)
	renderer.daylight_at(self,style_pack,light,eye,get_parent().distance,sim.state.weather)
	for uid in mounts.keys():
		if not sim.armies.has(uid) or not sim.sight.army(sim,sim.armies[uid]) or mounts[uid].get_meta("group")!=sim.armies[uid].names or mounts[uid].get_meta("side")!=sim.armies[uid].side:
			mounts[uid].free()
			mounts.erase(uid)
	for uid in vessels.keys():
		if not sim.armies.has(uid) or not sim.sight.army(sim,sim.armies[uid]) or sim.armies[uid].port<0:
			vessels[uid].free()
			vessels.erase(uid)
	for a in sim.armies.values():
		if not sim.sight.army(sim,a):continue
		if a.port>=0:
			if not vessels.has(a.id):
				var ship=life.ships[0].duplicate()
				moving.add_child(ship)
				vessels[a.id]=ship
				ship.scale=Vector3.ONE*1.42
			var course=sea_point(a)
			var boat=project_map(course)
			vessels[a.id].position=Vector3(boat.x,level(course)+.32,boat.y)
			vessels[a.id].rotation.y=atan2(a.dir.x,a.dir.y)
		if not mounts.has(a.id):
			var root=Node3D.new()
			moving.add_child(root)
			root.set_meta("group",a.names.duplicate())
			root.set_meta("side",a.side)
			mounts[a.id]=root
			for j in a.names.size():
				var m=MediumMount.new()
				if m.build(a.names[j],j==0,dye(a.side)):
					root.add_child(m)
				else:
					m.free()
					m=preload("res://game/mount.gd").new()
					root.add_child(m)
					m.build(a.names[j],a.side,j==0,renderer.detailed,dye(a.side))
		var node=mounts[a.id]
		node.position=at(get_parent().location(a))
		node.scale=renderer.rider_scale*clampf(get_parent().distance/51,1,2.05)
		var heading=project_map(a.pos+a.dir)-project_map(a.pos-a.dir)
		node.rotation.y=atan2(heading.x,heading.y)
		node.visible=a.port<0 and not sim.stationed(a) and eye.distance_to(node.position)<cam_limit()
		if node.visible:
			for mount in node.get_children():
				seat_mount(node,mount)
				if mount is MediumMount:
					mount.detail=eye.distance_to(node.position)<(78. if mount.detail else 70.)
				var turn=get_parent().turns
				var running=(not turn.active or turn.finishing) and sim.moving(a) if a.side==sim.player else turn.active and not turn.finishing and not a.path.is_empty()
				mount.animate(t,running and not sim.event and not get_parent().panel)

func cam_limit():return maxf(480.,get_parent().distance*2.35)
