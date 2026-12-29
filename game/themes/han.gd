extends "res://game/sculpt.gd"
# Dimensions are in local space, with the road / landing facing +Z.
var fine=true
var beam="58382a"
var red="833b27"
var earth="b9a17c"
var slate="404854"
var cloth="e8b44b"
const STONE="685d53"
const CAP="918671"
const DARK="37251e"

static func hip(q,p,w,d,h,detail=true,color="404854"):
	var ridge=maxf(w-d*.85,w*.34)
	var top=p+Vector3.UP*h
	q.block(p-Vector3.UP*.1,Vector3(w*1.98,.17,d*1.98),DARK)
	for side in [-1,1]:
		var a=p+Vector3(-w,0,d*side)
		var b=p+Vector3(w,0,d*side)
		var c=top+Vector3.RIGHT*ridge
		var e=top-Vector3.RIGHT*ridge
		if side==1:q.quad(a,b,c,e,color)
		else:q.quad(b,a,e,c,color)
		var corner=p+Vector3(side*w,0,-d)
		var opposite=p+Vector3(side*w,0,d)
		var peak=top+Vector3(side*ridge,0,0)
		if side==1:q.quad(opposite,corner,peak,peak,color)
		else:q.quad(corner,opposite,peak,peak,color)
		for foot in [corner,opposite]:q.bar(foot,peak,.061,"555659",.073,5)
		if detail:
			var n=ceili(w*9.)
			for j in range(1,n):
				var t=float(j)/n
				var x=lerpf(-w,w,t)
				var v=clampf((w-absf(x))/(w-ridge),0.,1.)
				q.bar(a.lerp(b,t),Vector3(p.x+x,p.y+h*v,p.z+d*side*(1.-v)),.028,"565b61",.024,4)
			for j in range(1,ceili(d*9.)):
				var t=j/ceilf(d*9.)
				var foot=corner.lerp(opposite,t)
				var v=1.-absf(2.*t-1.)
				q.bar(foot,foot+Vector3(side*(ridge-w)*v,h*v,0),.027,"51575e",.023,4)
			q.block(peak+Vector3.UP*.1,Vector3(.18,.24,.31),"756956")
	q.block(top+Vector3.UP*.07,Vector3(2.*ridge+.18,.17,.22),"575654")

func hall_roof(p,w,d,h):
	hip(self,p,w,d,h,fine,slate)

func hall(p,w,d,h,rise,bays=4):
	var e=p+Vector3.UP*h
	block(p+Vector3.UP*h*.48,Vector3(w*1.48,h,d*1.44),beam)
	for sign_ in [-1,1]:
		var z=d*.77*sign_
		for j in bays+1:
			var x=w*1.53*(float(j)/bays-.5)
			block(p+Vector3(x,h*.48,z),Vector3(.15,h,.15),red)
			if fine:
				block(p+Vector3(x,.08,z),Vector3(.23,.16,.23),CAP)
				block(e+Vector3(x,-.34,z),Vector3(.38,.17,.37),beam,.72)
				block(e+Vector3(x,-.21,z*1.08),Vector3(.22,.15,d*.36),red)
			if j==bays:continue
			var at=p+Vector3(x+w*.765/bays,h*.47,d*.73*sign_)
			var span=w*1.53/bays
			block(at,Vector3(span-.09,h*.69,.046),"48251c" if j>0 and j<bays-1 else "cfb691")
			if fine and j>0 and j<bays-1:
				for k in [-1,0,1]:block(at+Vector3(span*.22*k,.06,.04*sign_),Vector3(.034,h*.52,.04),red)
		block(e+Vector3(0,-.32,z),Vector3(w*1.72,.14,.18),red)
		if fine:
			for z1 in [-.45,0.,.45]:
				block(p+Vector3(w*.75*sign_,h*.49,z1*d),Vector3(.13,h,.15),red)
				block(e+Vector3(w*.8*sign_,-.24,z1*d),Vector3(w*.36,.18,.23),beam)
	hall_roof(e,w,d,rise)

func plinth(p,w,d,h):
	block(p+Vector3.UP*(h*.5-.4),Vector3(w,.8+h,d),STONE,.95)
	block(p+Vector3.UP*h*.64,Vector3(w*.965,h*.65,d*.965),earth,.94)
	block(p+Vector3.UP*h,Vector3(w*.97,.18,d*.97),CAP)

