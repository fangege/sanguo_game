extends "res://game/hex/themes/landscape.gd"

func rock_shader():return preload("res://game/hex/themes/azurite.gdshader")

# Swept rounded ridges, with smaller spurs at the foot. Colour carries the
# relative altitude, including on the smaller peaks and instanced silhouettes.
func ridge():
	var q=Craft.new()
	for i in 9:
		var angle=2.4*i
		var d=sqrt(i)*1.01
		var h=(9.44-d*2.04)*rng.randf_range(.81,1.14)
		var r=2.66-d*.29
		q.frame=Transform3D(Basis(Vector3.UP,angle),Vector3(cos(angle)*d,0,sin(angle)*d))
		var rings=[]
		for j in 14:
			var f=j/13.
			var width=r*(pow(1.-f,.49)+.43*pow(1.-f,4.)+.034*sin(12.*f))
			rings.append([lerpf(-.68,h,f),width,width*.83,.47*sin(f*4.),r*(.34*f+.135*sin(f*6.))])
		var first=q.vertices.size()
		q.loft(rings,"ffffff",20)
		for j in range(first,q.vertices.size()):
			var p=q.vertices[j]
			p.y+=.18*sin(p.x*3.+p.z*2.4)+.47*sin(p.x*1.37+p.z*.93)
			q.vertices[j]=p
			q.colors[j]=Color(clampf(p.y/h,0.,1.),i*.08,0.)
	return q.mesh()

func canopy(kind):
	var tree=super.canopy(kind)
	var colors=[["363c28","44563a","778052"],["293c33","456446","86865c"],["613618","9c6130","cc9454"],["243e35","345442","647154"]][kind]
	var a=tree.surface_get_arrays(0)
	var ink=a[Mesh.ARRAY_COLOR]
	for j in ink.size():
		var tone=ink[j].get_luminance()
		ink[j]=Color(colors[0]).lerp(Color(colors[1]),smoothstep(.05,.34,tone)).lerp(Color(colors[2]),smoothstep(.34,.62,tone))
	a[Mesh.ARRAY_COLOR]=ink
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	result.surface_set_material(0,tree.surface_get_material(0))
	return result
