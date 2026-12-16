extends "res://game/citadel.gd"
# Heroic map landmarks. The battlefield keeps the standard Town mesh.
func eave(p,w,d,h,side,u,t):
	var tip=super.eave(p,w*1.08,d*1.08,h,side,u,t)
	return tip+Vector3.UP*(.39*h*pow(absf(u),4.)*(1.-t))

func watch(p,r,h):
	var saved=frame
	frame=frame.translated_local(p)
	loft([[-.7,r*1.14,r*1.14],[h*.72,r*.94,r*.94],[h,r,r]],"67564a",8)
	for y in [.24,h-.17,h]:
		loft([[y,r*1.04,r*1.04],[y+.14,r*1.06,r*1.06]],"bc9363",8)
	loft([[h+.1,r*.8,r*.8],[h+.9,r*.8,r*.8]],"763221",8)
	for i in (8 if detail else 4):
		var ray=Vector3.RIGHT.rotated(Vector3.UP,i*PI*(.25 if detail else .5))
		var foot=ray*r*.84+Vector3.UP*(h+.12)
		bar(foot,foot+Vector3.UP*.8,.067,"e9a649")
		if detail:bar(foot+Vector3.UP*.46,foot+Vector3.UP*.46+ray*.1,.116,"ffb638")
	roof(Vector3.UP*(h+.94),1.22*r,1.22*r,.92*r)
	loft([[h+.88+.92*r,.1,.1],[h+1.45+.92*r,.008,.008]],GOLD,8)
	frame=saved

func landmark(kind,level,side,nearby,capital):
	detail=nearby
	tile={"wei":"245792","wu":"11766a","shu":"b33821"}.get(side,"475671")
	trim="f0b94e"
	var r=3.45+.53*level
	if kind=="port":
		wharf()
		watch(Vector3(-3.42,0,-2.66),.88,1.86)
		for k in 3:
			var o=Vector3(1.64,.16,3.1+1.19*k)
			loft([[o.y,.46,.55,o.z,o.x],[.56,.65,.72,o.z,o.x]],"8e4721",10)
			if k==1:bar(o,o+Vector3.UP*2.7,.055,OAK)
	elif kind=="gate":
		wall(7.35,2.31,true)
		for d in [-1,1]:
			watch(Vector3(d*5.65,0,0),1.66,3.33)
			watch(Vector3(d*2.02,0,0),.86,2.51)
	else:
		var h=1.15+.18*level
		block(Vector3(0,-.65,0),Vector3(2*r+.2,1.36,2*r+.2),"ae8553",.97)
		for j in 4:
			var turn=Basis(Vector3.UP,j*PI*.5)
			frame=Transform3D(turn,turn*Vector3(0,0,r))
			wall(r,h,j==0 or (j==2 and capital))
			frame=Transform3D.IDENTITY
			watch(turn*Vector3(r,0,r),.9 if not capital else 1.1,h+.3)
		var throne=Vector3(0,.09,-r*.32)
		for j in 3:
			block(throne+Vector3.UP*(.15+j*.25),Vector3(5.4-j*.42,.3,3.87-j*.25),"c8a271",.93)
		if detail:
			# Central ramp, lantern plinths and flanking rows of banners.
			for j in 7:
				var step_height=(j+1)*.107
				block(throne+Vector3(0,step_height*.5,3.06-j*.19),Vector3(1.74,step_height,.22),"c8a271")
			for d in [-1,1]:
				var foot=throne+Vector3(d*.94,.16,3.18)
				bar(foot,foot+Vector3(0,.68,-1.27),.089,CLAY)
				for k in 3:
					var post=foot+Vector3(0,.34*k,-.635*k)
					bar(post,post+Vector3.UP*.3,.065,STONE)
					bar(post+Vector3.UP*.3,post+Vector3.UP*.39,.091,GOLD,.03)
				var standard_at=Vector3(d*2.09,.05,r-1.48)
				bar(standard_at,standard_at+Vector3.UP*3.35,.055,OAK)
				var edge=standard_at+Vector3.UP*3.12
				bar(edge-Vector3.RIGHT*.41,edge+Vector3.RIGHT*.41,.037,GOLD)
				block(edge-Vector3.UP*.61,Vector3(.64,1.2,.048),tile)
				for y in [-.15,-1.1]:block(edge+Vector3.UP*y,Vector3(.66,.067,.063),GOLD)
				bar(edge+Vector3.UP*.18,edge+Vector3.UP*.55,.093,GOLD,.005)
		var floors=4 if capital else 2+int(level>=3)
		hall(throne+Vector3.UP*.78,1.84,1.31,floors,true)
		for d in [-1,1]:
			for j in 2:hall(Vector3(d*(r-1.18),.11,(j-.5)*r*.81),.69,.75,1+int(capital and not j))
			if detail:
				for j in 4:
					var a=Vector3(d*1.18,.11,r-.9-j*.65)
					block(a,Vector3(.28,.27,.28),BASE,.83)
					bar(a,a+Vector3.UP*.9,.049,OAK)
					bar(a+Vector3.UP*1.08,a+Vector3.UP*1.19,.174,OAK,.046)
					bar(a+Vector3.UP*.82,a+Vector3.UP*1.08,.126,"ffb638")
	var keep=mesh("hero_keep",preload("res://game/themes/hero_keep.gdshader"))
	keep.surface_get_material(0).set_shader_parameter("atlas",load("res://art/hero_atlas.webp"))
	return keep

func standard(side):
	var cloth={"wei":"428afa","wu":"16d397","shu":"ff4431"}.get(side,"ded2bf")
	bar(Vector3.DOWN*1.94,Vector3.UP*.28,.045,OAK)
	bar(Vector3.UP*.25,Vector3.UP*.58,.108,GOLD,.006)
	for i in 12:
		for j in 8:
			var color=GOLD if j in [0,7] or absi(i-5)+absi(j-4)==2 else cloth
			var a=Vector3(.17*i,-.15*j,0)
			var b=a+Vector3(.17,0,0)
			var drop=Vector3.DOWN*.15
			if i<11 or j in [0,1,6,7]:quad(a,b,b+drop,a+drop,color)
	return mesh("hero_flag",preload("res://game/themes/hero_flag.gdshader"))
