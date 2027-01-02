extends RefCounted
var detailed=false
var use_catalog=true
var rider_scale=Vector3.ONE

func terrain(base):return base
func crown(pine,mode):return preload("res://game/grove.gd").new().make(pine,mode)
func leaves(tint):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/wind.gdshader")
	mat.set_shader_parameter("tint",tint)
	return mat
func rock():return null
func landmark(c,style,near,capital,region,dye,mode):
	return preload("res://game/citadel.gd").new().make(c.type,c.level,style,near,mode)
func fit_city(c,models,_radius):
	return Vector3(-2.61,4.27,-1.47) if c.level==1 else Vector3(0,models[1].mesh.get_aabb().end.y-.19,preload("res://game/themes/han.gd").hall_z(c.level))
func standard(side,dye):
	return preload("res://game/themes/hero_town.gd").new().standard(side,dye)

func setup(w,pack):
	w.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if w.light_mode else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	w.sun.directional_shadow_blend_splits=detailed and not w.light_mode
	w.sun.directional_shadow_max_distance=112.
	w.river_paint.set_shader_parameter("simple",w.light_mode)
	w.sun.shadow_normal_bias=.23 if detailed else .34
	w.life.haze.albedo_color=Color(1,.9,.68,.25) if detailed else Color(1,.95,.84,.14)
	w.env.background_color=Color(pack.sky)
	w.env.ambient_light_color=Color(pack.air)
	w.env.fog_light_color=Color(pack.fog)
	w.ground_paint=terrain(w.classic_ground)

func daylight_at(w,pack,light,eye,distance,weather):
	w.sun.light_color=Color("9caede").lerp(Color("ffefd1"),(light+1)*.5)*Color(pack.sun)
	w.sun.light_energy=(.94+light*.24) if detailed else .65+light*.29
	w.sun.rotation_degrees.x=-39-light*18
	if detailed:
		var daylight=(light+1.)*.5
		w.sun.rotation_degrees.x=-36.-light*10.
		w.sun.rotation_degrees.y=-46.+light*13.
		w.river_paint.set_shader_parameter("hero_day",daylight)
		w.sun.directional_shadow_max_distance=clampf(distance*1.65,46.,88. if w.light_mode else 168.)
		w.env.ambient_light_color=Color(pack.air)*Color("8faae2").lerp(Color("d6e5fa"),daylight)
		w.env.fog_light_color=Color(pack.fog).lerp(Color("dd945a"),.24*(1.-absf(light)))
	else:w.sun.rotation_degrees.y=-38.
	w.env.ambient_light_energy=(.47+light*.055)*pack.ambient
	w.env.fog_density=(.004 if weather=="雾" else .0011)*pack.mist*minf(1,70/maxf(eye.y,1))

func flush(w,parent):
	for k in w.batches:
		var mesh
		if k[1] in ["grain","reed","flowers","tuft","scree","palm"]:
			if not w.crowns.has(k[1]):w.crowns[k[1]]=preload("res://game/themes/field_detail.gd").new().make(k[1])
			mesh=w.crowns[k[1]]
		elif k[1]=="box":mesh=BoxMesh.new()
		elif k[1] in ["pine","leaf"]:
			if not w.crowns.has(k[1]):
				w.crowns[k[1]]=crown(k[1]=="pine",int(w.style_pack.mode))
			mesh=w.crowns[k[1]]
		elif k[1]=="stone" and detailed:
			if not w.crowns.has("crag"):w.crowns.crag=preload("res://game/grove.gd").new().crag()
			mesh=w.crowns.crag
		elif k[1]=="stone":
			mesh=SphereMesh.new()
			mesh.radial_segments=11
			mesh.rings=6
			mesh.height=1
		else:
			mesh=CylinderMesh.new()
			mesh.height=1
			mesh.top_radius=.42
			mesh.radial_segments=8
		var mat
		if w.materials.has(k):mat=w.materials[k]
		elif k[1] in ["grain","reed","flowers","tuft","scree","palm"]:mat=mesh.surface_get_material(0)
		elif k[1] in ["pine","leaf"]:
			mat=leaves(Color(k[0])*Color(w.style_pack.leaves))
		elif detailed and k[1]=="stone":
			mat=rock()
		else:
			mat=StandardMaterial3D.new()
			mat.albedo_color=Color(k[0])
		w.materials[k]=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=w.batches[k].size()
		for j in mm.instance_count:mm.set_instance_transform(j,w.batches[k][j])
		var mi=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.material_override=mat
		if detailed:
			if parent.get_meta("far",false) or k[1] in ["grain","reed","flowers","tuft","scree"] or w.light_mode:
				mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k[1] in ["tuft","scree"]:mi.visibility_range_end=112.
			if k[1] in ["reed","flowers"]:mi.visibility_range_end=105. if w.light_mode else 155.
		parent.add_child(mi)
	w.batches.clear()

