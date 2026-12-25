extends MeshInstance3D
const Assets=preload("res://game/themes/gallery_assets.gd")
var model_id
var motion_data
var dye
var detailed=false
var clip_name=""
var clip_phase=0.
var last_motion=Vector4.ZERO
var near_mesh
var far_mesh

func build(person,cloth):
	var pair=Assets.lookup(person)
	if pair.size()!=2:return false
	model_id=pair[0]
	motion_data=Assets.library(pair[1])
	far_mesh=Assets.geometry(model_id,false)
	var face=Assets.image(model_id+"-face")
	if not motion_data or not far_mesh or not face:return false
	mesh=far_mesh
	extra_cull_margin=2.4
	dye=Color(cloth)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/themes/medium.gdshader")
	mat.set_shader_parameter("bones",motion_data.atlas)
	mat.set_shader_parameter("paint",Vector3(dye.r,dye.g,dye.b))
	mat.set_shader_parameter("portrait_map",face)
	mat.set_shader_parameter("officer",true)
	var grain=preload("res://game/sculpt.gd").surface_atlas()
	if grain:
		mat.set_shader_parameter("surface_map",grain)
		mat.set_shader_parameter("grain_scale",1.08)
	material_override=mat
	name=model_id
	pose(false,0.,0.,0.,0.)
	return true

func pose(close,t,stride,hit,recoil,action="",progress=0.):
	if close!=detailed:
		detailed=close
		if close and not near_mesh:near_mesh=Assets.geometry(model_id,true)
		mesh=near_mesh if close and near_mesh else far_mesh
	last_motion=Vector4(t,stride,hit,recoil)
	if action=="进击" and motion_data.by_name.has("举剑"):action="举剑"
	if action=="号令" and not motion_data.by_name.has(action):action="进击"
	var looped=not motion_data.by_name.has(action)
	clip_name=("奔跑" if stride>0. else "待机") if looped else action
	var index=motion_data.by_name[clip_name]
	clip_phase=fposmod(t/motion_data.clips[index][1],1.) if looped else clampf(progress,0.,1.)
	material_override.set_shader_parameter("row",index*(motion_data.steps+1.)+motion_data.steps*clip_phase)
