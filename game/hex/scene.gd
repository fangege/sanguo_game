extends RefCounted
# Presentation only. Snapshot a single order so impacts use actual resolved losses.
var valley
var sprites
var clock=0.
var age=0.
var duration=0.
var before={}
var counts=[]
var walls={}
var actor=-1
var route=[]
var action=""
var impact=.51
var target
var cell
var origin
var board
const GOLD=Color("f3cf83")
const LIGHT=Color("fff1c8")
const INK=Color("121f24")
const BLUE=Color("174976")
const RED=Color("882f24")
const GLOW=[Color("67dcff"),Color("ff9768")]

func _init():
	valley=texture("valley",true)
	sprites=texture("legions",false)

func texture(name,webp):
	var im=Image.new()
	var bytes=FileAccess.get_file_as_bytes("res://game/hex/"+name+".bin")
	var err=im.load_webp_from_buffer(bytes) if webp else im.load_png_from_buffer(bytes)
	if err!=OK:
		push_error("Missing battlefield texture "+name)
		return null
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func reset(b):
	board=b
	age=0.
	duration=0.
	actor=-1
	before={}
	route=[]

func tick(dt):
	clock+=dt
	age+=dt

func point(p):
	return Vector2(59.+83.*(p.x+p.y*.5),124.+72.*p.y)

func snapshot():
	board.trace=[]
	return [board.units.duplicate(true),board.army.count.duplicate(),board.forts.duplicate()]

func animate(saved):
	if not board.trace:return .07
	before=saved[0]
	counts=saved[1]
	walls=saved[2]
	var start=board.trace[0]
	var end=board.trace[1]
	cell=end
	origin=point(start)
	target=point(end)
	actor=-1
	route=[]
	for v in before.values():
		if v.p!=start or v.s!=board.phase or v.done:continue
		var now=board.units.get(v.id)
		if now and (now.done or now.p!=start):
			actor=v.id
			break
	if actor<0:
		duration=0.
		return .08
	age=0.
	var u=before[actor]
	impact=.48
	if board.units[actor].p!=start:
		action="行军"
		var pos=end
		while pos!=start and board.prev.has(pos):
			route.push_front(point(pos))
			pos=board.prev[pos]
		route.push_front(origin)
		duration=.2+.125*(route.size()-1)
	else:
		action=u.skill if u.skill else ["短兵","盾击","长枪","射箭","冲击","冲击","投石","","射箭"][u.k]
		duration=.8 if u.k in [0,1,2,4,5] else 1.
		if walls.get(end,0)>0 and board.forts[end]==0:duration=1.35
	return duration

func active():
	return actor>=0 and age<duration

func time():
	return clampf(age/maxf(.001,duration),0.,1.)

func position(u):
	var c=point(u.p)
	if not active():return c
	var t=time()
	if u.id==actor:
		if action=="行军":
			var f=t*(route.size()-1)
			var j=mini(floori(f),route.size()-2)
			return route[j].lerp(route[j+1],f-j)-Vector2(0,absf(sin(f*TAU))*3)
		if action in ["冲击","长枪","盾击","短兵"]:
			return origin.lerp(target,.68*smoothstep(0.,impact,t)*(1.-smoothstep(impact,.92,t)))
	if c==target and t>impact and action!="行军":
		c.x+=sin((t-impact)*55)*maxf(0.,1.-(t-impact)*5)*5.
	return c

func sprite(h,k,s,f,c,scale_=1.,tint=Color.WHITE):
	var size=Vector2.ONE*96.*scale_
	h.draw_texture_rect_region(sprites,Rect2(c-size*.5,size),Rect2(f*192+s*768,k*192,192,192),tint)

func banner(h,c,s):
	h.draw_line(c+Vector2(0,14),c+Vector2(0,-11),Color("352619"),2.)
	var m=2.*sin(clock*4.+c.x)
	var poly=PackedVector2Array([c+Vector2(0,-10),c+Vector2(15,-9+m),c+Vector2(11,-4+m),c+Vector2(15,1+m),c+Vector2(0,1)])
	h.draw_colored_polygon(poly,RED if s else BLUE)
	h.draw_polyline(poly,GOLD,1.,true)
	h.draw_circle(c+Vector2(0,-11),2,GOLD)

func base(h):
	h.draw_texture_rect(valley,Rect2(0,66,1140,694),false)
	for i in 44:
		var y=fmod(clock*12.+i*91.7,675.)+74.
		var x=577.75-20.75*cos((y-124.)*PI/72.)+sin(i*6.7)*16.
		if absf(fposmod(y-196.+108.,216.)-108.)<17:continue
		h.draw_line(Vector2(x,y),Vector2(x+6,y-1),Color(1.,1.,.91,.27+.21*sin(i+clock*3.)),1.3,true)

