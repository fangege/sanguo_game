extends "res://game/themes/jade/craft.gd"

# Branches and overlapping patches of ink. Each model is built once per LOD.
func leaf(p,size,dye,rings=6):
	var saved=frame
	frame=frame.translated_local(p)
	loft([[-size.y*.62,.48*size.x,.51*size.z],[-size.y*.22,size.x,size.z],[size.y*.48,.83*size.x,.78*size.z],[size.y,.30*size.x,.32*size.z]],dye,rings)
	frame=saved

func tree(id,far):
	var hues=[["314c30","668037","92a84d"],["234639","41704b","81a652"],["984b40","d97875","ffc0a2"],["263932","3a5941","758252"],["805126","c88a39","f2bd55"],["425e36","809242","b2c65e"]][id]
	var pine=id==3
	var willow=id==5
	var elbow=Vector3(-.23,.91,.04)
	var tip=Vector3(.21,1.84,.08)
	var oak="5d422c"
	bar(Vector3.DOWN*.42,elbow,.18,oak,.108,6)
	bar(elbow,tip,.12,oak,.076,6)
	var count=5 if far else 8
	for j in count:
		var t=float(j)/count
		var ray=Vector3(cos(j*2.4),0,sin(j*2.4))
		var base=elbow.lerp(tip,t)
		var to=ray*(1.-t*.63)+Vector3.UP*(1.48+t*(1.53 if pine else 1.24))
		var fork=base.lerp(to,.64)-Vector3.UP*.23
		if not far:
			bar(base,fork,.078,oak,.044,4)
			bar(fork,to,.051,oak,.022,4)
		var f=.73+.13*sin(j*3.7)
		var width=Vector3(f,(.26 if pine else .59)*f,f*.88)
		leaf(to,width,hues[0] if j<2 else hues[1],5 if far else 7)
		if not far:
			for n in 2:
				var patch=to+ray.rotated(Vector3.UP,1.57*n)*.32+Vector3.UP*width.y*.56
				leaf(patch,width*.65,hues[2 if j%3 else 1],5)
		if willow:
			for n in (2 if far else 5):
				var v=to+ray.rotated(Vector3.UP,n*1.3)*.48
				bar(v,v+ray*.13-Vector3.UP*(.92+.46*sin(n+j)),.11,hues[1+n%2],.012,4)
	leaf(Vector3(.06,2.94 if pine else 2.67,0),Vector3(.72,.21 if pine else .54,.64),hues[2],7)

func specimen(id,far):
	if id<=5:tree(id,far)
	elif id==6:
		for j in (5 if far else 14):
			var p=Vector3(.51*cos(j*2.4),-.25,.4*sin(j*2.4))
			var end=p+Vector3(.21*sin(j),.63+.46*absf(sin(j*4.6)),.16)
			bar(p,end,.052,"929952",.012,3)
			if j%2==0:bar(end,end+Vector3(.12,.29,.05),.06,"ffedbf",.021,4)
	elif id==7:
		for j in 4:
			var r=.54-.10*j
			leaf(Vector3(.24*j,.08-.05*j,sin(j*2.4)*.4),Vector3(r,r*.82,r*.86),["756f55","a89774","706956","807966"][j],6)
	elif id==8:
		for j in 6:
			var p=Vector3(cos(j*2.4)*.67,0.,sin(j*2.4)*.52)
			bar(p-Vector3.UP*.15,p+Vector3.UP*.22,.043,"75843b",.025,3)
			leaf(p+Vector3.UP*.24,Vector3(.12,.065,.12),"f9e3a3" if j%2 else "faf1de",4)
	return mesh("scroll_garden")
