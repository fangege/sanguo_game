extends "res://game/citadel.gd"

# Small silhouettes are assembled once per renderer, then instanced by map sector.
func crown(p,r,col,n):
	var saved=frame
	frame=frame.translated_local(p)
	loft([[-r*.67,r*.32,r*.39],[-r*.27,r*.87,r],[r*.3,r,r*.79],[r*.83,r*.48,r*.52],[r,.12*r,.1*r]],col,n)
	frame=saved

func grove(kind,far):
	var pine=kind in [3,4]
	var bark="563825"
	bar(Vector3.DOWN*.43,Vector3.UP*1.94,.165,bark,.064,5)
	if pine:
		# Broken whorls of needles give the snow firs a softer outline.
		for i in (4 if far else 6):
			var y=.64+i*(.75 if far else .54)
			var r=1.39-.294*(y-.64)
			var n=8 if far else 12
			var hue=Color(["154139","1f5750","336b55","427957","629264","80a565"][i])
			for j in n:
				var a=i*1.12+TAU*j/n
				var b=a+TAU/n
				var ray=Vector3(cos(a),0,sin(a))
				var next=Vector3(cos(b),0,sin(b))
				var l=ray*r*(.93+.15*cos(5.*a))+Vector3.UP*(y+.17*sin(a*3.))
				var v=next*r*(.93+.15*cos(5.*b))+Vector3.UP*(y+.17*sin(b*3.))
				var tip=Vector3(.09,y+1.38,.04)
				var mid=l.lerp(tip,.33)+Vector3.UP*.19
				var end=v.lerp(tip,.33)+Vector3.UP*.19
				quad(l,v,end,mid,hue)
				quad(mid,end,tip,tip,Color("c9dddf") if kind==3 else hue.lightened(.08))
	else:
		var hues=[["26462a","467535","75a542","8fac39"],["143e2c","286034","50943e","6d993a"],["78432a","ac5f26","da922e","dca23b"]][kind]
		crown(Vector3(0,1.97,0),1.08,hues[1],6)
		for j in (3 if far else 8):
			var ray=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var p=ray*(.8-.052*j)+Vector3.UP*(1.52+.15*j)
			if not far:bar(Vector3.UP*.94,p,.079,bark,.044,4)
			crown(p,.63+.13*sin(j*6.8),hues[1+j%2],5)
			if not far:crown(p+ray*.21+Vector3.UP*.39,.435,hues[2+j%2],5)
		crown(Vector3(.11,2.88,-.08),.67,hues[3],6)

func hamlet(kind,far):
	detail=false
	for i in (2 if far else 4):
		var x=[-.94,.83,.94,-.97][i]
		var z=[-.72,-.83,.96,1.12][i]
		frame=Transform3D(Basis(Vector3.UP,PI*.5 if i==3 else 0.),Vector3(x,0,z))
		block(Vector3(0,-.099,0),Vector3(1.34,.42,1.07),"827052",.97)
		tile=["354951","61402e","334451","91653a"][(i+kind)%4]
		trim="ac8855"
		hall(Vector3.UP*.09,.53,.42,2 if i==0 and kind==11 else 1)
	frame=Transform3D.IDENTITY
	if not far:
		for j in range(5):
			var p=Vector3(-1.65+j*.37,.55,.01)
			block(p,Vector3(.37,.1,.79),"c64524" if j%2 else "faf1ce")
			if j in [0,4]:bar(p-Vector3.UP*.76,p,.034,OAK)
		for j in 3:
			frame.origin=Vector3(1.28-j*.48,0,.03)
			loft([[-.21,.22,.21],[.33,.24,.22],[.56,.04,.05]],"d5a74f",7)

func ranch(far):
	for j in 4:
		frame=Transform3D(Basis(Vector3.UP,PI*.5*j),Vector3.ZERO)
		bar(Vector3(-2,.46,2),Vector3(2,.46,2),.068,"ac7942",.068,4)
		for i in 4:
			var foot=Vector3(i-2.,-.3,2.)
			bar(foot,foot+Vector3.UP*.93,.068,"654030",.068,4)
	for j in (2 if far else 4):
		frame=Transform3D(Basis(Vector3.UP,j*1.84),Vector3(.89*(1 if j%2 else -1),0,-.94 if j<2 else .82))
		var coat=["794029","d2b686","753924","573329"][j]
		block(Vector3.UP*.52,Vector3(.94,.41,.38),coat,.87)
		bar(Vector3(.26,.55,0),Vector3(.56,1.01,0),.21,coat,.13,5)
		block(Vector3(.65,.94,0),Vector3(.38,.22,.24),coat)
		for k in 4:
			var p=Vector3(.32 if k%2 else -.32,-.17,.125 if k<2 else -.125)
			bar(p,p+Vector3.UP*.64,.049,"472f25",.069,4)
		bar(Vector3(-.44,.68,0),Vector3(-.66,.25,0),.064,"291f1d",.038,4)