func buildings(h):
	var forts=walls if active() and time()<impact else board.forts
	var side=1-board.army.attacker
	for p in forts:
		var city=p==board.city
		var c=point(p)
		var hp=forts[p]
		sprite(h,(8 if city else 9) if hp else 10,side,0,c-Vector2(0,7))
		if hp:
			banner(h,c+Vector2(22,-26),side)
			var fill=clampf(float(hp)/(board.spec.gate_hp*(1. if city else .45)),0.,1.)
			h.draw_rect(Rect2(c.x-23,c.y-35,46,6),INK)
			h.draw_rect(Rect2(c.x-22,c.y-34,44*fill,4),GOLD)
			if fill>.6:continue
		for i in 4:
			var a=fposmod(clock*.7+i*.25,1.)
			h.draw_circle(c+Vector2(16+6*sin(5*a),-6-28*a),3.+6*a,Color(.15,.16,.15,.48*(1.-a)))
			h.draw_circle(c+Vector2(16+3*sin(clock*9.+i),-4-3*i),4.-i*.6,Color(1.,.3+.14*i,.06,.65))

func tokens(h,selected):
	var delayed=active() and action!="行军" and time()<impact
	var list=before if delayed else board.units
	var nums=counts if delayed else board.army.count
	var sorted=list.values()
	sorted.sort_custom(func(a,b):return position(a).y<position(b).y if position(a).y!=position(b).y else a.k<b.k)
	for u in sorted:
		if u.k==8:continue
		var c=position(u)
		var playing=active() and actor==u.id
		var alive=not u.done or u.s!=board.phase
		var tint=Color.WHITE if alive or playing else Color(.72,.74,.77)
		var f=int(clock*1.65+u.id)%4
		if playing:
			f=int(age*13.)%4 if action=="行军" else mini(3,int(time()*6))
		if u.k==6 and not playing:f=0
		var town=u.p in board.forts and board.forts[u.p]>0 and not playing
		var stacked=u.k==7 and (town or board.occupant(u.p)!=-1)
		if stacked:
			h.portrait(u.title,c.x+14,c.y-22,24)
			h.draw_rect(Rect2(c.x+13,c.y-23,26,26),GOLD if selected==u.id else GLOW[u.s],false,1.5)
			continue
		if selected==u.id or playing:
			h.draw_arc(c+Vector2(0,4),30,0,TAU,48,Color(1,.86,.43,.7+.25*sin(clock*6)),2.3,true)
		if u.k==7:
			sprite(h,7,u.s,f,c+Vector2(0,1),1.26,tint)
			h.portrait(u.title,c.x-30,c.y-29,23)
		else:
			sprite(h,u.k,u.s,f,c+Vector2(-17,5) if town else c-Vector2(0,6),.62 if town else 1.,tint)
		var label=u.title if u.k==7 else ["民","盾","枪","弓","轻","重","投"][u.k]+" "+str(nums[u.id])
		var col=BLUE if u.s==0 else RED
		var mid=c+Vector2(0,23)
		var rim=GOLD if selected==u.id else GLOW[u.s] if alive else Color("8b8b7b")
		var tab=PackedVector2Array([mid+Vector2(-35,0),mid+Vector2(-28,-10),mid+Vector2(28,-10),mid+Vector2(35,0),mid+Vector2(28,10),mid+Vector2(-28,10),mid+Vector2(-35,0)])
		h.draw_colored_polygon(tab.slice(0,6),col if alive else col.darkened(.44))
		h.draw_polyline(tab,rim,1.3,true)
		h.center(mid.x,mid.y-9,label,13,LIGHT)
		if u.k<7:
			h.draw_rect(Rect2(mid.x-24,mid.y+9,48,3),INK)
			h.draw_rect(Rect2(mid.x-24,mid.y+9,48.*nums[u.id]/board.army.initial[u.id],2),Color("7ae3ae"))
		if u.guard:h.center(mid.x+27,mid.y-10,"守",11,GOLD)

