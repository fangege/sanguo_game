extends RefCounted
const Kit=preload("res://game/themes/qingxi_kit.gd")
# Keep the existing 0..12 site IDs and the renderer's 32-slot LOD stride.
const FIRST=16
var paint
var attempted=false
static var ridges={}

func ready(w):
	if not attempted:
		attempted=true
		if Kit.available():
			paint=ShaderMaterial.new()
			paint.shader=preload("res://game/themes/jade/canopy.gdshader")
			paint.set_shader_parameter("campaign",true)
			paint.set_shader_parameter("detail",w.classic_ground.get_shader_parameter("detail_map"))
	return paint!=null

static func put(buckets,id,pos,scale,angle):
	var key=id+FIRST
	if not buckets.has(key):buckets[key]=[]
	buckets[key].append(Transform3D(Basis(Vector3.UP,angle).scaled_local(scale),pos))

func waterside(w,p):
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if w.geography.water(p+dir*.44):return true
	return false

# Keep the summit tied to the impassable cell. Irregular tree groups use the
# existing road/ford exclusions and never change terrain costs or height data.
func close_to_town(w,p):
	var k=w.chunk(p)
	for x in range(k.x-1,k.x+2):
		for z in range(k.y-1,k.y+2):
			for city in w.muster.get(Vector2i(x,z),[]):
				if p.distance_squared_to(city)<22.*22.:return true
	return false

func peaks(w,key,buckets,reduced):
	for i in w.zones[key]:
		if w.sim.cells[i]!="m" or w.sim.legal(i) or i in w.sim.barriers:continue
		var p=w.sim.point(i)
		if w.staging_area(p):continue
		var pos=w.at(p)
		if w.relief(p)<4.1:continue
		var province=w.climate_at(p)
		var moist=smoothstep(238.,440.,p.y)
		var f=.83+.105*sin(i*1.72)
		var h=(.78+.25*cos(i*2.15))*(.87+.26*moist)
		var fringe=close_to_town(w,p)
		# Broad mineral spurs break up regular rows of forest-topped karst.
		var bare=province in ["gobi","snow","steppe"] or fringe or sin(i*2.73)>.28+.37*moist
		if bare:
			var slot=13+i%3
			var slope=6.4 if fringe else 11.1 if province=="snow" else 8.9
			pos.y-=2.8
			if not buckets.has(slot):buckets[slot]=[]
			var shape=Vector3(10.12*f,slope*h,7.85*f)
			if province=="gobi":shape*=Vector3(1.10,.86,.86)
			buckets[slot].append(Transform3D(Basis(Vector3.UP,i*2.4).scaled_local(shape),pos))
		else:
			pos.y-=minf(4.3,h*5.3)
			put(buckets,i%3,pos,Vector3(f,h,f*(1.+.15*sin(i))),i*2.4)
		if province in ["gobi","snow"]:continue
		for j in (4 if reduced else 9):
			var angle=i*.71+j*2.4
			if sin(angle*1.8+i)<-.43:continue
			var q=p+Vector2.from_angle(angle)*(6.06+.93*cos(i+j))
			if w.sim.nearest(q)!=i or w.sim.terrain_at(i)==3:continue
			if w.staging_area(q) or waterside(w,q):continue
			var base=w.at(q)
			if w.relief(q)<.56:continue
			var size=(.73+.24*cos(j*2.1+i))*(.68 if fringe else 1.)
			put(buckets,3+(j+i)%3,base-Vector3.UP*.29,Vector3(1.57,1.,1.57)*size,angle)

