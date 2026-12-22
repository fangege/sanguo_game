extends "res://game/themes/han.gd"

func hall(p,w,d,h,rise,bays=4):
	super.hall(p,w,d,h,rise,bays)
	var top=p+Vector3.UP*h
	var ridge=maxf(w-d*.85,w*.34)
	var brass="c69955"
	for sx in [-1,1]:
		var end=top+Vector3(sx*ridge,rise+.12,0.)
		bar(end,end+Vector3(.17*sx,.26,0),.085,brass,.041,5)
		for sz in [-1,1]:
			var edge=top+Vector3(sx*w,.02,d*sz)
			bar(edge,edge+Vector3(sx*.22,.21,sz*.11),.083,slate,.042,5)
			if fine:bar(end,edge,.038,brass,.025,4)
	bar(top+Vector3(-ridge,rise+.16,0),top+Vector3(ridge,rise+.16,0),.046,brass,.046,5)

func portal(p,width,open):
	super.portal(p,width,open)
	if open:
		hall(p+Vector3.UP*4.69,2.37,1.22,1.12,.79,4)
	for sign_x in [-1,1]:
		for j in 4:
			var a=PI*j/8
			var b=PI*(j+1)/8
			var base=p+Vector3(0,1.24,1.11)
			bar(base+Vector3(sign_x*cos(a),sin(a),0.),base+Vector3(sign_x*cos(b),sin(b),0.),.135,"d6b98c",.135,5)

func city(level,capital,region):
	super.city(level,capital,region)
	# Keep the central avenue, gate opening and palace steps unobstructed.
	var offsets=[[[1.85,-2.45]],[[1.4,2.2]],[[1.4,2.9],[3.4,-2.66]],[[3.5,3.73],[4.82,-4.42]],[[6.78,5.91],[2.58,6.04],[3.52,-5.42],[6.94,-5.04]]]
	for side in [-1,1]:
		for slot in offsets[level-1]:
			grove(slot[0]*side,slot[1])
	if level>=3:
		for side in [-1,1]:
			var x=side*(1.39 if level<5 else 1.59)
			for j in (2 if level<5 else 4):
				var p=Vector3(x,.12,1.42+j*1.36)
				bar(p,p+Vector3.UP*1.25,.046,"543525",.034,4)
				block(p+Vector3.UP*1.06,Vector3(.23,.32,.23),"d26432")
				block(p+Vector3.UP*1.26,Vector3(.31,.07,.31),slate)
