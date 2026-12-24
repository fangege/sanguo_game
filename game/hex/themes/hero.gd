extends "res://game/hex/themes/jade.gd"
# Preserve the legacy kit as a per-role fallback for missing private assets.
const METAL=preload("res://game/hex/themes/guard.gdshader")
const ELBOW=Vector3(.419,.98,.127)
const INFANTRY_PIVOT=Vector3(0,1.285,0)
const KIT_NAMES={0:"militia",1:"shield",2:"spear",3:"crossbow",5:"knight"}
var steel=ShaderMaterial.new()

func _init():
	steel.shader=METAL
	dyes=["245bce","db192e"]
	flags=dyes.duplicate()
	figure_scale[1]=.78
	figure_scale[3]=.77
	figure_scale[5]=.78

func equip(parts,kind,side):
	if not KIT_NAMES.has(kind):
		super.equip(parts,kind,side)
		return
	var tag=KIT_NAMES[kind]
	var kit=[null,null,null,null,INFANTRY_PIVOT if kind in [0,2,3] else ELBOW]
	var names=[tag+"_body",tag+"_leg","horse" if kind==5 else "",tag+"_arm"]
	for i in names.size():
		if names[i].is_empty():continue
		var path="res://game/hex/themes/guard_"+names[i]+".res"
		var source=load(path) if ResourceLoader.exists(path) else null
		if not source is ArrayMesh or source.get_surface_count()!=1:
			super.equip(parts,kind,side)
			return
		var data=source.surface_get_arrays(0)
		var colors=data[Mesh.ARRAY_COLOR]
		# Alpha identifies painted cloth, metal or leather. Only cloth takes team dye.
		for j in colors.size():
			var c=colors[j]
			if c.a>.48 and c.a<.75:
				var dye=Color(dyes[side])*clampf(c.r/.859,0.,1.)
				dye.a=c.a
				colors[j]=dye
		data[Mesh.ARRAY_COLOR]=colors
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,steel)
		mesh.resource_name=names[i]
		kit[i]=mesh
	if kind in [0,2,3]:kit[0].set_meta("infantry_rig",true)
	if kind==1:kit[0].set_meta("shield_bash",true)
	if kind==5:kit[0].set_meta("integrated_boots",true)
	parts.assign(kit)

func medium_rank(k,side):
	var rank=preload("res://game/themes/medium.gd").new()
	var slots=[Vector3.ZERO] if k==6 else ranks(k)
	if rank.build(k,slots,figure_scale[k],dyes[side]):return rank
	rank.free()
	return null
