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
	hip(self,e,w,d,rise,fine,slate)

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

# Outlines survive the distant mesh: stockade, twin watchtowers, four towers,
# flanking halls, then the three-storey palace and its outer court.
func city(level,capital,region):
	var r=[3.35,4.1,4.95,5.95,7.1][level-1]+(.22 if capital else 0.)
	var w=r*(.55 if level>=4 else .65)
	var d=r*.38
	var deck=.68+.19*level
	block(Vector3(0,-.41,0),Vector3(2*r,.96,2*r),"968875")
	for side in [-1,1]:
		if level==1:
			for j in 13:
				block(Vector3(side*r,.73,(j-6)*r/6.),Vector3(.34,1.62,.53),beam,.8)
				block(Vector3((j-6)*r/6.,.73,-r),Vector3(.53,1.62,.34),beam,.8)
			block(Vector3(side*(r+1.)*.5,.73,r),Vector3(r-1.,1.62,.48),beam)
			block(Vector3(side,1.1,r),Vector3(.28,2.4,.38),red)
		else:
			rampart(Vector3(side*r,0,0),2*r,true)
			rampart(Vector3(side*(r+2.25)*.5,0,r),r-2.25)
			tower(Vector3(side*r,0,r),2.55+.13*level)
			if level>=3:tower(Vector3(side*r,0,-r),2.55+.13*level)
		if level>=4:
			for z in [-.22,.22]:
				hall(Vector3(side*r*.71,.11,z*r),r*.145,r*.215,1.94,.72,2)
			if level==5:
				tower(Vector3(side*r,0,0),3.52)
				hall(Vector3(side*3.56,.12,3.81),1.26,1.04,1.52,.61,2)
				block(Vector3(side*2.54,1.43,r),Vector3(.34,2.75,2.12),cloth)
	if level==1:
		hip(self,Vector3(0,2.25,r),1.65,.82,.62,fine,slate)
		block(Vector3(0,1.,r),Vector3(2.,2.,.26),"632e20")
	else:
		rampart(Vector3(0,0,-r),2*r)
		portal(Vector3(0,0,r),4.6,false)
	var p=Vector3(0,0,-d*.61)
	plinth(p,w*2.08,d*2.08,deck)
	var steps=9 if fine else 4
	for j in steps:
		var t=float(j+1)/steps
		block(p+Vector3(0,deck*t*.5,d+1.6*(1.-t)),Vector3(w*.91,deck*t,1.7/steps+.15),"b5a48c")
	for side in [-1,1]:
		bar(p+Vector3(side*w*.48,.18,d+1.65),p+Vector3(side*w*.48,deck+.19,d),.136,CAP,.136,4)
	var bottom=p+Vector3.UP*deck
	var tall=2.38 if level>=4 else 2.04
	hall(bottom,w,d,tall,d*.47,6 if capital else 4)
	if level>=3:hall(bottom+Vector3.UP*(tall+.31),w*.83,d*.78,1.48 if capital else 1.26,d*.48,4)
	if fine:
		for side in [-1,1]:
			for j in 5:
				var base=bottom+Vector3(side*w*(.56+.09*j),0,d*.91)
				block(base+Vector3.UP*.26,Vector3(.068,.54,.068),red)
				if j<4:block(base+Vector3(side*w*.045,.46,0),Vector3(.1*w,.08,.08),red)
	if level==5:
		hall(bottom+Vector3.UP*(tall+2.06),w*.58,d*.54,1.46,1.12,4)
	if level>=4 and region in ["cd","jy","n8"]:
		var n={"cd":2,"jy":3,"n8":4}[region]
		for j in n:
			hall(Vector3((j-.5*(n-1))*1.81,.12,-r+1.32),.89,.71,1.42,.45,2)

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
