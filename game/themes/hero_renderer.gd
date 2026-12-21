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

func landmark(c,style,near,capital,region,dye,mode):
	return preload("res://game/themes/han.gd").new().make(c,near,capital,region,dye,true)
