extends "res://game/sculpt.gd"
const RED="9e3823"
const GOLD="d49b4c"
const OAK="49291f"
const CLAY="efe0be"
const STONE="918671"
const BASE="685d53"
var aesthetic=0
var tile="344352"
var trim="567080"
var detail=true
var region=0
var random=RandomNumberGenerator.new()

# Concave hip roofs with tapered ridges and rising corners.
func eave(p,w,d,h,side,u,t):
	var a=lerpf(w,maxf(.16,w-d*.76),t)
	var b=lerpf(d,.018,t)
	var x=[a*u,a,-a*u,-a][side]
	var z=[b,-b*u,-b,b*u][side]
	var rise=h*(t*(.47+.53*t)+pow(absf(u),3.0)*(.38-.27*t))
	if aesthetic==1:rise+=h*.25*pow(absf(u),4.)*(1.-t)
	if aesthetic==2:rise*=1.38
	if aesthetic==3:return p+Vector3(x,snappedf(rise,.18),z)
	return p+Vector3(x,rise,z)
func roof(p,w,d,h):
	var n=10 if detail else 4
	var tiers=4 if detail else 2
	for side in 4:
		for i in n:
			var u=2.*i/n-1.
			var v=u+2./n
			var a=eave(p,w,d,h,side,u,0.)
			var b=eave(p,w,d,h,side,v,0.)
			quad(a,b,b-Vector3.UP*.1,a-Vector3.UP*.1,OAK)
			if detail:bar(a,b,.024,GOLD if region!=1 else trim)
			for j in tiers:
				var c=eave(p,w,d,h,side,u,(j+1.)/tiers)
				var f=eave(p,w,d,h,side,v,(j+1.)/tiers)
				quad(a,b,f,c,tile if i%2==0 else paint(tile).lightened(.035))
				if detail and i==0:bar(a,c,.046,trim)
				elif detail and side%2==0 and w>1.3:bar(a,c,.014,paint(tile).lightened(.115),.012,4)
				a=c
				b=f
	var ridge=maxf(.16,w-d*.76)
	bar(p+Vector3(-ridge,h,0),p+Vector3(ridge,h,0),.081,trim)
	if detail:
		for s in [-1,1]:
			var x=p+Vector3(s*ridge,h,0)
			bar(x,x+Vector3(s*.14,.16,0),.082,GOLD,.025)
func hall(p,w,d,floors,grand=false):
	var ht=clampf(w*.77,.48,1.08)
	block(p+Vector3.UP*.075,Vector3(w*2+.24,.15,d*2+.23),STONE,.95)
	p+=Vector3.UP*.15
	for j in floors:
		var timber=RED if grand else "724235"
		block(p+Vector3.UP*.5*ht,Vector3(2*w,ht,2*d),timber if grand else CLAY)
		for s in [-1,1]:
			var n=6 if grand else 3
			for i in (n if detail else 1):
				var count=n if detail else 1
				var x=w*((2.*i+1)/count-1)
				block(p+Vector3(x,ht*.49,s*d),Vector3(w*1.52/count,ht*.59,.033),"382921" if i%3 else "db9953")
				if detail:
					bar(p+Vector3(x-w/count,0,s*d),p+Vector3(x-w/count,ht,s*d),.043,timber)
					block(p+Vector3(x,.51*ht,s*(d+.023)),Vector3(w*.055/count,.61*ht,.025),OAK)
			if detail:
				for z in [-d,0,d]:
					bar(p+Vector3(s*w,0,z),p+Vector3(s*w,ht,z),.052,timber)
					block(p+Vector3(s*w,ht-.08,z),Vector3(.32,.14,.21),GOLD if grand else OAK,1.4)
		block(p+Vector3.UP*(ht-.04),Vector3(w*2+.34,.12,2*d+.32),OAK)
		roof(p+Vector3.UP*ht,w*1.28+.09,d*1.26+.1,ht*.74)
		p.y+=ht*1.44
		w*=.85
		d*=.88
