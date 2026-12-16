extends Node3D
var skeleton=Skeleton3D.new()
var phase=0.0
var bones=[]
var body
var tail
var head
var cape
var banner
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
const Form=preload("res://game/sculpt.gd")
const leather="442725"
const ink="231e21"
const gold="ecc279"
var hand
var seat
static var finishes={}
func finish(node,kind):
	if not finishes.has(kind):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://game/themes/hero_rider.gdshader")
		mat.set_shader_parameter("metal",1. if kind=="steel" else 0.)
		mat.set_shader_parameter("fur",1. if kind=="coat" else 0.)
		finishes[kind]=mat
	node.material_override=finishes[kind]

func ornaments(cloth,chief):
	var crest=Form.new()
	var barding=Form.new()
	var brow=Form.new()
	var scale_color="72839b" if chief else "4c586e"
	for s in [-1,1]:
		# Overlapping lames on the skirt, following the seated thighs.
		for i in 5:
			var u=i*.221
			var a=Vector3(s*.36*sin(u),.31,.282*cos(u))
			var b=Vector3(s*.36*sin(u+.21),.31,.282*cos(u+.21))
			var end=Vector3(s*.069,-.37,.063)
			crest.quad(a,b,b+end,a+end,scale_color if i%2 else cloth)
			crest.bar(a+end,b+end,.014,gold)
		for j in 4:
			var top=Vector3(s*(.29-j*.024),1.53+.071*j,.02)
			var tip=top+Vector3(s*.131,.094,-.25)
			crest.bar(top,tip,.045,gold,.009)
		# Embossed cheek pieces, stitched noseband and an arched brow guard.
		var eye=Vector3(s*.175,.8,.708)
		brow.bar(eye+Vector3(0,.044,-.066),Vector3(s*.113,.91,.838),.035,gold,.022)
		brow.bar(Vector3(s*.183,.74,.669),Vector3(s*.15,.49,.89),.044,scale_color,.029)
		brow.bar(Vector3(s*.147,.48,.911),Vector3(0,.48,1.05),.019,gold)
		for i in 6:
			var p=Vector3(s*.453,.04,-.78+.21*i)
			var h=.36-.059*absf(2.5-i)
			for j in 3:
				var a=p+Vector3(s*(.038+j*.015),-.113*j,0)
				var b=a+Vector3(0,0,.196)
				var drop=Vector3(s*.015,-h*.41,0)
				barding.quad(a,b,b+drop,a+drop,scale_color if j%2 else cloth)
				barding.bar(a+drop,b+drop,.012,gold)
				barding.bar(a+Vector3(0,-.045,.098),a+Vector3(s*.026,-.045,.098),.018,gold)
		var cord=Vector3(s*.34,.02,.72)
		barding.bar(cord,Vector3(s*.17,-.21,1.04),.042,gold)
		barding.bar(cord,Vector3(s*.42,.26,.38),.044,cloth)
	for i in 9:
		var t=i/8.
		var p=Vector3(0,.11+.89*t,-.41+.62*t)
		brow.bar(p,p+Vector3(.056*sin(i*1.7),.20,-.163),.07,ink,.006)
	brow.bar(Vector3(0,.876,.82),Vector3(0,.667,.984),.075,gold,.018)
	brow.bar(Vector3(0,.843,.84),Vector3(0,.846,.901),.049,cloth,.029)
	for pair in [[crest,seat],[barding,body],[brow,head]]:
		var piece=pair[0].add(pair[1],"metal")
		piece.visibility_range_end=57.
		piece.visibility_range_end_margin=3.