func replace_site(w,buckets,entry,pos,reduced):
	var p=entry[0]
	var kind=entry[1]
	if kind>=10 or kind==8 or kind==5:return false
	if waterside(w,p):return true
	var angle=entry[3]
	var n=fposmod(angle*.159155+p.x*.173+p.y*.037,1.)
	var f=entry[2]
	var climate=w.climate_at(p)
	var cold=climate=="snow"
	var local=pos.y-w.level(p)
	var dry=climate=="gobi"
	var grove=w.sim.cells[w.sim.nearest(p)] in ["f","F"]
	if kind==6:
		if dry:
			if local>4. and n<.53:return true
			return false
		if local>8. and n>.66:return true
		if n<.25 or cold:
			put(buckets,7,pos-Vector3.UP*.26,Vector3(1.06,.82,1.2)*f,angle)
			return true
		f*=.46
	elif kind in [7,9]:
		if dry:return n>.13
		put(buckets,8 if n<.21 else 9,pos,Vector3.ONE*f*(1.31 if grove else .91),angle)
		return true
	if cold or (kind==4 and p.y<320. and n<.44):return false
	if dry and n>.22:return true
	var id=3+int(n*3.)
	var slope=w.ground(p+Vector2.RIGHT*.7)-pos.y
	var wet=climate=="palm" or p.y>365.
	var crown=1.63 if wet else 1.48
	var tree_scale=Vector3(crown,1.11+.19*sin(angle),crown)
	if local>3. and close_to_town(w,p):tree_scale*=.62
	if not reduced and n<.057 and not dry:id=6
	if not grove and local<2.1:f*=.91
	put(buckets,id,pos-Vector3.UP*(.14*f+minf(.33,absf(slope)*.4)),tree_scale*f,angle)
	if not reduced and n>.68 and f>.8:
		var q=p+Vector2.from_angle(angle)*1.56
		var i=w.sim.nearest(q)
		if w.relief(q)>.19 and w.sim.terrain_at(i)!=3 and not w.staging_area(q) and not waterside(w,q):
			var clear=true
			for other in w.sim.links[i]:
				if w.sim.roads.has(w.sim.edge(i,other)) and Geometry2D.get_closest_point_to_segment(q,w.sim.point(i),w.sim.point(other)).distance_squared_to(q)<9.:clear=false
			if clear:put(buckets,9,w.at(q),Vector3(1.52,1.15,1.52)*f,angle+1.3)
	return true

func mesh(key,reduced):
	var id=key-FIRST
	if id>=3:return Kit.models[id]
	# One-time simplification of the shared mountain geometry. On the main
	# map multiple ridges are visible, even at the normal play distance.
	var slot=Vector2i(id,int(reduced))
	if not ridges.has(slot):
		ridges[slot]=simplify(Kit.models[id],reduced)
	return ridges[slot]

func simplify(model,reduced):
	var a=model.surface_get_arrays(0)
	var vertices=a[Mesh.ARRAY_VERTEX]
	var colors=a[Mesh.ARRAY_COLOR]
	var uv=a[Mesh.ARRAY_TEX_UV]
	var source=a[Mesh.ARRAY_INDEX]
	var cells={}
	var remap=PackedInt32Array()
	# Keep rock edges sharper than leaves and never weld across materials.
	for i in vertices.size():
		# Extend the buried stone skirt so the downhill edge meets steep slopes.
		if colors[i].a<.12 and vertices[i].y<3.:
			vertices[i].y-=26.*(1.-smoothstep(.15,3.,vertices[i].y))
		var precision=.55 if reduced else (.88 if colors[i].a>.4 else 1.65)
		var cell=Vector3i((vertices[i]*precision).round())
		var k=Vector4i(cell.x,cell.y,cell.z,int(colors[i].a*4.))
		if not cells.has(k):cells[k]=i
		remap.append(cells[k])
	var indices=PackedInt32Array()
	var seen={}
	for j in range(0,source.size(),3):
		if uv[source[j]]!=Vector2.ZERO:continue
		var x=remap[source[j]]
		var y=remap[source[j+1]]
		var z=remap[source[j+2]]
		if x==y or x==z or y==z:continue
		var key=Vector3i(mini(x,mini(y,z)),maxi(x,maxi(y,z)),x+y+z)
		if seen.has(key):continue
		seen[key]=true
		indices.append_array([x,y,z])
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_INDEX]=indices
	var simplified=ArrayMesh.new()
	simplified.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return simplified
