extends RefCounted
# Coordinates follow the staggered map. A half column is nine map units.
# Place each summit on the same campaign cell that blocks land movement.
const STEP=Vector2(18.,15.588457)
const PEAK_SHAPES={
	"东岳·泰山":[8.2,13.2,0],
	"西岳·华山":[8.8,17.,1],
	"中岳·嵩山":[7.65,14.5,2],
	"北岳·恒山":[8.8,16.8,3],
	"南岳·衡山":[7.7,10.5,4]
}
var summit_hits={}
var MARKS={
	"洞庭湖":[42.42,27.12],
	"鄱阳湖":[51.73,28.18],
	"湘江":[43.14,29.28],
	"沅水":[39.79,29.45],
	"赣江":[50.67,31.26]
}
# Continuous strokes with variable half width. Shipping keeps its own graph.
const STROKES=[
	[[42.72,26.12,1.3],[42.55,26.72,4.9],[42.4,27.12,10.1],[42.12,27.38,6.3],[41.6,27.52,1.7]],
	[[42.41,27.13,7.4],[42.81,27.19,4.7],[43.01,27.10,1.1]],
	[[42.36,27.09,7.5],[41.94,26.87,5.3],[41.51,27.03,1.3]],
	[[42.1,27.08,5.9],[41.52,27.44,2.2],[41.19,27.95,1.48],[40.63,28.37,1.25],[40.38,29.01,1.16],[39.81,29.44,1.],[39.46,30.10,.77],[39.08,30.31,.1]],
	[[43.02,27.26,2.6],[43.62,27.58,1.7],[43.93,28.02,1.45],[43.82,28.53,1.41],[43.18,29.25,1.26],[43.01,30.,1.16],[43.16,30.48,1.1],[42.65,31.34,1.],[42.15,31.45,.9],[41.65,32.16,.8],[42.18,32.73,.12]],
	[[51.49,26.56,1.6],[51.56,27.24,4.2],[51.73,28.06,8.2],[51.56,28.62,6.3],[51.14,29.13,1.4]],
	[[51.68,28.10,6.8],[52.19,28.21,4.5],[52.43,28.06,1.1]],
	[[51.49,28.31,5.6],[51.,28.56,3.8],[50.71,28.43,.4]],
	[[51.73,28.18,5.4],[51.9,28.88,2.3],[51.5,29.73,1.49],[51.68,30.41,1.3],[50.64,31.26,1.16],[50.17,31.39,.93],[49.75,31.88,.15]]
]
# Map-space strokes only. The indexed waypoint is also the label anchor.
# Keep these out of world.rivers, docks and all movement graphs.
const STREAMS={
	"无定河":[4,[[31.9,9.64,.1],[32.38,10.03,.5],[33.12,10.28,.79],[34.15,10.01,.88],[35.04,10.28,1.03],[35.74,10.76,1.08],[36.55,10.73,1.14],[37.28,11.19,1.25],[38.06,11.2,1.33],[38.66,11.65,1.43],[39.1,11.97,1.55]]],
	"汾水":[5,[[42.22,7.04,.12],[41.76,7.86,.75],[41.92,8.6,.94],[41.67,9.24,1.06],[41.98,10.04,1.17],[41.55,10.85,1.27],[41.74,11.55,1.31],[41.21,12.04,1.41],[41.05,12.86,1.45],[40.42,13.52,1.57],[39.6,13.49,1.61],[39.13,13.81,1.7]]],
	"渭水":[7,[[24.9,16.35,.1],[25.95,16.6,.77],[26.84,17.09,1.03],[27.96,17.32,1.22],[29.15,16.89,1.37],[30.32,16.79,1.45],[31.48,16.26,1.49],[32.93,16.33,1.52],[34.08,16.01,1.6],[35.17,16.29,1.57],[36.34,16.09,1.65],[37.47,15.72,1.68],[38.28,15.46,1.73],[39.4,15.,1.8]]],
	"洛水":[3,[[39.27,18.72,.1],[39.79,18.34,.57],[40.49,18.39,.86],[41.12,17.91,1.02],[41.81,17.65,1.13],[42.17,17.,1.24],[42.87,16.72,1.33],[43.3,16.03,1.47]]],
	"漳水":[5,[[45.77,11.78,.08],[46.4,12.33,.51],[47.12,12.09,.8],[47.89,12.36,1.],[48.7,12.05,1.17],[49.43,12.42,1.25],[50.35,12.27,1.33],[51.31,12.69,1.38],[52.51,13.,1.48]]],
	"沂水":[3,[[57.12,13.64,.08],[57.66,14.21,.67],[57.43,14.89,.93],[57.81,15.56,1.04],[57.52,16.28,1.13],[57.68,16.94,1.21],[57.36,17.58,1.34],[57.25,18.02,1.4]]],
	"颍水":[3,[[45.64,17.29,.11],[46.24,17.4,.52],[46.9,17.8,.89],[47.62,18.03,1.02],[48.17,18.34,1.11],[48.72,18.24,1.23],[49.54,19.,1.38]]],
	"岷江":[3,[[24.36,21.94,.11],[24.65,22.76,.64],[24.43,23.43,.96],[24.88,24.02,1.17],[23.78,24.85,1.26],[23.25,25.65,1.39],[23.35,26.44,1.43],[24.05,26.98,1.4],[25.16,26.94,1.54],[25.42,27.95,1.62]]],
	"嘉陵江":[5,[[30.57,21.47,.11],[31.08,22.17,.59],[30.87,22.78,.83],[31.41,23.49,1.08],[31.11,24.19,1.2],[31.52,24.98,1.38],[31.25,25.83,1.44],[30.82,26.46,1.5],[30.76,27.22,1.6],[31.14,28.06,1.73]]]
}
const ORIGIN=Vector2(396,96)
const SIZE=Vector2i(2112,1184)
const PIXEL=.375
static var mask
static var texture
var anchors={}
var summits=[]
var ranges=[]
var material=ShaderMaterial.new()

