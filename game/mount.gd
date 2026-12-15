extends Node3D
var skeleton=Skeleton3D.new()
var phase=0.0
var bones=[]
var body
var tail
var head
var cape
var banner
var parts={}
static var materials={}
static var ball
static var cube
static var cone
func material(color):
	if not materials.has(color):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.metallic=.57 if color in ["cfa55b","526079","d5c299"] else .04
		mat.roughness=.51
		materials[color]=mat
	return materials[color]
func piece(parent,loc,dim,tint,angle=0.0,mesh=null):
	var node=MeshInstance3D.new()
	node.mesh=mesh if mesh else ball
	node.material_override=material(tint)
	parent.add_child(node)
	node.position=loc
	node.rotation.x=angle
	node.scale=dim
	return node
func joint(n,pos,parent=-1):
	var k=skeleton.get_bone_count()
	skeleton.add_bone(n)
	skeleton.set_bone_parent(k,parent)
	skeleton.set_bone_rest(k,Transform3D(Basis(),pos))
	skeleton.set_bone_pose_position(k,pos)
	var b=BoneAttachment3D.new()
	skeleton.add_child(b)
	b.bone_idx=k
	return b
func build(hero,side,chief):
	if ball==null:
		ball=SphereMesh.new()
		ball.radial_segments=12
		ball.rings=6
		ball.height=1
		cube=BoxMesh.new()
		cone=CylinderMesh.new()
		cone.height=1
		cone.radial_segments=12
		cone.top_radius=.09
	phase=abs(hero.hash()%570)*.01
	var blue=side=="wei"
	var cloth="135ba5" if blue else "116e5a" if side=="wu" else "bd3122"
	var gold="e9b957" if chief else "d5c299"
	var coat=["673825","342427","dcc7a5","904824"][absi(hero.hash())%4]
	var dark="20191a"
	var steel="526079" if blue else "584145"
	add_child(skeleton)
	body=joint("Saddle",Vector3(0,1.41,0))
	piece(body,Vector3.ZERO,Vector3(.92,1.0,2.38),coat)
	for d in [-1,1]:
		piece(body,Vector3(0,.015,.66*d),Vector3(.88,1.08,1.13),coat)
		for s in [-1,1]:
			var upper=joint("Leg"+str(bones.size()),Vector3(.26*s,.0,.76*d),0)
			var lower=joint("Shin"+str(bones.size()),Vector3(0,-.68,.09*d),upper.bone_idx)
			bones.append([upper.bone_idx,lower.bone_idx,s*d,d])
			piece(upper,Vector3(0,-.26,.04*d),Vector3(.37,1.02,.49),coat,d*-.14)
			piece(lower,Vector3(0,-.32,0),Vector3(.185,.83,.206),coat)
			piece(lower,Vector3(0,-.54,.01),Vector3(.172,.22,.171),"e3d0af")
			piece(lower,Vector3(0,-.66,.04),Vector3(.22,.19,.29),dark)
	tail=joint("Tail",Vector3(0,.21,-1.04),0)
	piece(tail,Vector3(0,-.59,-.33),Vector3(.29,1.46,.38),dark,.48)
	head=joint("Neck",Vector3(0,.17,.69),0)
	piece(head,Vector3(0,.39,.3),Vector3(.63,1.44,.73),coat,.53)
	piece(head,Vector3(0,.62,.09),Vector3(.36,1.37,.37),dark,.54)
	piece(head,Vector3(0,.87,.72),Vector3(.54,.62,1.04),coat,.52)
	piece(head,Vector3(0,.64,1.08),Vector3(.405,.36,.39),dark)
	piece(head,Vector3(0,.73,.97),Vector3(.446,.43,.104),gold,.55)
	for d in [-1,1]:
		piece(head,Vector3(.133*d,1.25,.54),Vector3(.13,.39,.15),coat,.2,cone)
		piece(head,Vector3(.239*d,.96,.81),Vector3(.086,.086,.101),"101010")
		piece(head,Vector3(.226*d,.78,.48),Vector3(.043,.048,1.08),dark,.19,cube)
		piece(body,Vector3(.424*d,.08,-.14),Vector3(.095,.77,1.28),cloth,0,cube)
		piece(body,Vector3(.434*d,-.28,-.14),Vector3(.095,.08,1.32),gold,0,cube)
		piece(body,Vector3(.43*d,.48,.13),Vector3(.39,.44,.87),steel,.52)
		piece(body,Vector3(.51*d,.029,.39),Vector3(.28,.91,.32),dark,.08)
		piece(body,Vector3(.52*d,-.32,.53),Vector3(.24,.25,.51),dark)
		piece(body,Vector3(.51*d,-.37,.48),Vector3(.273,.079,.49),gold,0,cube)
	piece(body,Vector3(0,1.02,0),Vector3(.86,1.31,.66),steel)
	for i in 6:piece(body,Vector3(0,.72+.114*i,0),Vector3(.836,.101,.68),gold if i==0 else "293443")
	for d in [-1,1]:
		piece(body,Vector3(.43*d,1.11,.09),Vector3(.34,.82,.37),cloth,.02)
		piece(body,Vector3(.439*d,1.371,.019),Vector3(.51,.35,.58),gold)
		piece(body,Vector3(.447*d,1.278,.032),Vector3(.537,.28,.598),steel)
		piece(body,Vector3(.39*d,.959,.398),Vector3(.28,.29,.75),steel,-.24)
		piece(body,Vector3(.34*d,1.03,.692),Vector3(.236,.24,.24),gold)
	piece(body,Vector3(0,1.5,0),Vector3(.84,.267,.78),cloth)
	piece(body,Vector3(0,1.79,.06),Vector3(.549,.67,.56),"d89f71")
	piece(body,Vector3(0,1.54,.281),Vector3(.43,.49,.23),dark,-.36)
	piece(body,Vector3(0,1.814,.33),Vector3(.374,.056,.048),dark,0,cube)
	piece(body,Vector3(0,2,0),Vector3(.784,.61,.8),steel)
	piece(body,Vector3(0,1.922,0),Vector3(.826,.115,.85),gold)
	piece(body,Vector3(0,2.304,0),Vector3(.235,.418,.24),gold,0,cone)
	for d in [-1,1]:
		var feather=piece(body,Vector3(.084*d,2.494,-.29),Vector3(.142,.29,.93),cloth,.26)
		feather.rotation.y=d*.27
	cape=joint("Cape",Vector3(0,1.449,-.24),0)
	piece(cape,Vector3(0,-.743,-.281),Vector3(1.01,1.67,.087),cloth,.36,cube)
	piece(cape,Vector3(0,-1.473,-.56),Vector3(1.042,.09,.1),gold,.36,cube)
	if chief:
		piece(body,Vector3(-.6,1.53,-.566),Vector3(.058,3.73,.06),dark,0,cube)
		piece(body,Vector3(-.6,3.46,-.566),Vector3(.177,.34,.17),gold,0,cone)
		banner=joint("Standard",Vector3(-.6,3.3,-.566),0)
		piece(banner,Vector3(-.48,-.436,0),Vector3(1,.87,.043),cloth,0,cube)
		for d in [0,-.85,-.67]:piece(banner,Vector3(-.48,d,0),Vector3(1,.048,.053),gold,0,cube)
		piece(banner,Vector3(-.48,-.336,0),Vector3(.29,.29,.06),gold,0,cube).rotation.z=.785
func animate(t,walking):
	var f=t*10.7+phase
	var a=1.0 if walking else 0.0
	skeleton.set_bone_pose_position(0,Vector3(0,1.41+sin(t*2+phase)*.017+cos(f*2)*a*.078,0))
	for leg in bones:
		skeleton.set_bone_pose_rotation(leg[0],Quaternion(Vector3.RIGHT,leg[2]*sin(f)*a*.59))
		skeleton.set_bone_pose_rotation(leg[1],Quaternion(Vector3.RIGHT,maxf(0,leg[2]*cos(f))*.76*a))
	skeleton.set_bone_pose_rotation(head.bone_idx,Quaternion(Vector3.RIGHT,sin(t*2+phase)*.04+a*cos(f)*.15))
	skeleton.set_bone_pose_rotation(tail.bone_idx,Quaternion(Vector3.UP,sin(t*3+phase)*.42))
	skeleton.set_bone_pose_rotation(cape.bone_idx,Quaternion(Vector3.RIGHT,.26+.49*a+sin(t*5+phase)*.115))
	if banner:skeleton.set_bone_pose_rotation(banner.bone_idx,Quaternion(Vector3.UP,.26+.29*sin(t*4+phase)))
