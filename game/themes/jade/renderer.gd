extends "res://game/themes/standard_renderer.gd"
const Craft=preload("res://game/themes/jade/craft.gd")
static var district_map
static var sites={}
var models={}

func _init():
	detailed=true
	rider_scale=Vector3(.94,.95,.94)

func terrain(base):
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://game/themes/jade/land.gdshader")
	paint.set_shader_parameter("tiles",preload("res://art/hero_atlas.webp"))
	paint.set_shader_parameter("roads",preload("res://art/hero_paths.png"))
	paint.set_shader_parameter("details",base.get_shader_parameter("detail_map"))
	paint.set_shader_parameter("districts",district_map)
	paint.set_shader_parameter("ground_types",base.get_shader_parameter("ground_types"))
	return paint

func setup(w,pack):
	if not district_map:
		var image=Image.new()
		var result=image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://game/themes/jade/districts.bin"))
		if result!=OK:
			push_error("Invalid jade map")
			return
		image.generate_mipmaps()
		district_map=ImageTexture.create_from_image(image)
		var data=FileAccess.get_file_as_bytes("res://game/themes/jade/sites.bin")
		for i in range(0,data.size(),7):
			var p=(Vector2(data.decode_u16(i),data.decode_u16(i+2))*.125-Vector2(36,36))*.375
			var key=w.chunk(p)
			if not sites.has(key):sites[key]=[]
			sites[key].append([p,int(data[i+4]),data[i+5]/85.,data[i+6]/40.])
	super.setup(w,pack)
	w.sun.shadow_normal_bias=.17

func daylight_at(w,pack,light,eye,distance,weather):
	super.daylight_at(w,pack,light,eye,distance,weather)
	var day=(light+1.)*.5
	w.sun.rotation_degrees=Vector3(-26.-day*16.,-63.+18.*day,0)
	w.sun.light_color=Color("abbffb").lerp(Color("ffebc9"),day)*Color(pack.sun)
	w.sun.light_energy=.78+.49*day
	w.env.ambient_light_color=Color("a7bce1").lerp(Color("b6d5e8"),day)*Color(pack.air)
	w.env.ambient_light_energy=(.50+.095*day)*pack.ambient
	if weather!="雾":
		w.env.fog_light_color=Color("acd6cf").lerp(Color("a8c7db"),1.-day)
		w.env.fog_density=.00084*pack.mist*minf(1.,100./maxf(eye.y,1.))
	w.sun.directional_shadow_max_distance=clampf(distance*1.73,44.,96. if w.light_mode else 207.)

const Ward=preload("res://game/themes/jade/wards.gd")
func province(w,p):
	var climate=w.climate_at(p)
	if climate=="green" and p.y>365.:return "basin" if p.x<590. else "river"
	return climate

func fit_city(c,models,radius):
	if models[1].mesh.has_meta("mast"):return models[1].mesh.get_meta("mast")
	return super.fit_city(c,models,radius)

func landmark(c,style,near,capital,_region,_dye,_mode):
	if c.type=="city":return Ward.new().assemble(c,near,capital,_region)
	return preload("res://game/themes/han.gd").new().make(c,near,capital,_region,_dye,false)

# Extend the foot of each spur into sloping ground. Fold neighbouring
# ridges to a common direction near the base while varying the crest.
func spur(kind,reduced):
	var seed_mesh=preload("res://game/themes/scroll/peaks.gd").new().build(kind-13,reduced)
	var a=seed_mesh.surface_get_arrays(0)
	var v=a[Mesh.ARRAY_VERTEX]
	for j in v.size():
		var pt=v[j]
		var t=clampf(pt.y,0.,1.)
		var fault=.092*sin(pt.x*6.+pt.z*3.+kind)+.06*cos(pt.z*8.+kind)
		pt.y+=fault*(.48+t*.44)
		pt.x+=.18*t*(kind-14)+.067*sin(pt.z*5.)*t
		pt.z*=.83+.18*t
		if pt.y<-.62:pt.y-=3.4
		v[j]=pt
	a[Mesh.ARRAY_VERTEX]=v
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