func point(a):
	return Vector2(a[0],a[1])*STEP

func stroke(a,b):
	var begin=(point(a)-ORIGIN)/PIXEL
	var delta=(point(b)-point(a))/PIXEL
	var steps=maxi(1,ceili(delta.length()))
	var normal=delta.orthogonal().normalized()
	for j in steps+1:
		var t=float(j)/steps
		var width=lerpf(a[2],b[2],t)
		var center=begin+t*delta+normal*sin(t*PI)*minf(width,1.05)*1.8
		var extent=ceili((width+1.5)/PIXEL)
		for y in range(-extent,extent+1):
			var limit=floori(sqrt(maxi(0,extent*extent-y*y)))
			for x in range(-limit,limit+1):
				var loc=Vector2i(center)+Vector2i(x,y)
				var d=width-Vector2(x,y).length()*PIXEL
				if width>3. and absf(d)<3.:
					d+=.56*sin(.29*loc.x+.14*loc.y)+.37*sin(.42*loc.y-.08*loc.x)
				var depth=clampf(.35+d*.21,0.,1.)
				if depth>mask.get_pixelv(loc).r:mask.set_pixelv(loc,Color(depth,0,0))

# Give each impassable cell a water core. Round off the joins, but keep
# broad lake water clear of the walking edges of adjacent shore cells.
func lake_surface(s):
	for cell in s.lakes:
		var c=s.point(cell)/STEP
		var core=[c.x,c.y,8.2]
		stroke(core,core)
		for n in s.links[cell]:
			if n<=cell or n not in s.lakes:continue
			var end=s.point(n)/STEP
			stroke([c.x,c.y,7.1],[end.x,end.y,7.1])

# Jade and Hero use an old road atlas. Repaint the affected section directly
# from the same edges used by pathfinding, in the spare texture channel.
func shore_roads(s):
	var approaches={}
	for id in s.PRE_SPACING:
		var city=s.by_id[id]
		approaches[city]=true
		for n in s.links[city]:approaches[n]=true
	for edge in s.roads:
		var a=s.point(edge/10000)
		var b=s.point(edge%10000)
		if a.distance_to(point(MARKS["鄱阳湖"]))>69. and edge/10000 not in approaches and edge%10000 not in approaches:continue
		for k in 55:
			var center=Vector2i(((a.lerp(b,k/54.)-ORIGIN)/PIXEL).round())
			for y in range(-4,5):
				for x in range(-4,5):
					var v=center+Vector2i(x,y)
					if not Rect2i(Vector2i.ZERO,SIZE).has_point(v):continue
					var color=mask.get_pixelv(v)
					color.g=maxf(color.g,1.-smoothstep(.48,1.38,Vector2(x,y).length()*PIXEL))
					mask.set_pixelv(v,color)

# One authored landmark for southern Hengshan. World units, +Z is south.
static var hengshan_mesh
static func read_buffer(r):
	return r.get_data(r.get_u32())[1]

static func hengshan():
	if hengshan_mesh!=null:return hengshan_mesh
	var raw=FileAccess.get_file_as_bytes("res://game/themes/jade/heng5313.bin")
	if raw.size()<8 or raw.slice(0,4).get_string_from_ascii()!="HNG3":return null
	var size=raw.decode_u32(4)
	if size>20000000:return null
	var r=StreamPeerBuffer.new()
	r.data_array=raw.slice(8).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if r.get_size()!=size:return null
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=read_buffer(r).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=read_buffer(r).to_vector3_array()
	a[Mesh.ARRAY_COLOR]=read_buffer(r).to_color_array()
	a[Mesh.ARRAY_INDEX]=read_buffer(r).to_int32_array()
	if r.get_available_bytes()!=0:return null
	hengshan_mesh=ArrayMesh.new()
	hengshan_mesh.resource_name="hengshan_5313"
	hengshan_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return hengshan_mesh

