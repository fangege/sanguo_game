extends "res://game/themes/standard_renderer.gd"
func _init():
	detailed=true
	use_catalog=false
	rider_scale=Vector3(1.19,1.09,1.14)

func terrain(base):
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://game/themes/hero_land.gdshader")
	paint.set_shader_parameter("atlas",preload("res://art/hero_atlas.webp"))
	paint.set_shader_parameter("paths",preload("res://art/hero_paths.png"))
	paint.set_shader_parameter("detail_map",base.get_shader_parameter("detail_map"))
	paint.set_shader_parameter("ground_types",base.get_shader_parameter("ground_types"))
	return paint

func crown(pine,mode):return preload("res://game/themes/hero_crown.gd").new().make(pine)
func leaves(tint):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/themes/hero_leaf.gdshader")
	mat.set_shader_parameter("sprays",preload("res://art/hero_boughs.webp"))
	mat.set_shader_parameter("tint",tint)
	return mat

func rock():
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/themes/hero_rock.gdshader")
	mat.set_shader_parameter("atlas",preload("res://art/hero_atlas.webp"))
	return mat

# Capital pair and fallback for towns without a private tier mesh.
const NEAR="res://game/themes/chique135_near.res"
const FAR="res://game/themes/chique135_far.res"
var chique=[]

func city_pair():
	if chique.is_empty():
		chique=[null,null]
		if ResourceLoader.exists(NEAR) and ResourceLoader.exists(FAR):
			var close=load(NEAR)
			var distant=load(FAR)
			if close is ArrayMesh and distant is ArrayMesh:
				chique=[close,distant]
	return chique

func fit_city(c,models,radius):
	var id=models[1].mesh.get_meta("model_id","")
	if not id.begins_with("MAP-13"):return super.fit_city(c,models,radius)
	var bounds=models[1].mesh.get_aabb()
	var factor=.78*radius/(bounds.size.x*.5)
	for node in [models[1],models[2]]:
		node.scale=Vector3.ONE*factor
		node.position.y=.12
	# Local +Z points out the gate. Attach the live standard to the central spire.
	var mast={"MAP-131":-.70,"MAP-132":-.79,"MAP-133":-.88,"MAP-134":-.96}.get(id,-1.055)
	return Vector3(0,bounds.end.y-.22,mast)*factor+Vector3.UP*.12

func landmark(c,style,near,capital,region,dye,mode):
	if c.type=="city":
		var mesh=city_pair()[0 if near else 1]
		if mesh!=null:return mesh
	return preload("res://game/themes/han.gd").new().make(c,near,capital,region,dye,true)