func rampart(p,length,side=false):
	var saved=frame
	frame=Transform3D(Basis(Vector3.UP,PI*.5 if side else 0.),p)
	plinth(Vector3.ZERO,length,1.35,2.18)
	for i in ceili(length/.99):
		var x=(i+.5)*length/ceilf(length/.99)-length*.5
		block(Vector3(x,2.47,.45),Vector3(.59,.43,.36),earth)
		if fine:block(Vector3(x,2.7,.45),Vector3(.65,.075,.41),CAP)
	frame=saved

func tower(p,high=3.):
	plinth(p,2.48,2.48,high)
	hall(p+Vector3.UP*high,1.51,1.4,1.36,.63,2)

func portal(p,width,open):
	for side in [-1,1]:
		plinth(p+Vector3.RIGHT*side*(width*.25+.56),width*.5-1.05,2.,2.55)
		block(p+Vector3(side*1.08,1.18,0),Vector3(.18,2.56,2.02),beam)
		if fine:
			var post=p+Vector3(side*(width*.5-.38),2.59,1.02)
			block(post+Vector3.UP*.38,Vector3(.065,2.48,.065),DARK)
			block(post,Vector3(.55,1.85,.055),cloth)
			for y in [-.8,.8]:block(post+Vector3(0,y,0),Vector3(.56,.055,.08),"dcac55")
	if not open:
		for side in [-1,1]:
			block(p+Vector3(.51*side,1.,.51),Vector3(.997,2.35,.24),"652f22")
			if fine:
				for y in [.31,.85,1.49,1.9]:
					for x in [.17,.51,.86]:block(p+Vector3(x*side,y,.66),Vector3.ONE*.064,"c8a05c")
				bar(p+Vector3(.2*side,.97,.65),p+Vector3(.2*side,.97,.77),.097,"c9a051")
	block(p+Vector3.UP*2.35,Vector3(width,.58,2.1),beam)
	hall(p+Vector3.UP*2.64,width*.57,1.62,1.58,.81)

# Secondary buildings deliberately use simpler roofs than the official halls.
func dwelling(x,z,w,d,h,straw=false,awning=""):
	var p=Vector3(x,.1,z)
	var e=p+Vector3.UP*h
	block(p+Vector3.UP*h*.5,Vector3(w*1.65,h,d*1.58),"ceb084" if straw else "d4be98")
	block(e,Vector3(w*2.,.12,d*2.),beam)
	var rise=d*(.92 if straw else .59)
	var roof="c18a41" if straw else "4e565a" if x+z>0 else slate
	for s in [-1,1]:
		var a=e+Vector3(-w,0,s*d)
		var b=e+Vector3(w,0,s*d)
		var c=e+Vector3(w*.82,rise,0)
		var f=e+Vector3(-w*.82,rise,0)
		if s==1:quad(a,b,c,f,roof)
		else:quad(b,a,f,c,roof)
		quad(e+Vector3(s*w,0,-d),e+Vector3(s*w,0,d),e+Vector3(s*w*.82,rise,0),e+Vector3(s*w*.82,rise,0),roof)
		if fine:
			block(p+Vector3(s*w*.78,h*.5,d*.81),Vector3(.09,h,.09),beam)
			block(p+Vector3(s*w*.47,h*.58,d*.8),Vector3(w*.34,.32*h,.06),DARK)
			if straw:
				for j in 9:
					var v=lerpf(-.91,.91,float(j)/8.)
					bar(e+Vector3(v*w,-.05,s*d),e+Vector3(v*w*.82,rise,0),.044,"e3b65f" if j%2 else "aa733f",.027,3)
	block(e+Vector3.UP*rise,Vector3(1.75*w,.11,.14),"a87538" if straw else "797a75")
	block(p+Vector3(0,h*.36,d*.81),Vector3(w*.42,h*.72,.09),beam)
	if awning!="":
		var front=e+Vector3(0,-.17,d)
		for j in 6:
			var u=front+Vector3((j-3)*w*.29,0,0)
			var v=u+Vector3.RIGHT*w*.29
			var offset=Vector3(0,-.25,.56)
			quad(u,u+offset,v+offset,v,awning if j%2 else "f4d293")
		block(p+Vector3(0,.22,d+.39),Vector3(w*1.46,.44,.36),"92512f")
		for s in [-1,1]:block(p+Vector3(s*w*.85,h*.5-.2,d+.55),Vector3(.064,h-.4,.064),beam)