func forests(w,key,group,far_zone):
	var sim=w.sim
	if w.muster.is_empty():
		for i in sim.cities:
			var p=sim.point(i)
			var k=w.chunk(p)
			if not w.muster.has(k):w.muster[k]=[]
			w.muster[k].append(p)
	if detailed:w.canopy.attach(w,key,group,not far_zone and not w.light_mode)
	w.rng.seed=319+key.x+key.y*100
	for i in w.zones[key]:
		var t=sim.cells[i]
		if t=="~":continue
		var a=sim.point(i)
		if t=="t" and not far_zone and detailed:
			var field=a+Vector2(-4.4,4.9)
			var clear_plot=not w.staging_area(field) and w.relief(field)>.1
			for other in sim.links[i]:
				if sim.roads.has(sim.edge(i,other)) and Geometry2D.get_closest_point_to_segment(field,a,sim.point(other)).distance_to(field)<3.8:clear_plot=false
			if clear_plot:
				w.part(w.at(field),Vector3.ONE,"crop","grain",.07*sin(i))
		elif t=="t" and not far_zone:
			for j in 11:
				var loc=a+Vector2(-6+j*.57,4.2)
				w.part(w.at(loc)+Vector3.UP*.13,Vector3(.46,.23,4.6),"c69c41" if j%3 else "9c8a39")
		var count=41 if t in ["F","f"] else 15 if t=="m" else 6
		if detailed:
			if t in ["F","f"]:count=19
			if w.light_mode:count=ceili(count*.59)
		for j in (ceili(count*.25) if far_zone else count):
			var b=a+Vector2(w.rng.randf_range(-8,8),w.rng.randf_range(-7.7,7.7))
			var p=w.at(b)
			if i in sim.cities and sim.cities[i].id in w.catalog:continue
			var to_city=b.distance_to(sim.point(sim.by_id.cd))
			if to_city<11:continue
			var local=p.y-w.level(b)
			if local<.08 or (sim.legal(i) and b.distance_to(a)<6.5) or (i in sim.cities and b.distance_to(a)<8):continue
			var road=false
			for other in sim.links[i]:
				if sim.roads.has(sim.edge(i,other)) and Geometry2D.get_closest_point_to_segment(b,a,sim.point(other)).distance_to(b)<2.4:road=true
			if road or w.staging_area(b):continue
			var f=w.rng.randf_range(.65,1.35)
			if sim.terrain_at(i)==3:
				if not far_zone:w.part(p,Vector3.ONE*f,"rush","reed",j)
				continue
			var climate=w.climate_at(b) if detailed else ""
			if climate=="gobi" and local>.56 and local<6.:
				if not far_zone and j%3==0:w.part(p,Vector3(1.7,.82,1.28)*f,"947342","stone",j)
				if j%11!=1:continue
			if climate in ["steppe","plain"] and local<3. and t not in ["F","f"] and j%3!=1:
				if not far_zone and not w.light_mode:w.part(p,Vector3.ONE*f,"grass","tuft",j)
				continue
			if climate=="palm" and local<4.5 and j%3!=0:
				w.part(p,Vector3.ONE*f,"coconut","palm",j*2.4)
				continue
			if far_zone and climate=="snow":
				w.part(p+Vector3.UP*1.94*f,Vector3(2.3,3.6,2.3)*f,"28513c","pine",j)
				continue
			if far_zone:
				w.part(p+Vector3.UP*1.6*f,Vector3(2.4,3.8,2.4)*f,"305b34","leaf")
				continue
			if detailed:
				# Cosmetic undergrowth uses the existing road, city and deployment exclusions.
				# No RNG calls here: the established tree placements must remain stable.
				if not w.light_mode and climate not in ["snow","gobi"]:
					if local<.56 or local>4.2:
						if j%3==0:w.part(p,Vector3.ONE*f,"grit","scree",j*.76)
					elif not (t=="t" and b.x<a.x and b.y>a.y):
						if j%2==0:w.part(p,Vector3.ONE*f,"grass","tuft",j*1.71)
				if local<.56:
					w.part(p,Vector3.ONE*f,"rush","reed",j)
					continue
				if t=="t" and b.x<a.x and b.y>a.y:continue
				if local<4.2 and j%5==2 and climate not in ["snow","gobi"]:
					w.part(p,Vector3.ONE*f,"bloom","flowers",j)
					if j%2==0:w.part(p+Vector3.UP*.35,Vector3(1.7,.98,1.52)*f,"60843b","leaf",j)
					continue
			var wooded=climate in ["green","palm","plain"] and local>4. and j%4!=0
			if (local>8 and not wooded) or j%13==0:
				w.part(p,(Vector3(1.63,.86,1.38) if detailed and local<8 else Vector3(3.8,3.74,3.35) if detailed else Vector3(2.7,1.33,2.1))*f,["888371","756b59","a39a80"][j%3],"stone",j)
				continue
			var pine=local>4.5 or (a.y<300 and j%4!=0) or j%5==1
			if climate=="snow":pine=true
			elif wooded:pine=j%3==1
			elif climate=="palm":pine=false
			w.part(p+Vector3.UP*.68*f,Vector3(.18,1.76,.18)*f,"59422d","trunk")
			if detailed and j%4==0 and climate not in ["snow","gobi"]:
				w.part(p+Vector3(.86,.33,.61),Vector3(1.46,1.18,1.34)*f,"83aa39","leaf",j)
			if detailed:f*=1.18
			if pine:
				w.part(p+Vector3.UP*2.03*f,Vector3(2.28,3.55,2.28)*f,["28513c","345e48","38564a"][j%3],"pine",j)
			else:
				w.part(p+Vector3.UP*1.92*f,Vector3(2.9,2.62,2.88)*f,["557c36","8d9638","60843b","456e40","356644","bb7432" if i%7==0 else "809442"][(i+j)%6],"leaf",j)
	w.flush(group)
