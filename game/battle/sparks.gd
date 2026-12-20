extends MultiMeshInstance3D
# A single pool for airborne fragments. Derive poses from battle time so pause freezes the scene.
const CAP=720
var used=0
func _init():
	var shape=SphereMesh.new()
	shape.radial_segments=6
	shape.rings=3
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shape.material=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=shape
	multimesh.instance_count=CAP
	multimesh.visible_instance_count=0
func mote(p,tint,r,v):
	if used>=CAP:return
	var b=Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(r,v.length(),r))
	multimesh.set_instance_transform(used,Transform3D(b,p))
	multimesh.set_instance_color(used,tint)
	used+=1
func update_field(f):
	used=0
	var m=f.battle
	for p in m.pulses:
		var t=clampf(1.-p[2]/.85,0.,1.)
		var effect=p[4]
		var n=36 if p.size()>5 else 12
		for i in n:
			var a=TAU*i*.381966
			var d=Vector3(cos(a),0,sin(a))
			var u=fmod(.618*i+t,1.)
			var origin=f.pt(p[0],.2)
			var radius=p[3]*(.2+.78*float(i%9)/8.)
			var fade=sin(PI*t)*(.6+.4*u)
			if fade<.01:continue
			match effect:
				"火海","火计":
					mote(origin+d*radius+Vector3.UP*(.2+u*3.),Color("ff7125").lerp(Color("ffec91"),1.-u),.44*fade,Vector3.UP*(.5+fade))
				"风暴","阵缚","洪流":
					var arc=d.rotated(Vector3.UP,t*5.)
					mote(origin+arc*radius+Vector3.UP*(.3+u*2.5),Color("8eeaff"),.19*fade,arc.cross(Vector3.UP)*1.14+Vector3.UP*.48)
				"箭雨","点射":
					mote(origin+d*radius*.68+Vector3.UP*(1.-u)*8.,Color("ffedb9"),.095*fade,Vector3(.36,-1.2,0))
				"上马":
					mote(origin+d*radius*t+Vector3.UP*.46*t,Color("c7a670"),.29*fade,d*.41)
				"破门":
					mote(origin+d*radius*t+Vector3.UP*12.*t*(1.-t),Color("ae8960") if i%2 else Color("ffcc79"),.42*fade,d*.36+Vector3.UP*.23)
				_:
					if effect in m.talents.SELF:
						mote(origin+d*radius*.8+Vector3.UP*t*3.,Color("80ffd1"),.16*fade,Vector3.UP*(.5+fade))
					else:
						mote(origin+d*radius*t+Vector3.UP*.56,Color("ffc876"),.16*fade,d*.9)
	for u in m.live:
		if u.flash<=0 or not u.active or u.fallen>.12:continue
		for j in 4:
			var d=Vector3(sin(j*2.+u.id),.63,cos(j*2.+u.id))
			mote(f.pt(u.p,1.)+d*(1.-u.flash*6.),Color("ffdfa2"),.084,d*.34)
	multimesh.visible_instance_count=used