func grove(x,z):
	var p=Vector3(x,0,z)
	bar(p,p+Vector3.UP*1.62,.13,beam,.08,5)
	for j in 3:
		var old=frame
		frame=Transform3D(Basis.IDENTITY,p+Vector3((j-1)*.34,1.21+(.4 if j==1 else 0.),.13*j))
		loft([[0.,.31,.35],[.44,.62,.56],[.88,.43,.45],[1.08,.14,.12]],["465325","86902c","647d32"][j],7)
		frame=old

func village():
	# Polygonal enclosure, opening to the road at +Z.
	for j in 32:
		if j in [0,1,31]:continue
		var a=TAU*j/32.
		var p=Vector3(sin(a),0,cos(a))*(3.74+.23*sin(3.*a))
		var b=a+TAU/32.
		var q=Vector3(sin(b),0,cos(b))*(3.74+.23*sin(3.*b))
		block(p+Vector3.UP*.43,Vector3(.22,1.71+.15*sin(j*9.),.22),beam,.54)
		if j!=30:
			for k in [1,2]:block(p.lerp(q,k/3.)+Vector3.UP*.43,Vector3(.21,1.64,.21),"956039",.61)
		if j!=30:
			for y in [.34,.87]:bar(p+Vector3.UP*y,q+Vector3.UP*y,.082,"a07447",.082,4)
	dwelling(.93,1.75,.88,.69,1.18,true)
	dwelling(.46,-1.96,1.05,.81,1.63,true)
	dwelling(2.,.18,.83,.76,1.13,true)
	dwelling(-1.91,1.31,.86,.65,1.04,true)
	grove(2.27,-1.76)
	var p=Vector3(-2.61,0,-1.47)
	for s in [-1,1]:
		for t in [-1,1]:block(p+Vector3(.51*s,1.8,.51*t),Vector3(.14,3.98,.14),beam)
		bar(p+Vector3(-.51,.1,.51*s),p+Vector3(.51,2.34,.51*s),.07,beam)
	block(p+Vector3.UP*2.35,Vector3(1.45,.21,1.45),beam)
	block(p+Vector3.UP*2.64,Vector3(1.31,.47,1.31),"946136")
	hip(self,p+Vector3.UP*3.6,.96,.93,.67,false,"c39351")
	if fine:
		bar(Vector3(-.59,0,.8),Vector3(-.59,.55,.8),.43,STONE,.43,10)
		bar(Vector3(-.59,.56,.8),Vector3(-.59,.59,.8),.3,DARK,.3,10)

static func hall_z(level):
	return [0.,-1.42,-1.22,-1.42,-3.46][level-1]

func small_wall(side,r):
	for at in [-r,r]:
		block(Vector3(side*r*.5,.72,at),Vector3(r,1.67,.75),earth,.9)
	block(Vector3(side*r,.72,0),Vector3(.75,1.67,r*2.),earth,.9)
	block(Vector3(side*1.22,1.13,r),Vector3(.24,2.48,.81),red)

func barbican(r,level):
	if level!=4:return
	for side in [-1,1]:
		# Short projecting barbican enclosing the southern approach.
		plinth(Vector3(side*2.69,0,r+1.39),1.08,3.12,2.14)
		plinth(Vector3(side*2.08,0,r+2.76),2.29,1.05,2.14)
		block(Vector3(side*1.04,1.05,r+2.91),Vector3(.19,2.23,.74),red)
	hip(self,Vector3(0,2.27,r+2.76),1.76,.81,.61,fine,slate)

