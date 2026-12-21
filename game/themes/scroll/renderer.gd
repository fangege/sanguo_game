extends "res://game/themes/jade/renderer.gd"

# The same silk atlas supplies isolated scenery at world-space anchors.
# Transparent padding is excluded to keep mip levels from bleeding across cells.
const RECTS=[
	Rect2(4,54,527,264),Rect2(551,69,446,234),Rect2(1031,74,502,232),
	Rect2(5,364,499,297),Rect2(520,396,497,245),Rect2(1035,442,497,176),
	Rect2(12,713,493,252),Rect2(523,736,489,223),Rect2(1041,737,491,208)]
static var sheet
var paper_meshes={}

func _init():
	use_catalog=false
	rider_scale=Vector3(1.08,1.08,1.08)
	if not sheet:
		var image=Image.new()
		var file="res://data/menu_realm.bin"
		if FileAccess.file_exists(file) and image.load_webp_from_buffer(FileAccess.get_file_as_bytes(file))==OK:
			image.generate_mipmaps()
			sheet=ImageTexture.create_from_image(image)

# Paint slender roads in the original, unwarped terrain UV space once.
# The same triangle interpolation then bends both the terrain and the path.
static var lanes
func setup(w,pack):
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
				var mid=a.lerp(b,t)+norm*(sin(t*PI)*(sin(edge*.326)*3.+.68*cos(6.*t)))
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

func print_mesh(index,width):
	var key=Vector2(index,width)
	if paper_meshes.has(key):return paper_meshes[key]
	var box=RECTS[index]
	var plane=QuadMesh.new()
	plane.size=Vector2(width,width/box.size.aspect())
	plane.center_offset=Vector3.UP*plane.size.y*.46
	var m=ShaderMaterial.new()
	m.shader=preload("res://game/themes/scroll/brush.gdshader")
	m.set_shader_parameter("paint",sheet)
	m.set_shader_parameter("crop",Vector4(box.position.x,box.position.y,box.size.x,box.size.y))
	m.set_shader_parameter("grounding",.31 if index<3 else .17)
	plane.material=m
	paper_meshes[key]=plane
	return plane

func landmark(c,style,near,capital,region,dye,mode):
	if not sheet or c.type=="gate":return super.landmark(c,style,near,capital,region,dye,mode)
	if c.type=="port":return print_mesh(2,14.+.5*c.level)
	return print_mesh(0 if capital or c.level>=4 else 1,13.+1.8*c.level+(3. if capital else 0.))

func forests(w,key,group,far_zone):
	if not sheet:
		super.forests(w,key,group,far_zone)
		return
	if w.muster.is_empty():
		for i in w.sim.cities:
			var center=w.sim.point(i)
			var tile=w.chunk(center)
			if not w.muster.has(tile):w.muster[tile]=[]
			w.muster[tile].append(center)
	var small=far_zone or w.light_mode
	var bins={}
	var used={}
	for entry in sites.get(key,[]):
		var p=entry[0]
		var k=entry[1]
		if k>6 and k<10 or k>12:continue
		var cell=w.sim.nearest(p)
		if w.staging_area(p) or w.sim.terrain_at(cell)==3:continue
		var pos=w.at(p)
		if pos.y<.08:continue
		var variant=absi(roundi(p.x*17.+p.y*31.))
		var art=6
		var size=clampf(entry[2],.67,1.42)
		if k==6:
			if pos.y<2.:continue
			art=3+variant%2 if pos.y>5. and variant%4 else 5
			size*=clampf(12.+pos.y*1.36,14.,30.)
		elif k>=10:
			art=8
			size*=8.3
		else:
			if small and variant%3==0:continue
			art=7 if pos.y<1.6 or variant%5==1 else 6
			size*=9.2
		# Thin dense runs of sites; never use simulation RNG to decorate.
		var spacing=13. if k==6 else 6.
		var key2=Vector3i(floori(p.x/spacing),floori(p.y/spacing),art/3)
		if used.has(key2):continue
		used[key2]=true
		if not bins.has(art):bins[art]=[]
		bins[art].append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),pos))
	# Willows at low elevations, kept off roads and out of deployment slots.
	for i in w.zones.get(key,[]):
		var center=w.sim.point(i)
		if w.sim.terrain_at(i)==3 or w.ground(center)>4.:continue
		for j in (2 if small else 4):
			var p=center+Vector2.from_angle(i*.87+j*2.4)*7.9
			var pos=w.at(p)
			if pos.y<.08 or pos.y>1.7 or w.staging_area(p):continue
			var mark=Vector3i(floori(p.x/6.),floori(p.y/6.),2)
			if used.has(mark):continue
			var clear=true
			for n in w.sim.links[i]:
				if w.sim.roads.has(w.sim.edge(i,n)) and Geometry2D.get_closest_point_to_segment(p,center,w.sim.point(n)).distance_to(p)<3.2:
					clear=false
					break
			if not clear:continue
			used[mark]=true
			if not bins.has(7):bins[7]=[]
			bins[7].append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(6.+(i+j)%5)),pos))
	for art in bins:
		var node=MultiMeshInstance3D.new()
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=print_mesh(art,1.)
		batch.instance_count=bins[art].size()
		for j in bins[art].size():batch.set_instance_transform(j,bins[art][j])
		node.multimesh=batch
		node.name="Scroll_"+str(art)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=16.
		group.add_child(node)
