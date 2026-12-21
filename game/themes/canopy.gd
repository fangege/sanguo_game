extends RefCounted
# One batched grove per map chunk. A jittered lattice assigns each crown
# to one chunk; foliage can overlap its neighbours without an opaque skin.
const SIDE=42
const STEP=96./SIDE
var cache={}
var seeds={}
var material

func prepare(w):
	material=ShaderMaterial.new()
	material.shader=preload("res://game/themes/canopy.gdshader")
	material.set_shader_parameter("noise_map",w.classic_ground.get_shader_parameter("detail_map"))
	material.set_shader_parameter("sprays",load("res://art/hero_boughs.webp"))
	for i in w.sim.cells.size():
		var a=w.sim.point(i)
		var t=w.sim.cells[i]
		var climate=w.climate_at(a)
		if climate=="gobi" or i in w.sim.cities or w.sim.terrain_at(i)==3:continue
		if t not in ["f","F"] and not (t in ["m","h"] and climate in ["green","snow","palm"] and i%3!=0):continue
		if w.ground(a)>12.:continue
		for x in range(floori((a.x-16)/w.CHUNK),floori((a.x+16)/w.CHUNK)+1):
			for y in range(floori((a.y-16)/w.CHUNK),floori((a.y+16)/w.CHUNK)+1):
				var key=Vector2i(x,y)
				if not seeds.has(key):seeds[key]=[]
				seeds[key].append(a)

func attach(w,key,parent,shadow):
	if not material:prepare(w)
	if not seeds.has(key):return
	if not cache.has(key):cache[key]=build(w,key)
	if cache[key]==null:return
	var stand=MeshInstance3D.new()
	stand.name="Canopy"
	stand.mesh=cache[key]
	stand.material_override=material
	if not shadow:stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(stand)

func clearance(w,p):
	var s=w.sim
	var i=s.nearest(p)
	if s.cells[i] in ["~","t"] or s.terrain_at(i)==3 or w.staging_area(p):return 0.
	var a=s.point(i)
	var d=16.
	if s.legal(i):d=p.distance_to(a)-3.4
	for j in s.links[i]:
		if s.roads.has(s.edge(i,j)):
			d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,s.point(j)))-3.7)
	return smoothstep(0.,2.4,d)*smoothstep(.58,1.48,w.ground(p))*(1.-smoothstep(10.,13.,w.ground(p)))

var roots={}
var points=PackedVector3Array()
var normals=PackedVector3Array()
var uv=PackedVector2Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()

func spray(start,tip,wing,normal,tint,pine):
	var j=points.size()
	var u=.005 if pine else .505
	points.append_array([start-wing,tip-wing,tip+wing,start+wing])
	uv.append_array([Vector2(u,.994),Vector2(u,.006),Vector2(u+.49,.006),Vector2(u+.49,.994)])
	for k in 4:
		normals.append((normal+wing*(.32 if k>=2 else -.32)).normalized())
		colors.append(tint)
	indices.append_array([j,j+1,j+2,j,j+2,j+3])

func crown(root,scale,pine,snow,rng):
	var height=scale*(5.5 if pine else 4.6)
	var angle=rng.randf_range(0.,TAU)
	var lean=Vector3(cos(angle),0,sin(angle))*scale*.44
	var shade=rng.randf_range(.78,1.)
	var hue=rng.randf()
	var cold=1. if snow else 0.
	var wood=Color(.25,.18,.11,0.)
	for k in 2:
		var axis=Vector3.RIGHT.rotated(Vector3.UP,angle+k*PI*.5)
		spray(root-Vector3.UP*.28,root+Vector3.UP*height*.71+lean*.58,axis*.116*scale,Vector3.UP,wood,false)
	# Irregular branch whorls mix upright and spreading sprays. Low foliage
	# shades the trunk, with shorter and brighter shoots breaking the skyline.
	var count=18 if pine else 16
	for k in count:
		var f=(k+rng.randf()*.8)/count
		var a=angle+k*2.39996+rng.randf_range(-.31,.31)
		var ray=Vector3(cos(a),0,sin(a))
		var wing=ray.cross(Vector3.UP)
		var r=scale*rng.randf_range(.8,1.16)
		var base=root+lean*f
		var start
		var tip
		var width
		if pine:
			var length=r*(2.08-1.31*f)
			start=base+Vector3.UP*(height*(.34+.64*f))-ray*.23
			tip=start+ray*length-Vector3.UP*r*(1.08-.31*f)
			width=length*.85
		else:
			var reach=r*(2.14-.76*f)
			start=base+Vector3.UP*height*(.24+.43*f)-ray*.37
			tip=start+ray*reach+Vector3.UP*r*(.38+1.18*f+rng.randf_range(-.48,.48))
			width=r*(1.41-.28*f)
		wing=wing.rotated((tip-start).normalized(),rng.randf_range(-.68,.68))
		spray(start,tip,wing*width,Vector3.UP+ray*.72,Color(shade*(.48+.52*f),hue,cold),pine)
	for k in 3:
		var wing=Vector3.RIGHT.rotated(Vector3.UP,angle+k*PI/3.)
		var start=root+lean*.51+Vector3.UP*height*.45
		var tip=root+lean+Vector3.UP*height*(1.+rng.randf_range(-.12,.06))
		spray(start,tip,wing*scale*(.56 if pine else 1.25),Vector3.UP,Color(shade,hue,cold),pine)

func build(w,key):
	var rng=RandomNumberGenerator.new()
	rng.seed=8223+key.x+key.y*101
	var sites=PackedVector2Array()
	for y in SIDE:
		for x in SIDE:
			var p=(Vector2(key*SIDE+Vector2i(x,y))+Vector2(rng.randf_range(.14,.86),rng.randf_range(.14,.86)))*STEP
			var d=196.
			for a in seeds[key]:d=minf(d,p.distance_squared_to(a))
			if d>=196.:continue
			var rim=12.+1.32*sin(p.x*.55+p.y*.23)+.67*cos(p.y*.89-p.x*.31)
			var density=smoothstep(0.,4.2,rim-sqrt(d))*clearance(w,p)
			if density<.09 or rng.randf()>.64+.36*density:continue
			var climate=w.climate_at(p)
			var snow=climate=="snow"
			var pine=snow or (climate!="palm" and rng.randf()<(.42 if w.ground(p)>6 else .12))
			var scale=(.5+.57*density)*rng.randf_range(.72,1.25)
			sites.append(p)
			crown(w.at(p),scale,pine,snow,rng)
	if points.is_empty():return null
	roots[key]=sites
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	points=PackedVector3Array()
	normals=PackedVector3Array()
	uv=PackedVector2Array()
	colors=PackedColorArray()
	indices=PackedInt32Array()
	return mesh