func effects(h):
	if not active():return
	var t=time()
	var dir=origin.direction_to(target)
	var s=clampf(t/impact,0.,1.)
	if action=="行军":
		var c=position(board.units[actor])
		for i in 8:
			var p=fposmod(i*.17+age*3.,1.)
			h.draw_circle(c-dir*(10+20*p)+Vector2(sin(i)*12,8+cos(i)*4),2.+4*p,Color(.88,.77,.53,.42*(1.-p)))
		return
	var tint={"火攻":"ff6926","水击":"5bdeff","回血":"6bff96","瘟疫":"b3d648","雷击":"beccff","离间":"db88ff"}.get(action,"ffbf54")
	var color=Color(tint)
	if s<1.:
		match action:
			"射箭","投石":
				var stone=action=="投石"
				if stone:
					var pts=PackedVector2Array()
					for j in 17:
						var k0=s*j/16.
						pts.append(origin.lerp(target,k0)-Vector2(0,272*k0*(1.-k0)+10))
					h.draw_polyline(pts,Color("ffb44855"),4.,true)
					h.draw_polyline(pts,Color("ffec9966"),1.4,true)
				for i in (1 if stone else 5):
					var q=maxf(0.,s-i*.025)
					var a=origin.lerp(target,q)+dir.orthogonal()*((i-2)*5 if not stone else 0)
					var high=68 if stone else 24+i*3
					var v=a-Vector2(0,high*4*q*(1.-q)+10)
					var slope=(target-origin-Vector2(0,high*4*(1.-2*q))).normalized()
					if stone:
						h.draw_circle(a,6,Color("14151680"))
						for j in 6:h.draw_circle(v-slope*4*j,7.-j,Color(1.,.51,.1,.76-.12*j))
						h.draw_circle(v,7,INK)
						h.draw_circle(v-Vector2(2,2),4,Color("999988"))
					else:
						h.draw_line(v-19*slope,v,INK,3.,true)
						h.draw_line(v-17*slope,v,LIGHT,1.5,true)
						h.draw_circle(v,2,Color.WHITE)
			"冲击","长枪","盾击","短兵":
				var c=origin.lerp(target,.8*s)
				for i in 5:
					var v=c+dir.orthogonal()*(i-2)*7.
					h.draw_line(v-dir*32.,v,Color(1.,.86,.42,.3+s*.45),2.,true)
			"雷击":
				var v=target-Vector2(0,134)
				for i in range(1,10):
					var a=target+Vector2(0 if i==9 else 13*sin(i*31.+clock*44),-134+134.*i/9.)
					h.draw_line(v,a,Color("939aff88"),9.,true)
					h.draw_line(v,a,LIGHT,2.4,true)
					v=a
			_:
				for i in 18:
					var v=origin.lerp(target,s)+Vector2.from_angle(6.*s+i*.35)*(6+9*s)
					h.draw_circle(v,5,Color(color,.65))
		return
	var k=(t-impact)/(1.-impact)
	var wall=walls.get(cell,0)
	var collapse=wall and board.forts[cell]==0
	var radius=63 if collapse else 40
	if action in ["火攻","水击","瘟疫","回血","离间"]:
		for i in 12:
			var v=target+Vector2.from_angle(i*PI/6.)*(9.+22.*k)
			var dy=fmod(k*2.+i*.11,1.)
			v.y-=dy*39.
			var glow=Color(color,1.-k)
			if action=="回血":
				h.draw_line(v-Vector2(4,0),v+Vector2(4,0),glow,2.)
				h.draw_line(v-Vector2(0,4),v+Vector2(0,4),glow,2.)
			else:
				h.draw_circle(v,8.-dy*5.,Color(color,.43*(1.-k)))
				h.draw_circle(v,4.-dy*3.,glow)
	h.draw_arc(target,5+radius*sqrt(k),0,TAU,42,Color(color,1.-k),4.*(1.-k)+.3,true)
	h.draw_circle(target,23*(1.-k),Color(LIGHT,.7*(1.-k)))
	for i in (36 if collapse else 17):
		var v=Vector2.from_angle(i*2.4)
		var a=target+v*(8.+k*(radius-10+i%6*4))+Vector2(0,34*k*k-24*k)
		if collapse or action in ["火攻","投石"]:
			h.draw_circle(a,3.+7*k,Color(.18,.16,.14,.4*(1.-k)))
		if collapse and i%2:h.draw_rect(Rect2(a,Vector2(7,5)),Color(.33,.31,.26,1.-k))
		else:h.draw_line(a-v*6.,a,Color(color,1.-k),2.6,true)
	if action in ["冲击","长枪","盾击","短兵"]:
		h.draw_arc(target,24.+k*14,dir.angle()-1.6,dir.angle()+1.6,20,Color(LIGHT,1.-k),5.,true)
	if wall and wall!=board.forts[cell]:
		number(h,target,"城破" if collapse else "-"+str(wall-board.forts[cell]),k,GOLD)
	for id in 14:
		var lost=counts[id]-board.army.count[id]
		if not lost:continue
		var c=point(before[id].p)
		if id==actor:
			if k<.3:continue
			h.draw_arc(c,19.+10*k,0,TAU,32,Color(1.,.45,.24,1.-k),2.,true)
		number(h,c,("反击 " if id==actor else "")+("-" if lost>0 else "+")+str(absi(lost)),k,Color("ff9574") if lost>0 else Color("7cffbc"))

func number(h,c,label,k,color):
	var y=c.y-24-31*k
	h.center(c.x+1,y+2,label,21,INK)
	h.center(c.x,y,label,21,color)
