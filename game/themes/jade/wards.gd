extends "res://game/citadel.gd"
# One local mesh per silhouette. +Z is the city gate, aligned with a real road.
const MAT=preload("res://game/themes/jade/wards.gdshader")
const RADII=[3.46,4.82,5.74,6.88,8.33]
var roof_color="314c54"
var stone="8e8269"
var lime="f6e6bf"
var beam="983c24"
var edge="87978b"
var blossom="e9ad91"
var accents="deb35f"
var wet=false
var dry=false
var snow=false
var tier=1
var variant=0
var palace=false

func canopy(at,w,d,h,royal=false):
	# Sweep four curved slopes. Keep the ridge and eave profiles at both LODs.
	var count=8 if detail and royal else 4 if detail or royal else 2
	var rings=3 if detail else 2
	for side in 4:
		for j in count:
			var u=j*2./count-1.
			var v=(j+1)*2./count-1.
			var a=eave(at,w,d,h,side,u,0.)
			var b=eave(at,w,d,h,side,v,0.)
			var lip=Vector3.DOWN*minf(.112,h*.19)
			quad(a+lip,b+lip,b,a,accents if royal else edge)
			for k in range(1,rings+1):
				var c=eave(at,w,d,h,side,u,float(k)/rings)
				var f=eave(at,w,d,h,side,v,float(k)/rings)
				quad(a,b,f,c,roof_color)
				if j==0 and (royal or detail):bar(a,c,.048,accents if royal else edge,.041,4)
				a=c
				b=f
	var ridge=maxf(.16,w-d*.76)
	var tip=at+Vector3.UP*(h*1.12)
	block(tip,Vector3(2.*ridge+.14,.11,.115),accents if royal else edge)
	if royal or detail:
		for side in [-1,1]:
			var fin=tip+Vector3.RIGHT*side*ridge
			bar(fin,fin+Vector3(.14*side,.15,0),.072,accents,.042,4)

func lodge(p,w,d,h,royal=false):
	var col=beam if royal else lime
	block(p+Vector3.UP*h*.47,Vector3(w*1.53,h,d*1.45),col)
	for s in [-1,1]:
		var wall=p+Vector3(0,h*.48,s*d*.74)
		block(wall,Vector3(w*1.37,h*.5,.065),"392927")
		var bays=6 if royal and detail else 4 if royal else 2
		for i in bays+1:
			var x=(i*2./bays-1.)*w*.71
			block(wall+Vector3(x,0,s*.04),Vector3(.09,h,.094),beam)
			if detail and i<bays:
				block(wall+Vector3(x+w*.71/bays,h*.1,s*.04),Vector3(w*.89/bays,h*.21,.054),"fbc375" if royal else "c29a66")
	block(p+Vector3.UP*(h-.115),Vector3(w*1.84,.17,d*1.7),"553729")
	canopy(p+Vector3.UP*h,w,d,minf(w*.49,d*.84),royal)

func tree(x,z,size,petals=false):
	var root=frame
	frame=root.translated_local(Vector3(x,.09,z)).scaled_local(Vector3.ONE*size)
	bar(Vector3.ZERO,Vector3(.1,1.88,0),.13,"563521",.065,5)
	for j in (6 if detail else 3):
		var ray=Vector3.RIGHT.rotated(Vector3.UP,j*2.4+z)
		var offset=ray*(.48-.072*j)+Vector3.UP*(1.6+j*.13)
		if detail:bar(Vector3.UP*.79,offset,.052,OAK,.042,4)
		frame.origin=root*Vector3(x,.09,z)+root.basis*offset*size
		var leaf=Color([["285e45","619240","8bab47"],["bc6652","ec9683",blossom]][int(petals)][j%3])
		leaf.a=.5
		loft([[-.42,.35,.35],[0,.79,.66],[.42,.52,.44],[.58,.15,.12]],leaf,6)
		frame.origin=root*Vector3(x,.09,z)
	frame=root

func curtain(r,h,gate):
	var gap=.91+.07*tier if gate else 0.
	for side in [-1,1]:
		var mid=(r+gap)*.5*side
		var l=r-gap
		block(Vector3(mid,h*.5-.32,0),Vector3(l+.06,h+.64,.82),stone)
		block(Vector3(mid,h-.02,0),Vector3(l+.06,.18,.91),"514d42")
		var n=ceili(l/.79)
		for j in n:
			block(Vector3(side*(gap+l*(j+.5)/n),h+.18,.22),Vector3(l*.61/n,.32,.36),stone)
	if not gate:return
	block(Vector3(0,h*.42,0),Vector3(gap*2,h*.84,.44),"4e261c")
	block(Vector3(0,h*.88,0),Vector3(2*gap+.5,.44,1.28),stone)
	for side in [-1,1]:
		block(Vector3(gap*side,h*.46,.39),Vector3(.2,h,.26),beam)
		if detail:
			for j in 3:block(Vector3(.51*gap*side,.3+.42*j,.23),Vector3(gap*.88,.06,.08),accents)
		block(Vector3((gap+.31)*side,h*.68,.54),Vector3(.28,.59,.28),"f56e32")
	lodge(Vector3.UP*(h+.09),gap+.76,.95,.99,true)

