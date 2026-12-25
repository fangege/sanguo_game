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
			paint.shader=Kit.LEAVES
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

func peaks(w,key,buckets,reduced):
	# A summit can only replace the crown of an impassable mountain.
	# Its stone skirt is sunk into the existing, warped height field.
	for i in w.zones[key]:
		if w.sim.cells[i]!="m" or w.sim.legal(i) or i in w.sim.barriers:continue
		var p=w.sim.point(i)
		if p.y<=360. or w.staging_area(p):continue
		var pos=w.at(p)
		if pos.y<5.:continue
		var mixin=smoothstep(360.,404.,p.y)
		var f=.85+.12*sin(i*1.72)
		var h=(.86+.24*cos(i*2.15))*mixin
		if h<.23:continue
		pos.y-=minf(4.5,h*6.)
		put(buckets,i%3,pos,Vector3(f,h,f),i*2.4)
		# Broken arcs of secondary growth, confined to the same blocked cell.
		for j in (3 if reduced else 7):
			var angle=i*.71+j*2.4
			if sin(angle*1.8+i)<-.48:continue
			var q=p+Vector2.from_angle(angle)*(5.84+.77*cos(i+j))
			if w.sim.nearest(q)!=i or w.sim.terrain_at(i)==3:continue
			if w.staging_area(q) or waterside(w,q):continue
			var base=w.at(q)
			if base.y<.56:continue
			var size=.71+.24*cos(j*2.1+i)
			put(buckets,3+(j+i)%3,base-Vector3.UP*.29,Vector3(1.62,1.,1.62)*size,angle)

func replace_site(w,buckets,entry,pos,reduced):
	var p=entry[0]
	var kind=entry[1]
	if p.y<=360. or kind>=10:return false
	# Stable thinning through the transition belt, independent of the camera.
	var angle=entry[3]
	var n=fposmod(angle*.159155+p.x*.173+p.y*.037,1.)
	if n>smoothstep(360.,405.,p.y):return false
	# Keep a small margin around the edge texels of streams and lakes.
	if waterside(w,p):return true
	var f=entry[2]
	var id=3+int(n*3.)
	if kind==5 and n<.47:return false # Lingnan palms
	if kind==6:
		# Replace snow scree with small groves and exposed outcrops.
		f*=.49
		if n<.25:id=7
		elif n>.92:return true
		pos.y-=.22*f
	elif kind==7:
		id=8 if n<.3 else 9
		f*=1.33
	elif kind==8:return false # existing shoreline reeds
	elif kind==9:id=9
	elif n<.095 and not reduced:
		id=6
		f*=.88
	var shape=Vector3(1.46,1.03,1.46) if id in [3,4,5] else Vector3.ONE
	put(buckets,id,pos,shape*f,angle)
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
