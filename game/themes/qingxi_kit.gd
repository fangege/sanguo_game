extends RefCounted
# Shared by the strategic map and the southern battlefield.
const KIT="res://game/hex/qingxi.bin"
const LEAVES=preload("res://game/hex/themes/qingxi_grove.gdshader")
static var models=[]

static func available():
	if not models.is_empty():return true
	if not FileAccess.file_exists(KIT):return false
	var f=FileAccess.open(KIT,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="QX01" or f.get_32()!=10:return false
	var parsed=[]
	for i in 10:
		var nv=f.get_32()
		var ni=f.get_32()
		if nv<3 or ni<3 or ni%3!=0 or ni%3 or f.get_position()+48*nv+4*ni>f.get_length():return false
		var data=f.get_buffer(48*nv).to_float32_array()
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		var pos=PackedVector3Array()
		var normals=PackedVector3Array()
		var colors=PackedColorArray()
		var uv=PackedVector2Array()
		for j in range(0,data.size(),12):
			pos.append(Vector3(data[j],data[j+1],data[j+2]))
			normals.append(Vector3(data[j+3],data[j+4],data[j+5]))
			colors.append(Color(data[j+6],data[j+7],data[j+8],data[j+9]))
			uv.append(Vector2(data[j+10],data[j+11]))
		a[0]=pos
		a[1]=normals
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_TEX_UV]=uv
		var indices=f.get_buffer(4*ni).to_int32_array()
		for index in indices:
			if index<0 or index>=nv:return false
		a[Mesh.ARRAY_INDEX]=indices
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		parsed.append(mesh)
	models=parsed
	return true
