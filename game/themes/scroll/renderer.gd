extends "res://game/themes/jade/renderer.gd"

const Peaks=preload("res://game/themes/scroll/peaks.gd")
var stone=ShaderMaterial.new()
var canopy=ShaderMaterial.new()
var masonry=ShaderMaterial.new()
var corridors={}
var radii={}

func _init():
	use_catalog=false
	detailed=true
	rider_scale=Vector3(1.08,1.08,1.08)
	stone.shader=preload("res://game/themes/scroll/peaks.gdshader")
	canopy.shader=preload("res://game/themes/scroll/wood.gdshader")
	masonry.shader=preload("res://game/themes/scroll/keep.gdshader")

# The brush line and the reserved corridor share the same curvature.
func lane_point(a,b,edge,t):
	return a.lerp(b,t)+(b-a).orthogonal().normalized()*(sin(t*PI)*(sin(edge*.326)*3.+.68*cos(6.*t)))

func index_roads(w):
	for edge in w.sim.roads:
		var a=w.sim.point(edge/10000)
		var b=w.sim.point(edge%10000)
		var last=w.project_map(a)
		for i in range(1,9):
			var p=lane_point(a/.375,b/.375,edge,i/8.)*.375
			var q=w.project_map(p)
			var low=bin_at(last.min(q)-Vector2.ONE*10.)
			var high=bin_at(last.max(q)+Vector2.ONE*10.)
			for x in range(low.x,high.x+1):
				for y in range(low.y,high.y+1):
					var cell=Vector2i(x,y)
					if not corridors.has(cell):corridors[cell]=[]
					corridors[cell].append([last,q])
			last=q

func bin_at(p):
	return Vector2i((p/16.).floor())

func clearance(p):
	var r=100.
	for line in corridors.get(bin_at(p),[]):
		r=minf(r,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[0],line[1])))
	return sqrt(r)

# Paint slender roads in the original, unwarped terrain UV space once.
# The same triangle interpolation then bends both the terrain and the path.
static var lanes
func setup(w,pack):
	index_roads(w)
	for mat in [stone,canopy,masonry]:
		mat.set_shader_parameter("grain",w.classic_ground.get_shader_parameter("detail_map"))
	if not lanes:
		var img=Image.create(3888,2112,false,Image.FORMAT_R8)
		for edge in w.sim.roads:
			var a=w.sim.point(edge/10000)/.375+Vector2(36,36)
			var b=w.sim.point(edge%10000)/.375+Vector2(36,36)
			var delta=b-a
			var norm=delta.orthogonal().normalized()
			var steps=ceili(delta.length()*1.2)
			for j in steps+1:
				var t=float(j)/steps
				var mid=lane_point(a,b,edge,t)
				for k in 5:
					var loc=Vector2i((mid+norm*(k-2)).round())
					if loc.x<0 or loc.y<0 or loc.x>=3888 or loc.y>=2112:continue
					var value=[.06,.61,1.,.61,.06][k]
					if img.get_pixelv(loc).r<value:img.set_pixelv(loc,Color(value,0.,0.))
		img.generate_mipmaps()
		lanes=ImageTexture.create_from_image(img)
	super.setup(w,pack)

func terrain(base):
	var paint=super.terrain(base)
	paint.shader=preload("res://game/themes/scroll/land.gdshader")
	paint.set_shader_parameter("roads",lanes)
	paint.set_shader_parameter("details",base.get_shader_parameter("detail_map"))
	paint.set_shader_parameter("districts",district_map)
	paint.set_shader_parameter("ground_types",base.get_shader_parameter("ground_types"))
	return paint

func landmark(c,style,near,capital,region,dye,mode):
	var han=preload("res://game/themes/han.gd").new()
	han.red="b74729"
	han.slate="325158"
	han.beam="683927"
	var city=han.make(c,near,capital,region,dye,false)
	city.surface_set_material(0,masonry)
	return city

func daylight_at(w,pack,light,eye,distance,weather):
	super.daylight_at(w,pack,light,eye,distance,weather)
	stone.set_shader_parameter("focus_depth",distance)
	canopy.set_shader_parameter("focus_depth",distance)

func piece(id,small):
	var slot=id+int(small)*32
	if not models.has(slot):
		var model=Peaks.new().build(id-20,small) if id>=20 else Craft.new().make_piece(id,small)
		model.surface_set_material(0,stone if id>=20 else canopy if id<=5 else masonry)
		models[slot]=model
	return models[slot]

# Reserve the larger of the two silhouettes. A change in detail cannot
# shift an instance or let a wide branch extend into the route.
func footprint(id):
	if not radii.has(id):
		var radius=.1
		for small in [false,true]:
			var m=piece(id,small)
			for v in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				radius=maxf(radius,Vector2(v.x,v.z).length())
		radii[id]=radius
	return radii[id]

func forests(w,key,group,far_zone):
	var small=far_zone or w.light_mode
	var bins={}
	var used={}
	for entry in sites.get(key,[]):
		var p=entry[0]
		var k=entry[1]
		if k>6 and k<10 or k>12:continue
		if w.staging_area(p) or w.sim.terrain_at(w.sim.nearest(p))==3:continue
		var pos=w.at(p)
		if pos.y<.08:continue
		var room=clearance(Vector2(pos.x,pos.z))-1.55
		var f=clampf(entry[2],.67,1.45)
		var id=k
		var scale=Vector3.ONE
		if k==6:
			if pos.y<2. or room<1.75:continue
			id=20+absi(roundi(p.x*17.+p.y*31.))%4
			var radius=minf(room,clampf((2.6+.27*pos.y)*f,2.,6.8))
			scale=Vector3(radius,radius*(.76+.15*(id-20)),radius)
		else:
			if room<1.45 or k>=10 and pos.y<.4:continue
			if small and k<6 and f<.86:continue
			scale*=minf(room/footprint(id),f*(1. if k>=10 else 1.12))
			if scale.x<.62:continue
		var gap=8. if k==6 else 3.7 if k<6 else 6.
		var tag=Vector3i(floori(p.x/gap),floori(p.y/gap),int(k>=6)+int(k>=10))
		if used.has(tag):continue
		used[tag]=true
		if not bins.has(id):bins[id]=[]
		bins[id].append(Transform3D(Basis(Vector3.UP,entry[3]).scaled_local(scale),pos))
	for id in bins:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=piece(id,small)
		mm.instance_count=bins[id].size()
		for j in mm.instance_count:mm.set_instance_transform(j,bins[id][j])
		var stand=MultiMeshInstance3D.new()
		stand.multimesh=mm
		stand.name="Scroll_"+str(id)
		if small:stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if DisplayServer.get_name()=="headless":stand.set_meta("placements",bins[id])
		group.add_child(stand)