func quarry(far):
	for j in 7:
		frame.origin=Vector3(.89*sin(2.4*j),-.25,.8*cos(2.4*j))
		loft([[0,.81,.82],[.8+.28*cos(j),.75,.65],[1.42+.54*sin(j),.43,.37]],["796650","95846c","646264"][j%3],6)
	frame.origin=Vector3(0,0,1.45)
	block(Vector3.UP*.48,Vector3(1.08,1.27,.14),"332521")
	for i in [-1,1]:
		bar(Vector3(i*.59,-.3,0),Vector3(i*.59,1.18,0),.1,OAK,.1,4)
		bar(Vector3(i*.34,.13,0),Vector3(i*.34,.13,1.09),.05,OAK,.05,4)
	block(Vector3.UP*1.17,Vector3(1.63,.18,.23),"b1885e")

func make_piece(kind,far):
	if kind<=4:grove(kind,far)
	elif kind==5:return preload("res://game/themes/field_detail.gd").new().make("palm")
	elif kind==6:
		for j in (2 if far else 4):
			frame=Transform3D(Basis(Vector3.UP,1.79*j),Vector3(-.84+j*.53,-.37*j,.41*sin(j*4.)))
			loft([[-1.42,.84,.83],[.27,1.21,.86],[1.66,.74,.62,.14,.26],[2.22+.32*sin(j*4.),.32,.36,.25,.48]],["746f68","928981","625c58","787570"][j],5)
	elif kind==7:return preload("res://game/themes/field_detail.gd").new().make("flowers")
	elif kind==8:return preload("res://game/themes/field_detail.gd").new().make("reed")
	elif kind==9:crown(Vector3.UP*.38,.87,"78972d",6)
	elif kind<=12:hamlet(kind,far)
	elif kind==13:ranch(far)
	else:quarry(far)
	if kind<=4 or kind==9:return mesh("jade_wood",preload("res://game/themes/jade/wood.gdshader"))
	return mesh("jade_detail")

func keep(c,style,nearby,capital):
	var r=3.45+.53*c.level
	if c.type=="city":
		# Assemble the enclosed wards before the common stone gate and ring wall.
		detail=false
		tile=["4d616b","41585a","805338"][style]
		trim="bd8852"
		for d in [-1,1]:
			if c.level>=3:
				hall(Vector3(d*1.35,.08,.23),.43,.37,1)
			# Street-side stalls hug the gate, leaving the central road and muster lanes clear.
			var x=d*(r-.98)
			var z=r+1.23
			block(Vector3(x,-.34,z),Vector3(2.32,.81,1.9),"907854")
			hall(Vector3(x,.07,z),.75,.61,1)
			if nearby:
				for j in 5:
					var v=Vector3(x-.76+.38*j,.72,z+.79)
					block(v,Vector3(.38,.09,.82),"d08035" if j%2==0 else "f1d4a4")
					if j in [0,4]:bar(v-Vector3.UP*.74,v,.042,OAK)
				for j in 3:
					var u=Vector3(d*(r-.17-j*.44),.23,z+1.29)
					block(u,Vector3(.39,.48,.42),"ab7141")
					block(u+Vector3.UP*.11,Vector3(.41,.058,.44),"654539")
			if c.level>=2:
				for j in [-1,1]:
					var u=Vector3(d*(r+1.19),0,j*r*.48)
					block(u-Vector3.UP*.37,Vector3(1.95,.85,2.4),"958066")
					hall(u+Vector3.UP*.07,.76,.59,2 if j==-1 and c.level>=3 else 1)
		if nearby:
			for j in 6:
				block(Vector3(0,.096,r*.13+j*.42),Vector3(1.21,.042,.38),"dfc38d")
	elif c.type=="port":
		for j in 4:
			block(Vector3(-3.1+j*.73,.43,1.04),Vector3(.61,.73,.68),"bd8d4e")
	elif c.type=="gate":
		for d in [-1,1]:
			for j in 4:
				var a=Vector3(d*(5.85+j*.53),-.52,1.41)
				bar(a,a+Vector3(0,1.72,.45),.13,OAK,.018,5)
	var keep_mesh=make(c.type,c.level,style,nearby)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/themes/jade/keep.gdshader")
	keep_mesh.surface_set_material(0,mat)
	return keep_mesh
