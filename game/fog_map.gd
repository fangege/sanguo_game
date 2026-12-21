extends RefCounted

# One soft-edged mask for the terrain, atlas and minimap. Repaint only
# when a source changes cells. Unit/city visibility uses exact hexes.
var texture:ImageTexture
var revision=-1
var veil:MeshInstance3D

func update(w):
	var s=w.sim
	if veil:veil.visible=s.sight.enabled
	if not s.sight.enabled or revision==s.sight.revision:return
	revision=s.sight.revision
	var mask=Image.create(s.w*2,s.h,false,Image.FORMAT_RGBA8)
	mask.fill(Color("0b182bae"))
	for p in s.sight.lit:
		var y=int(p/s.w)
		var x=2*(p%s.w)+(y%2)
		mask.set_pixel(x,y,Color("0b182b00"))
		if x+1<mask.get_width():mask.set_pixel(x+1,y,Color("0b182b00"))
	if texture:texture.update(mask)
	else:
		texture=ImageTexture.create_from_image(mask)
		build(w)

func build(w):
	var s=w.sim
	veil=MeshInstance3D.new()
	veil.name="FogOfWar"
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_repeat=false
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.albedo_texture=texture
	mat.render_priority=8
	veil.material_override=mat
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var indices=PackedInt32Array()
	var stride=s.w+3
	for y in range(-1,s.h+2):
		for x in range(-1,s.w+2):
			var i=vertices.size()
			var pt=Vector2(x*s.STEP,y*s.DZ)
			vertices.append(w.at(pt))
			uv.append(Vector2((x+.5)/s.w,(y+.5)/s.h))
			if x<=s.w and y<=s.h:
				indices.append_array(PackedInt32Array([i,i+1,i+stride,i+1,i+stride+1,i+stride]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	veil.mesh=ArrayMesh.new()
	veil.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	w.add_child(veil)

func overlay(h,area):
	if h.s.sight.enabled and texture:h.draw_texture_rect(texture,area,false)
