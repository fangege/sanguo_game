extends "res://game/sculpt.gd"
# Multiple tilted crowns with a shaded underside and torn silhouettes.
func make(cedar,look=0):
	if look==4:
		for j in (5 if cedar else 8):
			var a=j*2.4
			var t=j/7.
			var r=.49-j*.074 if cedar else .295-.075*t
			var offset=0. if cedar else .265*(1.-t)
			var x=cos(a)*offset
			var z=sin(a)*offset
			var y=j*.175-.4 if cedar else t*.51-.25
			var tone=Color.WHITE.darkened(.37-.34*t)
			loft([[y-.06,r*.72,r*.76,z,x],[y,r,r,z,x],[y+.17,r*.65,r*.7,z,x],[y+(.42 if cedar else .245),.02,.02,z,x]],tone,8)
		return mesh()
	if look==3:
		for i in 4:
			var w=1.-.19*i
			block(Vector3(0,-.32+.23*i,0),Vector3(w,.25,w),Color.WHITE.darkened(.32-i*.08))
		return mesh()
	if look==1:
		for i in 5:
			var r=.48-i*.069
			var y=i*.185-.4
			loft([[y,r,r],[y+.11,r*.76,r*.76],[y+.34,.02,.02]],Color.WHITE.darkened(.26-i*.04),12)
		return mesh()
	var rng=RandomNumberGenerator.new()
	rng.seed=1234 if cedar else 4321
	for branch in (10 if cedar else 12):
		var angle=branch*2.399
		var f=branch/11.
		var size=(.5*(1.-f*.75) if cedar else .236)*(.74 if look==2 else 1.)
		var offset=Vector3(cos(angle),0,sin(angle))*(.016 if cedar else .29*(1.-f*.64))
		var center=offset+Vector3.UP*(-.37+f*.88 if cedar else -.25+f*.53)
		var a=center+Vector3.UP*(.33 if cedar else .21)
		var b=center-Vector3.UP*.13
		var tips=[]
		for j in 10:
			var u=TAU*j/10+angle
			var radius=size*rng.randf_range(.62,1.14)
			tips.append(center+Vector3(cos(u)*radius,rng.randf_range(-.065,.044),sin(u)*radius))
		for j in 10:
			var col=Color.WHITE.darkened(rng.randf_range(.0,.25)+(1.-f)*.21)
			var p=tips[j]
			var q=tips[j-1]
			var mid=(p+q)*.5
			quad(p,q,a,a,col)
			quad(q,p,b,b,col.darkened(.37))
	return mesh()

func crag():
	for k in 3:
		var x=[.0,.29,-.26][k]
		var z=[.0,-.16,.19][k]
		var r=[.39,.28,.21][k]
		var h=[.81,.47,.32][k]
		loft([[-.48,r,r,z,x],[h*.28,r*.94,r,z,x],[h,r*.69,r*.68,z+.07,x-.075]],"90877f",7)
		loft([[h,r*.7,r*.69,z+.07,x-.075],[h+.05,r*.62,r*.65,z+.07,x-.075]],"b7bd83",7)
	return mesh()