func assemble(c,nearby,capital,climate):
	detail=nearby
	tier=clampi(c.level,1,5)
	variant=int(c.p)%3
	palace=capital or tier==5
	wet=climate in ["river","palm","basin"]
	dry=climate in ["gobi","steppe"]
	snow=climate=="snow"
	aesthetic=1 if wet else 0
	if wet:
		roof_color="26535a" if climate!="basin" else "23434c"
		stone="908c77"
		lime="fff2d4"
		blossom="fac7bb"
	elif dry:
		roof_color="714133"
		stone="c49960"
		lime="e6bd88"
		edge="bb8451"
	elif snow:
		roof_color="8399a3"
		stone="7b786e"
		edge="f5f3dd"
		blossom="e9eef7"
	else:
		roof_color="2c4356" if variant else "383f4d"
		stone="98856f"
	var r=RADII[tier-1]
	var h=1.2+.25*tier+(.21 if dry else 0.)
	var court=-r*.34
	var under=.34+.23*tier
	var w=r*.44
	var d=r*.25
	var ht=1.47+.18*tier
	block(Vector3(0,-.54,0),Vector3(2*r+.03,1.21,2*r+.03),"b4a178")
	block(Vector3(0,.086,.31*r),Vector3(w*.78,.055,1.35*r),"e3c38d")
	if tier>1:
		for j in 4:
			frame=Transform3D(Basis(Vector3.UP,PI*.5*j),Vector3(0,0,r).rotated(Vector3.UP,PI*.5*j))
			curtain(r,h,j==0)
		frame=Transform3D.IDENTITY
		for x in [-1,1]:
			for z in [-1,1]:
				var foot=Vector3(x*r,0,z*r)
				var breadth=.67+.074*tier
				block(foot+Vector3.UP*(h*.5-.08),Vector3(breadth*1.76,h+.86,breadth*1.76),stone,.88)
				lodge(foot+Vector3.UP*(h+.34),breadth,breadth*.89,.69+.05*tier)
	else:
		for i in [-1,1]:
			block(Vector3(i*r,.42,0),Vector3(.23,.94,2*r),stone)
			block(Vector3(i*r*.62,.42,r),Vector3(r*.76,.94,.24),stone)
			block(Vector3(i*.92,.9,r),Vector3(.2,1.88,.2),beam)
		canopy(Vector3(0,1.82,r),1.25,.53,.54)
		block(Vector3(0,.42,-r),Vector3(2*r,.94,.23),stone)
	# Terraced audience hall and processional stair.
	block(Vector3(0,under*.48,court),Vector3(w*2.,under,d*2.),stone,.95)
	block(Vector3(0,under,court),Vector3(w*2.01,.13,d*2.),lime)
	var steps=8 if nearby else 4
	for j in steps:
		var t=(j+1.)/steps
		block(Vector3(0,under*t*.5,court+d+w*.47*(1.-t)),Vector3(w*.69,t*under,w*.48/steps+.05),"d3b793")
	var top=under+.09
	lodge(Vector3(0,top,court),w,d,ht,true)
	top+=ht
	var floors=3 if palace and tier>=4 else 2 if tier>=2 else 1
	for j in range(1,floors):
		top+=d*.24
		w*=.76
		d*=.78
		lodge(Vector3(0,top,court),w,d,ht*.69,true)
		top+=ht*.69
	for side in [-1,1]:
		var n=tier+1 if tier>1 else 2
		var step=1.49*r/n
		for j in n:
			var z=-r*.74+(j+.5)*step
			var x=r*side*(.626+.039*sin(variant+j))
			if (j==1 and (side==1 or tier>2)) or (j==n-1 and tier>2):
				tree(x,z,.63+.12*tier,not dry and (side==1 or wet))
				continue
			var size=r*(.195 if tier>1 else .247)
			lodge(Vector3(x,.11,z),size,step*.469,.87+.12*((variant+j+int(side)+1)%3))
			if j>=n/2 and tier>=3:
				var pos=Vector3(side*r*.315,.14,z)
				block(pos+Vector3.UP*.27,Vector3(.85,.51,.9),"926344")
				for k in [-1,1]:
					block(pos+Vector3(side*.37,.58,k*.42),Vector3(.085,1.13,.084),OAK)
				for k in 3:
					var z0=k*.36-.54
					var shade="ce5022" if j%2 else "eea536"
					quad(pos+Vector3(-.56,.92,z0),pos+Vector3(-.56,.92,z0+.36),pos+Vector3(.56,1.16,z0+.36),pos+Vector3(.56,1.16,z0),shade if k!=1 else lime)
		if tier>=3:
			lodge(Vector3(side*r*.244,.11,-r*.767),r*.215,r*.121,1.)
		if tier>=4:
			# Ceremonial towers beside the entrance avenue.
			var pos=Vector3(side*r*.25,.12,r*.665)
			block(pos+Vector3.UP*.82,Vector3(.91,1.64,.98),stone,.85)
			lodge(pos+Vector3.UP*1.64,.74,.62,.66)
		elif tier==2 and side==-1:
			tree(-r*.36,.23*r,.69,wet)
	var result=mesh("valley_ward",MAT)
	result.set_meta("mast",Vector3(0,top+d*.84,court))
	result.set_meta("climate",climate)
	result.set_meta("pick_bounds",[AABB(Vector3(-r,0,-r),Vector3(2*r,h+.3,r*2)),AABB(Vector3(-w*1.3,h,court-d*1.2),Vector3(w*2.6,top+d*.85-h,d*2.4))])
	return result