func build(hero,side,chief,heroic=false,dye=""):
	add_child(skeleton)
	phase=abs(hero.hash()%570)*.01
	var cloth={"wei":"245ca2","wu":"107965","shu":"b73226"}.get(side,"97384b")
	if heroic:cloth={"wei":"327aff","wu":"08b780","shu":"ef3520"}.get(side,cloth)
	if dye!="":cloth=dye
	var hide=["834533","583335","373039","ae7450"][hero.hash()%4]
	if hero=="关羽":hide="aa4426"
	if hero in ["赵云","马超","公孙瓒"]:hide="ded5c5"
	body=joint("Horse",Vector3(0,1.41,0))
	var q=Form.new()
	q.frame=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO)
	q.loft([[-1.2,.09,.13],[-1.09,.32,.34],[-.81,.44,.49],[-.46,.415,.46],[-.18,.43,.455,.055],[.25,.44,.465,.06],[.69,.418,.5],[.92,.32,.405],[1.04,.14,.24]],hide,24)
	for z in [-.44,.24]:
		q.loft([[z-.04,.441,.48,.046],[z+.04,.441,.48,.046]],leather)
	q.frame=Transform3D.IDENTITY
	q.loft([[.07,.46,.64,-.1],[.12,.47,.65,-.1],[.45,.36,.53,-.13]],cloth)
	q.loft([[.09,.473,.65,-.1],[.12,.473,.65,-.1]],gold)
	q.loft([[.37,.39,.55,-.13],[.49,.36,.48,-.13],[.53,.3,.38,-.13]],leather)
	for s in [-1,1]:
		for d in [-1,1]:
			var thigh=joint("Thigh%d_%d"%[s,d],Vector3(.26*s,0,.68*d),0)
			var k=.105*d
			var shin=joint("Shin%d_%d"%[s,d],Vector3(0,-.69,k),thigh.bone_idx)
			bones.append([thigh.bone_idx,shin.bone_idx,s*d,d])
			var leg=Form.new()
			leg.loft([[-.76,.08,.08,k],[-.67,.1,.108,k],[-.54,.095,.125,k*.62],[-.32,.154,.205,-k*.56],[-.09,.184,.284],[.11,.162,.26],[.27,.1,.19]],hide)
			leg.add(thigh)
			leg=Form.new()
			leg.loft([[-.62,.08,.095,.045],[-.5,.087,.1],[-.32,.056,.069,-.04],[-.14,.075,.08,-.021],[0,.099,.103]],hide)
			leg.loft([[-.61,.083,.101,.045],[-.48,.089,.1],[-.39,.071,.089,-.026]],"d5c6ab")
			leg.loft([[-.72,.111,.149,.085],[-.68,.112,.15,.08],[-.58,.087,.114,.044]],ink)
			leg.add(shin)
	q.add(body)
	head=joint("Neck",Vector3(0,.14,.67),0)
	q=Form.new()
	q.loft([[-.33,.23,.29],[-.06,.35,.43],[.34,.293,.375,.145],[.69,.219,.29,.315],[.91,.182,.238,.44],[1.02,.12,.17,.48]],hide,20)
	q.loft([[.1,.105,.17,-.265],[.52,.118,.121,-.078],[.94,.101,.16,.249],[1.09,.06,.12,.42]],ink)
	q.loft([[.255,.115,.134,.94],[.32,.14,.165,.93],[.44,.134,.18,.866],[.64,.173,.286,.704],[.79,.215,.287,.59],[.98,.177,.22,.555],[1.055,.112,.122,.52]],hide,20)
	q.loft([[.28,.135,.157,.96],[.35,.151,.171,.94],[.407,.137,.165,.913]],"473736")
	q.loft([[.431,.145,.2,.873],[.48,.15,.203,.841]],leather)
	for s in [-1,1]:
		q.loft([[.94,.065,.09,.52,.112*s],[1.08,.063,.071,.52,.13*s],[1.265,.008,.01,.545,.184*s]],hide,10)
		var bit=Vector3(s*.14,.458,.879)
		q.bar(bit,Vector3(s*.194,.95,.43),.023,leather)
		q.bar(bit,bit+Vector3(s*.044,0,0),.049,gold)
		q.bar(bit,Vector3(.22*s,.94,-.15),.015,leather)
		q.bar(Vector3(.167*s,.787,.718),Vector3(.199*s,.789,.733),.039,ink)
		q.bar(Vector3(.074*s,.35,1.071),Vector3(.088*s,.352,1.09),.032,ink)
	q.add(head)
	tail=joint("Tail",Vector3(0,.24,-1.05),0)
	q=Form.new()
	q.loft([[-1.28,.025,.02,-.5],[-1.06,.128,.09,-.46],[-.64,.158,.138,-.32],[-.22,.13,.14,-.214],[0,.092,.11]],ink)
	q.add(tail)
	seat=joint("Seat",Vector3(0,.48,-.1),0)
	rider(hero,cloth)
	if heroic:
		var regalia=Form.new()
		for d in [-1,1]:
			for j in 3:
				var y=.84+.084*j
				var r=.288-j*.043
				regalia.loft([[y,r,r,.008,d*.406],[y+.084,r-.032,r-.028,.008,d*.39]],gold if j==0 else cloth,14)
			regalia.bar(Vector3(.471*d,.905,.24),Vector3(.471*d,.905,.295),.074,gold,.04)
		regalia.add(seat,"metal")
		var saddle=Form.new()
		for d in [-1,1]:
			for j in 6:
				var z=-.8+j*.21
				var y=-.38+.19*absf(j-2.5)
				var a=Vector3(d*.465,.19,z)
				var b=Vector3(d*.465,.19,z+.21)
				var c=Vector3(d*.51,y,z+.21)
				var e=Vector3(d*.51,y,z)
				saddle.quad(a,b,c,e,cloth)
				saddle.bar(c,e,.028,gold)
		saddle.add(body)
		ornaments(cloth,chief)
		for node in skeleton.find_children("*","MeshInstance3D",true,false):
			var material=node.mesh.surface_get_material(0)
			var rigid=node.get_parent()
			finish(node,"steel" if material.metallic>.1 else "cloth" if rigid==seat or (rigid==body and node.get_index()>0) else "coat")
	cape=joint("Cape",Vector3(0,1.04,-.22),seat.bone_idx)
	silk(cape,cloth,false)
	if chief:
		q=Form.new()
		for h in [.18,.36]:
			q.bar(Vector3(-.19,h,-.38),Vector3(-.69,h,-.62),.041,leather)
			q.bar(Vector3(-.69,h-.04,-.62),Vector3(-.69,h+.04,-.62),.058,gold)
		q.bar(Vector3(-.69,.1,-.62),Vector3(-.69,3.38,-.62),.031,leather)
		q.bar(Vector3(-.69,3.31,-.62),Vector3(-.69,3.65,-.62),.085,gold,.009)
		q.add(body)
		banner=joint("Standard",Vector3(-.69,3.27,-.62),0)
		silk(banner,cloth,true)
	animate(0,false)
