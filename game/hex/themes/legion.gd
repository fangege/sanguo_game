extends RefCounted
const Form=preload("res://game/sculpt.gd")
const GOLD="dda755"
const DARK="262737"

# Ranks are local to a single hex. +Z faces the target even when the unit turns.
static func ranks(kind):
	var out=[]
	match kind:
		0:
			for i in 12:
				var v=Vector2.from_angle(2.4*i)*sqrt(i)*.59
				out.append(Vector3(v.x,0,v.y))
		1,2:
			for row in 4:
				for col in 4:
					var z=1.5-row+(.32-.22*absf(1.5-col) if kind==1 else 0.)
					out.append(Vector3((col-1.5)*1.03,0,z))
		3:
			for row in 3:
				for col in 5-row%2:
					out.append(Vector3((col-2.+.5*(row%2))*.94,0,(1.-row)*1.36))
		4:
			for row in 3:
				for col in row+1:
					out.append(Vector3((col-row*.5)*1.87,0,(1.-row)*1.72))
		5:
			for row in [-1.,1.]:
				for col in [-1.,0.,1.]:
					out.append(Vector3(col*1.52,0,row*1.26-.22*absf(col)))
		6:return [Vector3(-1.37,0,-.72),Vector3(1.37,0,.62)]
	return out

# Merge the extra pieces into the shared articulated meshes, not extra nodes per soldier.
static func attach(source,trim):
	var data=source.surface_get_arrays(0)
	var start=data[Mesh.ARRAY_VERTEX].size()
	data[Mesh.ARRAY_TANGENT]=null
	for key in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR]:
		var values=data[key]
		if key==Mesh.ARRAY_VERTEX:values.append_array(trim.vertices)
		elif key==Mesh.ARRAY_NORMAL:values.append_array(trim.normals)
		else:values.append_array(trim.colors)
		data[key]=values
	var ids=data[Mesh.ARRAY_INDEX]
	for index in trim.indices:ids.append(start+index)
	data[Mesh.ARRAY_INDEX]=ids
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	model.surface_set_material(0,source.surface_get_material(0))
	return model

static func equip(parts,k,cloth):
	if k==0:return
	var coat=Form.new()
	if k==3:
		coat.loft([[1.51,.355,.36],[1.56,.31,.29],[1.76,.09,.09]],"937247",9)
		coat.loft([[1.51,.37,.37],[1.545,.365,.365]],cloth,9)
	else:
		var plume=Color(cloth).lightened(.24) if k!=5 else Color("d4a24a")
		coat.bar(Vector3(0,1.72,0),Vector3(0,2.03,-.22),.093,plume,.142)
		coat.bar(Vector3(0,2.03,-.22),Vector3(0,1.78,-.64),.139,plume,.014)
		for d in [-1,1]:
			coat.bar(Vector3(.24*d,1.26,.01),Vector3(.417*d,1.23,.015),.18,DARK,.125,8)
			coat.bar(Vector3(.405*d,1.23,.015),Vector3(.429*d,1.22,.015),.14,GOLD,.13,8)
		if k==1:
			coat.block(Vector3(.245,.99,.518),Vector3(.73,1.06,.104),DARK)
			coat.block(Vector3(.245,.99,.58),Vector3(.652,.97,.035),cloth)
			for d in [-1,1]:
				coat.block(Vector3(.245+d*.346,.99,.62),Vector3(.044,1.04,.046),GOLD)
				coat.block(Vector3(.245,.99+d*.49,.62),Vector3(.71,.052,.046),GOLD)
			coat.bar(Vector3(.245,.99,.611),Vector3(.245,.99,.743),.185,GOLD,.078,8)
	parts[0]=attach(parts[0],coat)
	if k in [4,5]:
		var tack=Form.new()
		for side in [-1,1]:
			var x=side*(.5 if k==5 else .403)
			var a=Vector3(x,.21,-.72)
			var z=Vector3(x,.21,.39)
			var drop=Vector3(side*.018,-.56,-.08)
			tack.quad(a,z,z+drop,a+drop,cloth)
			tack.bar(a+drop,z+drop,.035,GOLD)
			for j in 5:
				var v=a.lerp(z,.1+.2*j)+drop
				tack.bar(v,v+Vector3(0,-.16,0),.036,GOLD,.012)
		parts[2]=attach(parts[2],tack)
	if k in [2,4,5]:
		var lance=Form.new()
		lance.frame.origin=-parts[4]
		var a=Vector3(-.27,1.05,.4)
		var b=Vector3(-.27,3.18,1.31) if k==2 else Vector3(-.27,2.31,1.87)
		lance.bar(a,b,.047,"593f28",.035)
		lance.bar(b,b+(b-a).normalized()*.52,.10,"e8e9de",.003)
		lance.quad(b,b+Vector3(0,-.26,-.12),b+Vector3(.06,-.47,-.77),b+Vector3(.05,-.17,-.54),cloth)
		parts[3]=attach(parts[3],lance)