# Air and spray never enter the solid pick mesh.
func mist(node):
	for spec in [[-3.06,7.09,-.26,5.9,1.42,.68],[2.63,8.41,-.36,5.32,1.61,.61],[-5.42,3.58,1.16,4.51,1.14,.48],[4.61,1.63,1.92,3.09,1.24,.73]]:
		var cloud=MeshInstance3D.new()
		cloud.mesh=QuadMesh.new()
		cloud.mesh.size=Vector2(spec[3],spec[4])
		cloud.position=Vector3(spec[0],spec[1],spec[2])
		cloud.extra_cull_margin=2.
		cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.material_override=ShaderMaterial.new()
		cloud.material_override.shader=preload("res://game/themes/jade/heng_mist.gdshader")
		cloud.material_override.set_shader_parameter("offset",spec[0]*2.4)
		cloud.material_override.set_shader_parameter("density",spec[5])
		cloud.visibility_range_end=110.
		node.add_child(cloud)

func build(w):
	if not mask:
		mask=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RG8)
		lake_surface(w.sim)
		for spec in STREAMS.values():
			var course=spec[1]
			for i in range(1,course.size()):stroke(course[i-1],course[i])
		for path in STROKES:
			for i in range(1,path.size()):stroke(path[i-1],path[i])
		# Small islands break up the open water.
		for island in [[42.23,27.05,2.25],[42.71,27.2,1.34],[51.67,27.86,1.61],[51.77,28.38,2.05]]:
			var center=Vector2i((point(island)-ORIGIN)/PIXEL)
			for y in range(-8,9):
				for x in range(-8,9):
					var loc=center+Vector2i(x,y)
					var d=Vector2(x+y*.44,y*1.41).length()*PIXEL
					mask.set_pixelv(loc,Color(minf(mask.get_pixelv(loc).r,smoothstep(island[2]-.9,island[2]+1.3,d)),0,0))
		shore_roads(w.sim)
		mask.generate_mipmaps()
		texture=ImageTexture.create_from_image(mask)
	for title in STREAMS:
		var spec=STREAMS[title]
		MARKS[title]=spec[1][spec[0]].slice(0,2)
	for cell in w.sim.summits:
		var title=w.sim.summits[cell]
		var xy=w.sim.point(cell)/STEP
		MARKS[title]=[xy.x,xy.y]+PEAK_SHAPES[title]
	for title in MARKS:
		var a=MARKS[title]
		var p=point(a)
		anchors[title]=w.at(p)
		if a.size()<3:continue
		var summit=MeshInstance3D.new()
		var model=hengshan() if title=="南岳·衡山" else null
		if model==null:
			model=preload("res://game/themes/scroll/peaks.gd").new().build(a[4],false,true)
			summit.scale=Vector3(a[2],a[3],a[2]*.91)
		if model==hengshan_mesh:mist(summit)
		summit.mesh=model
		summit.material_override=material
		summit.position=w.at(p)
		summit.name=title
		summit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		summit.visibility_range_end=410.
		w.add_child(summit)
		summits.append(summit)
		summit_hits[w.sim.nearest(p)]=[summit,model.generate_triangle_mesh()]
		ranges.append(Vector3(p.x,p.y,(a[2]+2.4)*(a[2]+2.4)))
		anchors[title]+=Vector3.UP*model.get_aabb().end.y*summit.scale.y
	material.shader=preload("res://game/themes/scroll/peaks.gdshader")

# A click on a tall summit otherwise lands on the ground behind it.
# Only test the part of the camera ray in front of the ground.
func summit_at(origin,ground):
	var hit=-1
	var closest=origin.distance_squared_to(ground)
	for cell in summit_hits:
		var entry=summit_hits[cell]
		var node=entry[0]
		if not node.is_visible_in_tree() or node.global_position.distance_to(origin)>=node.visibility_range_end:continue
		var local=node.global_transform.affine_inverse()
		var result=entry[1].intersect_segment(local*origin,local*ground)
		if not result:continue
		var distance=origin.distance_squared_to(node.global_transform*result.position)
		if distance<closest:
			hit=cell
			closest=distance
	return hit

func apply(w):
	material.set_shader_parameter("grain",w.classic_ground.get_shader_parameter("detail_map"))
	w.ground_paint.set_shader_parameter("decor_water",texture)
	w.ground_paint.set_shader_parameter("decor_bounds",Vector4(ORIGIN.x,ORIGIN.y,SIZE.x*PIXEL,SIZE.y*PIXEL))

func water(p):
	var v=Vector2i((p-ORIGIN)/PIXEL)
	return mask and v.x>=0 and v.x<SIZE.x and v.y>=0 and v.y<SIZE.y and mask.get_pixelv(v).r>.21

func reserve(p):
	if water(p):return true
	for peak in ranges:
		if absf(peak.x-p.x)<=13. and p.distance_squared_to(Vector2(peak.x,peak.y))<peak.z:return true
	return false
