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
const ORIGIN=Vector2(660,372)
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
	for edge in s.roads:
		var a=s.point(edge/10000)
		var b=s.point(edge%10000)
		if a.distance_to(point(MARKS["鄱阳湖"]))>69.:continue
		for k in 55:
			var center=Vector2i(((a.lerp(b,k/54.)-ORIGIN)/PIXEL).round())
			for y in range(-4,5):
				for x in range(-4,5):
					var v=center+Vector2i(x,y)
					if not Rect2i(0,0,880,448).has_point(v):continue
					var color=mask.get_pixelv(v)
					color.g=maxf(color.g,1.-smoothstep(.48,1.38,Vector2(x,y).length()*PIXEL))
					mask.set_pixelv(v,color)

func build(w):
	if not mask:
		mask=Image.create(880,448,false,Image.FORMAT_RG8)
		lake_surface(w.sim)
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
		var model=preload("res://game/themes/scroll/peaks.gd").new().build(a[4],false,true)
		summit.mesh=model
		summit.material_override=material
		summit.position=w.at(p)
		summit.scale=Vector3(a[2],a[3],a[2]*.91)
		summit.name=title
		summit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		summit.visibility_range_end=410.
		w.add_child(summit)
		summits.append(summit)
		summit_hits[w.sim.nearest(p)]=[summit,model.generate_triangle_mesh()]
		ranges.append(Vector3(p.x,p.y,(a[2]+2.4)*(a[2]+2.4)))
		anchors[title]+=Vector3.UP*model.get_aabb().end.y*a[3]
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

func water(p):
	var v=Vector2i((p-ORIGIN)/PIXEL)
	return mask and v.x>=0 and v.x<880 and v.y>=0 and v.y<448 and mask.get_pixelv(v).r>.21

func reserve(p):
	if water(p):return true
	for peak in ranges:
		if absf(peak.x-p.x)<=13. and p.distance_squared_to(Vector2(peak.x,peak.y))<peak.z:return true
	return false