func wall(len,ht,door):
	var gap=1.02 if door else 0.
	for sign_x in [-1,1]:
		var mid=sign_x*(len+gap)*.5
		block(Vector3(mid,ht*.5-.48,0),Vector3(len-gap+.1,ht+.96,1.05),STONE,.955)
		block(Vector3(mid,ht,0),Vector3(len-gap+.1,.17,1.1),BASE)
		var count=ceili((len-gap)/.56)
		for k in count:
			block(Vector3(sign_x*(gap+(k+.5)*(len-gap)/count),ht+.19,.37),Vector3(.35,.34,.32),"afa18b")
	if not door:return
	# Arch soffit, masonry voussoirs, recessed gate and parapet.
	for i in 12:
		var a=PI*i/12
		var b=PI*(i+1)/12
		var u=Vector3(cos(a),0,0)+Vector3.UP*sin(a)*.74
		var v=Vector3(cos(b),0,0)+Vector3.UP*sin(b)*.74
		var axis=Vector3.UP*(ht-1.09)
		var l=axis+u*.82
		var r=axis+v*.82
		for s in [-.52,.52]:
			var o=Vector3.BACK*s
			quad(l+o,r+o,Vector3(r.x,ht,s),Vector3(l.x,ht,s),STONE)
			o.z*=1.02
			quad(l+o,r+o,axis+v*1.04+o,axis+u*1.04+o,"c1af91" if i%2 else "b09c80")
		quad(l+Vector3.BACK*.52,l-Vector3.BACK*.52,r-Vector3.BACK*.52,r+Vector3.BACK*.52,BASE)
	for s in [-1,1]:
		block(Vector3(s*.92,ht*.5,0),Vector3(.24,ht,1.05),STONE)
		block(Vector3(s*.4,.65,-.22),Vector3(.78,1.65,.12),OAK)
		if detail:
			for i in 4:
				block(Vector3(s*.4,.25+i*.3,-.15),Vector3(.75,.05,.05),"986337")
				for k in 4:
					var v=Vector3(s*(.11+k*.184),.25+i*.3,-.13)
					bar(v,v+Vector3.BACK*.045,.028,GOLD)
			bar(Vector3(s*.162,.67,-.175),Vector3(s*.162,.67,-.087),.065,GOLD)
	block(Vector3(0,ht,0),Vector3(2.84,.19,1.48),BASE)
	hall(Vector3.UP*(ht+.08),1.25,.7,1,true)
func wharf():
	block(Vector3(0,-.55,-1),Vector3(8.35,1.36,5.6),STONE,.94)
	hall(Vector3(-1.36,.13,-1.25),1.38,.96,2,true)
	hall(Vector3(2.02,.13,-1.25),1.07,.77,1)
	for x in [-2.6,.18,2.95]:
		for i in (20 if detail else 1):
			block(Vector3(x,.15,1.88+i*.32 if detail else 4.92),Vector3(1.48,.21,.304 if detail else 6.4),"9d6943" if i%3 else "835338")
		for i in 5:
			for s in [-1,1]:bar(Vector3(x+s*.68,-2.8,2.+i*1.46),Vector3(x+s*.68,.55,2.+i*1.46),.103,OAK)
	block(Vector3(0,.15,2.25),Vector3(8,.19,1.),"885d3c")
	roof(Vector3(.18,1.69,2.24),1.42,.84,.64)
	for x in [-.87,1.21]:
		for z in [1.73,2.75]:bar(Vector3(x,.18,z),Vector3(x,1.67,z),.066,RED)
func make(kind,level,style,nearby,look=0):
	aesthetic=look
	detail=nearby
	region=style
	tile=["35485a","374d4d","493e39"][style]
	trim=["728792","658b83","a17c54"][style]
	if aesthetic:
		tile=["","243734","221f29","284385"][aesthetic]
		trim=["","97a697","bb7143","74c4cd"][aesthetic]
	random.seed=level*51+style
	if kind=="port":wharf()
	elif kind=="gate":
		wall(7.7,2.48,true)
		for s in [-1,1]:
			block(Vector3(s*4.85,.88,0),Vector3(2.52,4.22,2.65),BASE,.82)
			hall(Vector3(s*4.85,2.99,0),1.12,.98,2,true)
			hall(Vector3(s*2.7,.03,-2.5),.82,.74,1)
	else:
		var r=3.45+.53*level
		var h=1.37+.17*level
		block(Vector3(0,-.54,0),Vector3(2*r,1.12,2*r),"ae9878")
		block(Vector3(0,.055,0),Vector3(1.45,.04,2*r+.3),"d1b78d")
		for j in 4:
			var turn=Basis(Vector3.UP,j*PI*.5)
			frame=Transform3D(turn,turn*Vector3(0,0,r))
			wall(r,h,j==0 or (level>=3 and j==2))
			frame=Transform3D.IDENTITY
			var corner=turn*Vector3(r,0,r)
			block(corner+Vector3.UP*(h*.5-.13),Vector3(1.46,h+.62,1.46),BASE,.9)
			hall(corner+Vector3.UP*(h+.17),.64,.6,1)
		var podium=Vector3(0,.065,-r*.43)
		block(podium+Vector3.UP*.25,Vector3(4.5,.5,2.8),STONE,.91)
		for i in 5:block(podium+Vector3(0,i*.095,1.86-i*.13),Vector3(1.62,.12,.16),"d8c4a4")
		hall(podium+Vector3.UP*.5,1.48+level*.1,1.0,2+int(level>=3),true)
		for s in [-1,1]:
			for j in 3:
				hall(Vector3(s*(r-1.5),.07,(j-1)*r*.55),.71+random.randf()*.18,.62,1+int(j==2 and level>=2))
			if level>2:hall(Vector3(s*1.75,.07,2.15),.62,.56,1)
	return mesh("masonry",preload("res://game/masonry.gdshader"))