func rider(hero,cloth):
	var pivot=Vector3(.31,.965,0)
	hand=joint("Gesture",pivot,seat.bone_idx)
	var grip=Form.new()
	grip.frame.origin=-pivot
	var scholar=hero in ["诸葛亮","庞统","司马懿","郭嘉","荀彧","鲁肃","陆逊","贾诩","徐庶","张昭","法正"]
	var silver=hero in ["马超","赵云","孙尚香","周瑜","吕布"]
	var steel="b1c2ce" if silver else "384457" if hero.hash()%2 else "504348"
	var robe="18654a" if hero=="关羽" else "eee8d7" if scholar else cloth
	var hair="aa947b" if hero in ["黄忠","严颜","程普","黄盖"] else ink
	var skin="b65f43" if hero=="关羽" else "da9b6b" if hero!="张飞" else "a56142"
	var q=Form.new()
	var a=Form.new()
	for s in [-1,1]:
		var knee=Vector3(.485*s,-.22,.32)
		var foot=Vector3(.49*s,-.66,.19)
		q.bar(Vector3(.18*s,.102,0),knee,.2,robe,.135,14)
		q.bar(knee,foot,.131,leather,.09,12)
		q.bar(foot,foot+Vector3(0,0,.219),.109,ink,.073,12)
		a.bar(foot+Vector3(0,-.1,.03),foot+Vector3(0,-.1,.18),.023,gold)
		var elbow=Vector3(s*.456,.657,.16)
		var fist=Vector3(s*.22,.625,.56)
		var sleeve=grip if s>0 else q
		sleeve.bar(Vector3(.31*s,.965,0),elbow,.176,robe,.123,14)
		sleeve.bar(elbow,fist,.127,steel,.086,14)
		sleeve.bar(fist,fist+Vector3(0,0,.131),.09,skin,.074,12)
		for j in 3:
			var y=.79+j*.093
			a.loft([[y,.202,.24,0,s*.394],[y+.088,.175,.217,0,s*.382],[y+.14,.129,.19,0,s*.358]],gold if j==2 else steel)
	q.loft([[-.12,.38,.32],[.41,.295,.221],[.87,.407,.286],[1.02,.372,.25],[1.14,.19,.175]],robe,24)
	if not scholar:
		for j in 7:
			var h=.393+j*.09
			var w=.318+sin(j*.37)*.092
			a.loft([[h,w,.248+j*.009],[h+.085,w-.014,.239+j*.009]],steel,24)
			for s in [-1,1]:
				for i in [1,2,3]:
					var p=Vector3(s*w*sin(i*.344),h+.037,(.246+j*.009)*cos(i*.344))
					a.bar(p,p+Vector3(0,0,.016),.012,gold)
	q.loft([[.286,.344,.268],[.401,.333,.261]],leather)
	a.block(Vector3(0,.346,.27),Vector3(.147,.098,.035),gold)
	q.loft([[1.013,.177,.15],[1.17,.155,.16],[1.21,.154,.182,.064],[1.34,.234,.223,.037],[1.52,.249,.234,.021],[1.68,.19,.18]],skin,24)
	q.loft([[1.303,.046,.039,.266],[1.335,.05,.042,.271],[1.431,.024,.021,.25]],skin,10)
	for s in [-1,1]:
		q.bar(Vector3(.047*s,1.44,.261),Vector3(.169*s,1.472,.207),.018,ink,.011)
		q.bar(Vector3(.062*s,1.398,.256),Vector3(.141*s,1.411,.226),.011,ink)
		q.bar(Vector3(.201*s,1.342,.04),Vector3(.26*s,1.4,.046),.054,skin)
		if hero not in ["孙尚香","马超","赵云","周瑜","孙策","陆逊"]:
			q.bar(Vector3(0,1.282,.259),Vector3(.151*s,1.229,.203),.022,hair,.013)
			var length=.59 if hero=="关羽" else .28 if scholar or hero=="张飞" else .124
			q.loft([[1.18-length,.018,.02,.4,.046*s],[1.15,.095,.079,.236,.071*s],[1.235,.108,.069,.179,.067*s]],hair,12)
		if not scholar:a.bar(Vector3(.225*s,1.562,-.028),Vector3(.262*s,1.164,-.083),.081,steel,.11)
	var hat=robe if scholar or hero=="关羽" else steel
	a.loft([[1.493,.281,.291],[1.61,.274,.273],[1.76,.231,.216],[1.86,.125,.129],[1.88,.054,.072]],hat,24)
	a.loft([[1.495,.29,.318],[1.533,.283,.304]],gold,24)
	if scholar:
		q.loft([[1.58,.26,.26],[1.98,.184,.18]],ink)
	else:
		a.loft([[1.798,.17,.17],[1.88,.098,.099],[2.01,.047,.046]],gold)
		for s in [-1,1]:
			for j in 10:
				var p=Vector3(0,1.986,0)
				var u=j*.1
				var v=u+.1
				q.bar(p+plume(s,u,hero),p+plume(s,v,hero),.07-.049*u,cloth,.07-.049*v)
	if scholar:
		for j in 9:
			var angle=(j-4)*.17
			grip.bar(Vector3(.25,.63,.63),Vector3(.25+.59*sin(angle),.63+.68*cos(angle),.75),.018,"e7dfc5",.064,9)
	elif hero in ["关羽","张飞","赵云","马超","张辽","徐晃"]:
		grip.bar(Vector3(.31,-.19,.52),Vector3(.34,2.32,.71),.041,"75442c")
		grip.bar(Vector3(.34,2.32,.71),Vector3(.35,2.92,.74),.095,gold,.004)
		for j in 5:grip.bar(Vector3(.34,2.28,.71),Vector3(.3-j*.057,2.02,-.04),.038,cloth,.014)
		if hero=="关羽":grip.loft([[2.22,.07,.09,.71,.34],[2.65,.084,.27,.89,.34],[3.04,.01,.01,.78,.34]],"d7e2dc")
	else:
		grip.bar(Vector3(.19,.46,.53),Vector3(.255,.84,.69),.04,leather)
		grip.bar(Vector3(.13,.82,.68),Vector3(.39,.82,.68),.036,gold)
		grip.loft([[.83,.063,.037,.69,.26],[1.43,.053,.028,1.04,.37],[1.75,.005,.004,1.31,.39]],"dce6e3",10)
	grip.add(hand,"metal")
	# Layered court braid, side streamers and a distinct crest for the officer.
	for d in [-1,1]:
		for i in 8:
			var t=i/8.
			var v=t+.125
			q.bar(Vector3(d*(.34-.29*t),1.02-.4*t,.19+.1*t),Vector3(d*(.34-.29*v),1.02-.4*v,.19+.1*v),.022,gold if i%2 else robe)
		q.bar(Vector3(d*.27,.36,.17),Vector3(d*.32,-.22,.29),.066,robe,.028)
		for j in 4:
			var t=.36*j
			a.bar(Vector3(.18*d*sin(t),1.6+.17*cos(t),.26),Vector3(.18*d*sin(t+.36),1.6+.17*cos(t+.36),.26),.018,gold)
	a.bar(Vector3(0,1.64,.231),Vector3(0,1.64,.313),.071,gold,.033)
	q.bar(Vector3(0,1.64,.31),Vector3(0,1.64,.339),.037,"258e80",.018)
	q.add(seat)
	a.add(seat,"metal")