func city(level,capital,region):
	if level>=4:earth="918671"
	if level==1:
		village()
		return
	var r=[0.,4.18,4.82,6.04,8.42][level-1]+(.17 if capital else 0.)
	var palace=level==5
	var z=hall_z(level)
	var w=[0.,2.34,2.47,3.02,3.62][level-1]
	var d=[0.,1.24,1.45,1.63,1.84][level-1]
	var deck=[0.,.53,1.08,1.45,2.24][level-1]
	block(Vector3(0,-.41,0),Vector3(2*r,.96,2*r),"968875")
	block(Vector3(0,.084,r*.47),Vector3(2.26,.058,r*1.12),"d8bc8e")
	for side in [-1,1]:
		if level==2:
			small_wall(side,r)
			dwelling(side*2.46,.91,1.06,.77,1.21,false,"a64224" if side==1 else "357374")
			dwelling(side*3.08,-1.23,.66,1.02,1.17)
			grove(side*2.56,2.69)
			continue
		rampart(Vector3(side*r,0,0),2*r,true)
		rampart(Vector3(side*(r+2.25)*.5,0,r),r-2.25)
		for back in [-1,1]:tower(Vector3(side*r,0,back*r),2.61+.14*level)
		if level==3:
			dwelling(side*2.43,1.61,1.05,.81,1.51,false,"b04426")
			dwelling(side*3.53,-.68,.78,1.24,1.41)
		elif level==4:
			for j in 3:dwelling(side*4.08,-2.61+j*2.08,.94,.96,1.96)
			dwelling(side*2.31,2.23,1.04,.83,1.37,false,"357374")
		else:
			tower(Vector3(side*r,0,0),3.42)
			plinth(Vector3(side*4.24,0,-3.06),.54,7.13,1.89)
			plinth(Vector3(side*2.72,0,.44),3.21,.55,1.82)
			hall(Vector3(side*4.24,1.8,.44),.88,.86,1.13,.53,2)
			for j in 2:dwelling(side*5.91,-1.55+j*1.51,1.11,.69,1.6)
			for j in 3:
				for k in 2:dwelling(side*(3.74+k*2.12),1.51+j*1.72,.96,.72,1.43+j*.14,false,"a94126" if j==1 else "")
			# Paired ceremonial que on the palace avenue.
			plinth(Vector3(side*1.91,0,4.81),1.24,1.31,3.56)
			hall(Vector3(side*1.91,3.56,4.81),.92,.88,1.1,.59,2)
	if level==2:
		block(Vector3(0,1.,r),Vector3(2.28,2.,.76),beam)
		hall_roof(Vector3(0,2.26,r),1.82,.81,.65)
	else:
		rampart(Vector3(0,0,-r),2*r)
		portal(Vector3(0,0,r),4.6,false)
	if level>=4:barbican(r,level)
	if palace:
		hall(Vector3(0,4.39,r),1.74,1.04,1.04,.65,2)
		for j in 5:dwelling((j-2)*2.41,-6.59,1.13,.81,1.49)
	var p=Vector3(0,0,z)
	plinth(p,w*2.05,d*2.05,deck)
	var steps=10 if fine else 4
	for j in steps:
		var t=float(j+1)/steps
		block(p+Vector3(0,deck*t*.5,d+1.51*(1.-t)),Vector3(w*.83,deck*t,1.6/steps+.15),"b5a48c")
	var bottom=p+Vector3.UP*deck
	var tall=3.07 if level==3 else 2.28 if level==2 else 2.56
	hall(bottom,w,d,tall,d*.58,6 if capital else 4)
	if level>=4:hall(bottom+Vector3.UP*(tall+.42),w*(.94 if palace else .81),d*.78,1.48 if capital else 1.26,d*.54,4)
	if palace:
		for side in [-1,1]:
			hall(Vector3(side*5.46,1.04,z),1.56,1.29,1.81,.86,3)
			plinth(Vector3(side*5.46,0,z),3.12,2.65,1.04)
	if region in ["cd","jy","n8"] and level>=4:
		for side in [-1,1]:grove(side*(r-2.48),r-2.03)

func make(c,nearby,capital,region,dye,hero):
	fine=nearby
	cloth=dye
	if hero:
		red="a64026"
		earth="c49c71"
		slate="363e4c"
	match c.type:
		"gate":
			portal(Vector3.ZERO,6.1,true)
			for side in [-1,1]:
				rampart(Vector3(4.6*side,0,0),3.7)
				tower(Vector3(5.43*side,0,0),3.37)
		"port":
			plinth(Vector3(0,0,-1.47),7.3,4.35,1.24)
			hall(Vector3(0,1.24,-1.52),3.8,2.13,1.87,1.04)
			tower(Vector3(-3.48,0,.68),2.64)
			hall(Vector3(2.61,.14,1.69),1.22,1.34,1.55,.61,2)
			for j in 5:block(Vector3(0,.15+j*.24,1.86-j*.29),Vector3(2.23,.29,.34),CAP)
		_:city(c.level,capital,region)
	return mesh("han_keep",preload("res://game/themes/jade/keep.gdshader"))