func rock():
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/themes/hero_rock.gdshader")
	mat.set_shader_parameter("atlas",preload("res://art/hero_atlas.webp"))
	return mat

const South=preload("res://game/themes/jade/south.gd")
var south=South.new()
var placements={}
func forests(w,key,group,far_zone):
	if w.muster.is_empty():
		for i in w.sim.cities:
			var p=w.sim.point(i)
			var k=w.chunk(p)
			if not w.muster.has(k):w.muster[k]=[]
			w.muster[k].append(p)
	if not far_zone and not w.light_mode:
		for i in w.zones.get(key,[]):
			if w.sim.terrain_at(i)!=3:continue
			var center=w.sim.point(i)
			for j in 14:
				var p=center+Vector2.from_angle(j*2.4)*(5.74+1.99*sin(i+j*1.26))
				if w.staging_area(p) or w.relief(p)<.08:continue
				var safe=true
				for n in w.sim.links[i]:
					if w.sim.roads.has(w.sim.edge(i,n)) and Geometry2D.get_closest_point_to_segment(p,center,w.sim.point(n)).distance_to(p)<3.:safe=false
				if safe:
					var size=1.16+.36*cos(j+i)
					w.part(w.at(p),Vector3(size,1.21*size,size),"rush","reed",j)
	w.flush(group)
	var buckets={}
	var reduced=far_zone or w.light_mode
	var slot=Vector3i(key.x,key.y,int(reduced))
	if placements.has(slot):buckets=placements[slot]
	else:
		var valley=south.ready(w)
		if valley:south.peaks(w,key,buckets,reduced)
		for entry in sites.get(key,[]):
			var kind=entry[1]
			if kind>=13:continue
			if reduced and kind in [7,8,9]:continue
			if reduced and kind<6 and entry[2]<.85:continue
			var point=entry[0]
			var pos=w.at(point)
			var local=pos.y-w.level(point)
			if local<.04 or w.staging_area(point) or w.sim.terrain_at(w.sim.nearest(point))==3:continue
			if kind>=10 and local<.4:continue
			if valley and south.replace_site(w,buckets,entry,pos,reduced):continue
			if not buckets.has(kind):buckets[kind]=[]
			var f=entry[2]
			var size=Vector3.ONE*f
			if kind<=4:
				size*=Vector3(1.42,1.27,1.42)
				pos.y-=.13*f
			if kind==6:
				if local<3.:size*=Vector3(.68,.32,.68)
				else:
					size*=Vector3(.97,.46+.15*sin(point.x),.98)
					pos.y-=.53*f
			if kind>=10:pos.y+=.045
			buckets[kind].append(Transform3D(Basis(Vector3.UP,entry[3]).scaled_local(size),pos))
		placements[slot]=buckets
	for kind in buckets:
		var id=kind+int(reduced)*32
		if not models.has(id):
			if kind in [13,14,15]:
				models[id]=spur(kind,reduced)
			else:
				models[id]=south.mesh(kind,reduced) if kind>=South.FIRST else Craft.new().make_piece(kind,reduced)
			if kind in [6,13,14,15]:
				var ridges=ShaderMaterial.new()
				ridges.shader=preload("res://game/themes/jade/ridge.gdshader")
				ridges.set_shader_parameter("details",w.classic_ground.get_shader_parameter("detail_map"))
				models[id].surface_set_material(0,ridges)
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=models[id]
		mm.instance_count=buckets[kind].size()
		for j in mm.instance_count:mm.set_instance_transform(j,buckets[kind][j])
		var stand=MultiMeshInstance3D.new()
		stand.name="Jade_"+str(kind)
		stand.multimesh=mm
		if kind>=South.FIRST:
			stand.name="Qingxi_"+str(kind-South.FIRST)
			stand.material_override=south.paint
		if DisplayServer.get_name()=="headless":stand.set_meta("placements",buckets[kind])
		var undergrowth=kind in [7,8,9,South.FIRST+8,South.FIRST+9]
		if reduced or undergrowth:stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if undergrowth:stand.visibility_range_end=121.
		elif kind in [6,South.FIRST+7]:stand.visibility_range_end=224.
		group.add_child(stand)
