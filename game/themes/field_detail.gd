extends "res://game/sculpt.gd"
# One small mesh per species, instanced together across the whole terrain chunk.
func make(kind):
	if kind=="palm":
		# Leaning ringed trunk, two levels of hanging fronds and fruit.
		for j in 8:
			var a=Vector3(.34*sin(j*.23),j*.41-.09,0)
			var b=Vector3(.34*sin((j+1)*.23),(j+1)*.41-.09,0)
			bar(a,b,.158-.008*j,"916339" if j%2 else "755135",.125-.008*j,6)
		var top=Vector3(.328,3.19,0)
		for j in 11:
			var ray=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var edge=ray.cross(Vector3.UP)
			var lift=.8 if j%2 else .3
			var prev=top
			for n in 5:
				var t=(n+1)*.2
				var tip=top+ray*(1.73*t)+Vector3.UP*(lift*t+1.85*t-2.74*t*t)
				var width=.28*sin(t*2.95)
				for sign_ in [-1,1]:
					var wing=(edge*sign_-Vector3.UP*.42)*width
					quad(prev,prev+wing,tip+wing*.65+ray*.16,tip,"679432" if j%2 else "347042")
				prev=tip
		for j in 3:
			var pos=top+Vector3(.16*cos(j*2.),-.16,.16*sin(j*2.))
			bar(pos,pos+Vector3.DOWN*.26,.124,"aa832c",.062,5)
	elif kind=="tuft":
		for j in 23:
			var dir=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var pos=dir*sqrt(j+.2)*.26
			var blade=dir.cross(Vector3.UP)*(.052+.018*cos(j*2.))
			var tip=pos+Vector3.UP*(.27+.14*sin(j*1.6))+dir*.18
			quad(pos-blade-Vector3.UP*.075,pos+blade-Vector3.UP*.075,tip+blade*.12,tip-blade*.12,["849142","9d9c52","637936","66793a"][j%4])
	elif kind=="scree":
		for j in 6:
			var v=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*(.26+.16*j)
			var r=.14+.06*cos(j*1.3)
			frame.origin=v
			loft([[-.14,r,r*.8],[r*.55,r*1.24,r],[r,r*.5,r*.44]],["767472","a79f89","6d7366"][j%3],5)
	elif kind=="grain":
		for row in 9:
			var x=(row-4)*.55
			block(Vector3(x,.015,0),Vector3(.53,.04,3.8),"805b30")
			for lane in 6:
				var p=Vector3(x,.07,(lane-2.5)*.62)
				block(p,Vector3(.35,.17,.58),"909534",.69)
				for s in [-1,1]:
					var tip=p+Vector3(s*.14,.22+.07*sin(row+lane),0)
					quad(p+Vector3(0,0,-.27),p+Vector3(0,0,.27),tip+Vector3(0,0,.27),tip-Vector3(0,0,.27),"e4b943" if row%3 else "bf9533")
	else:
		var reed=kind=="reed"
		for j in (12 if reed else 8):
			var axis=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var p=axis*sqrt(j+.3)*.17
			var tip=p+axis*.19+Vector3.UP*(.62+.26*sin(j*4.2))*(1.46 if reed else .64)
			var edge=axis.cross(Vector3.UP)*.083
			quad(p-edge,p+edge,tip+edge*.12,tip-edge*.12,"869737" if j%2 else "577632")
			if reed:
				if j%3==0:bar(tip,tip+Vector3.UP*.21,.045,"dbba78",.027,4)
			else:
				var petal=["fff4c4","ffaf39","c687f3"][j%3]
				for n in 4:
					var v=Vector3.RIGHT.rotated(Vector3.UP,n*PI*.5)*.13
					var e=v.cross(Vector3.UP)*.45
					quad(tip,tip+v*.58+e,tip+v+Vector3.UP*.052,tip+v*.58-e,petal)
				block(tip,Vector3(.076,.056,.076),"e99a2e")
	return mesh()
