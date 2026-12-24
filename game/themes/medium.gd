extends MultiMeshInstance3D
# One instanced batch per rank. Both LODs share the same paint and motion groups.
const SURFACE=preload("res://game/themes/medium.gdshader")
const COUNTS=[15836,18674,16188,15596,21355,24693,27853]
static var cache={}
var role=-1
var detailed=false
var near_mesh
var far_mesh
var last_motion=Vector4.ZERO
var dye

static func read_mesh(k,level):
	var path="res://game/themes/medium_%d_%s.bin"%[k,level]
	if cache.has(path):return cache[path]
	if not FileAccess.file_exists(path):return null
	var raw=FileAccess.get_file_as_bytes(path)
	if raw.size()<12 or raw.slice(0,4).get_string_from_ascii()!="ERA1":return null
	var n=raw.decode_u32(4)
	var m=raw.decode_u32(8)
	if n<3 or m<3 or m%3 or raw.size()!=12+n*36+m*4:return null
	if level=="near" and m!=COUNTS[k]*3:return null
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var pos=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var uv=PackedVector2Array()
	pos.resize(n)
	normals.resize(n)
	colors.resize(n)
	uv.resize(n)
	for i in n:
		var v=12+i*12
		var w=v+12*n
		var c=12+n*24+i*4
		var u=12+n*28+i*8
		pos[i]=Vector3(raw.decode_float(v),raw.decode_float(v+4),raw.decode_float(v+8))
		normals[i]=Vector3(raw.decode_float(w),raw.decode_float(w+4),raw.decode_float(w+8))
		colors[i]=Color8(raw[c],raw[c+1],raw[c+2],raw[c+3])
		uv[i]=Vector2(raw.decode_float(u),raw.decode_float(u+4))
	a[Mesh.ARRAY_VERTEX]=pos
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=raw.slice(12+36*n).to_int32_array()
	for index in a[Mesh.ARRAY_INDEX]:
		if index<0 or index>=n:return null
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	model.resource_name="HEX-%03d-%s"%[43+k,level]
	cache[path]=model
	return model

func build(k,slots,factor,cloth):
	near_mesh=read_mesh(k,"near")
	if near_mesh==null:return false
	far_mesh=read_mesh(k,"far")
	if far_mesh==null:far_mesh=near_mesh
	role=k
	dye=Color(cloth)
	name="Medium_%03d"%(43+k)
	var mat=ShaderMaterial.new()
	mat.shader=SURFACE
	mat.set_shader_parameter("kind",k)
	mat.set_shader_parameter("paint",Vector3(dye.r,dye.g,dye.b))
	material_override=mat
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.use_colors=true
	batch.instance_count=slots.size()
	batch.mesh=far_mesh
	for i in slots.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),slots[i]))
		batch.set_instance_color(i,Color.WHITE)
		batch.set_instance_custom_data(i,Color(float(i)/16.,0,0,1))
	multimesh=batch
	extra_cull_margin=1.3
	return true

func pose(close,t,stride,hit,recoil,unloaded=false):
	if detailed!=close:
		detailed=close
		multimesh.mesh=near_mesh if close else far_mesh
	last_motion=Vector4(t,stride,hit,recoil)
	material_override.set_shader_parameter("motion",last_motion)
	if role==6:material_override.set_shader_parameter("released",unloaded)
