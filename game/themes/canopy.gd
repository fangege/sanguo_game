extends RefCounted
# One indexed forest surface per chunk. Global lattice indices keep the
# silhouette continuous across adjacent stands, even across stream boundaries.
const STEP=1.5
const SIDE=64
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
		if climate=="gobi" or i in w.sim.cities:continue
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
	if s.cells[i] in ["~","t"] or w.staging_area(p):return 0.
	var a=s.point(i)
	var d=16.
	if s.legal(i):d=p.distance_to(a)-3.4
	for j in s.links[i]:
		if s.roads.has(s.edge(i,j)):
			d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,s.point(j)))-3.7)
	return smoothstep(0.,2.4,d)*smoothstep(.58,1.48,w.ground(p))*(1.-smoothstep(10.,13.,w.ground(p)))

func build(w,key):
	var field={}
	var origin=key*SIDE
	for a in seeds[key]:
		var center=Vector2i((a/STEP).round())-origin
		for y in range(maxi(-1,center.y-10),mini(SIDE+2,center.y+11)):
			for x in range(maxi(-1,center.x-10),mini(SIDE+2,center.x+11)):
				var k=Vector2i(x,y)
				var p=Vector2(origin+k)*STEP
				var d=p.distance_squared_to(a)
				if d<196.:field[k]=minf(field.get(k,196.),d)
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ids={}
	var cells={}
	for k in field:
		var p=Vector2(origin+k)*STEP
		var rim=12.+1.32*sin(p.x*.55+p.y*.23)+.67*cos(p.y*.89-p.x*.31)
		var density=smoothstep(0.,4.2,rim-sqrt(field[k]))
		if density<=0.:continue
		density*=clearance(w,p)
		if density<.03:continue
		for off in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:
			var cell=k+off
			if cell.x>=0 and cell.y>=0 and cell.x<SIDE and cell.y<SIDE:cells[cell]=true
		field[k]=-density
	if cells.is_empty():return null
	for cell in cells:
		var face=[]
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			var k=cell+offset
			if not ids.has(k):
				var p=Vector2(origin+k)*STEP
				var f=maxf(0.,-field.get(k,0.))
				var snow=w.climate_at(p)=="snow"
				var wave=.5+.24*sin(p.x*1.29+p.y*.54)+.26*cos(p.y*1.22-p.x*.61)
				var peak=pow(wave,2.8) if snow else sqrt(wave)
				var height=(2.65+peak*3.6 if snow else 2.1+peak*2.36)+.52*sin(p.x*.39+p.y*.51)
				var v=w.at(p)
				v.y=lerpf(v.y-.48,v.y+height,f)
				surface.set_color(Color(f,peak,1. if snow else 0.))
				surface.add_vertex(v)
				ids[k]=ids.size()
			face.append(ids[k])
		for index in [0,1,2,1,3,2]:surface.add_index(face[index])
	surface.generate_normals()
	return surface.commit()