func plume(s,u,hero):
	if hero in ["吕布","孙策","周瑜"]:return Vector3(s*.39*u,.49*sin(3.9*u),-1.42*u)
	if hero in ["张飞","黄忠"]:return Vector3(s*.105*u,.25*sin(2.4*u),-.37*u)
	return Vector3(s*.24*u,.23*sin(4*u),-.85*u)
func fold(u,v,flag):
	if flag:return Vector3(-u*1.04,-v*1.21+.052*sin(6*u),.106*sin(7*u)*u)
	return Vector3((u-.5)*(.76+.67*v),-v*(1.55-.145*cos(6.28*u)),-.34*v+.067*cos(25*u))
func silk(parent,color,flag):
	var q=Form.new()
	for i in 20:
		for j in 20:
			var u=i*.05
			var v=j*.05
			var border=i in [0,19] or j in [0,19]
			var crest=flag and abs(abs(i-9.5)+abs(j-9.5)-5)<1
			q.quad(fold(u,v,flag),fold(u,v+.05,flag),fold(u+.05,v+.05,flag),fold(u+.05,v,flag),gold if border or crest else color)
	q.add(parent,"silk",preload("res://game/silk.gdshader"))
func rotate_joint(idx,angle,axis=Vector3.RIGHT):
	skeleton.set_bone_pose_rotation(idx,Quaternion(axis,angle))
func animate(t,walking):
	var f=t*9.6+phase
	var a=1. if walking else 0.
	skeleton.set_bone_pose_position(0,Vector3(0,1.41+sin(t*2+phase)*.016-cos(f*2)*a*.059,0))
	for leg in bones:
		var step=leg[2]*sin(f)
		var bend=maxf(0,leg[2]*cos(f))
		rotate_joint(leg[0],a*(step*.49-bend*.22*leg[3]))
		rotate_joint(leg[1],a*bend*.81*leg[3])
	rotate_joint(seat.bone_idx,.043+a*(.117+.081*sin(f*2)))
	rotate_joint(head.bone_idx,sin(t*2+phase)*.038+a*cos(f)*.118)
	rotate_joint(tail.bone_idx,sin(t*3+phase)*.38,Vector3.UP)
	rotate_joint(cape.bone_idx,.285+.466*a+sin(t*5+phase)*.081)
	if banner:rotate_joint(banner.bone_idx,.33+.27*sin(t*4+phase),Vector3.UP)
