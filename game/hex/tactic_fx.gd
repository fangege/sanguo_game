extends RefCounted
# Project all marks through the live board so they follow pan, camera and theme changes.
const GOLD=Color("ffe2a1")
const SKY=Color("69eaff")
const WHITE=Color("fffbe5")
const DARK=Color("0a1a2bf5")

func seal(h,c,r,t,ink):
	for f in [1.,.88,.48]:
		h.draw_arc(c,r*f,0,TAU,56,ink,2.,true)
	for i in 8:
		var d=Vector2.from_angle(i*PI/4.+t)
		for j in 3:
			var a=c+d*r*(.56+j*.1)
			var v=d.orthogonal()*r*.165
			if i&(1<<j):
				h.draw_line(a-v,a+v,ink,2.6,true)
			else:
				for k in [-1,1]:h.draw_line(a+v*k*.18,a+v*k,ink,2.6,true)
	for i in 2:
		var a=PI*i+t
		h.draw_arc(c+Vector2.from_angle(a)*r*.235,r*.235,a,a+PI,16,ink,2.,true)
		h.draw_circle(c+Vector2.from_angle(a)*r*.235,r*.055,ink)

func flames(h,c,t,f):
	for i in 11:
		var q=fposmod(t*1.9+i*.618,1.)
		var a=c+Vector2(sin(i*4.9)*32,cos(i*3.1)*10-54*q)*f
		var p=a+Vector2(9*sin(i+t*9),-24)*f
		var w=(1.-q)*f*13.
		h.draw_circle(a,w*1.8,Color(1.,.22,.01,.17))
		h.draw_circle(a,w,Color(1.,.25,.015,.92))
		h.draw_line(a,p,Color(1.,.57,.04,1.-q),maxf(.5,w),true)
		h.draw_circle(a,w*.61,Color(1.,.92,.26,.94))
		h.draw_circle(p+Vector2(4,-8)*f,1.8*f,WHITE)

func ground(h,s):
	if s.active() and s.action in s.board.arts.RANGE and s.time()<s.impact:return
	for p in s.board.arts.fires:
		var c=s.point(p)
		h.draw_circle(c,32.,Color(.8,.18,0.,.28))
		h.draw_arc(c,34,0,TAU,24,Color("ffae40"),2.,true)
		flames(h,c+Vector2(-18,7),s.clock,.48)
		h.center(c.x-21,c.y-13,str(s.board.arts.fires[p].left),14,WHITE)

func banner(h,s):
	if not s.active() or s.action not in s.board.arts.RANGE:return
	var r=s.board.arts.last
	var seen=r.blocked and s.time()>.25
	var color=SKY if seen else Color(s.board.arts.COLORS[r.name])
	var who=r.reader.title if seen else r.source
	var title=who+"  识破！" if seen else who+"  ·  "+r.name
	var style=s.stage.style
	style.plaque(h,Rect2(534,88,372,71),DARK,color,13.)
	style.face(h,who,Vector2(578,123),29,style.side_ink[r.reader.s if seen else r.side])
	h.center(751,91,title,22,color)
	var msg=r.source+"的"+r.name+" · 效果减半" if seen else s.board.arts.HELP[r.name].split("，")[0]
	h.center(751,125,msg,16,WHITE)

func cast(h,s,t):
	var b=s.board
	var r=b.arts.last
	var tint=Color(b.arts.COLORS[r.name])
	var c=s.target
	var k=clampf((t-s.impact)/(1.-s.impact),0.,1.)
	var f=1.-smoothstep(.72,1.,k)
	if t<.5:
		seal(h,s.origin,26.+25.*smoothstep(0.,.28,t),-2.*t,tint)
		if s.origin.distance_to(c)>1.:
			for i in 12:
				var a=clampf(t/s.impact-i*.021,0.,1.)
				h.draw_circle(s.origin.lerp(c,a)-Vector2(0,64.*sin(PI*a)),(12-i)*.65,Color(tint,1.-i*.07))
	if r.blocked and t>.25:
		var reader=s.point(r.reader.p)
		h.draw_circle(reader,51.,Color(.02,.12,.26,.6*f))
		seal(h,reader,56.,t*1.25,Color(SKY,f))
		var tip=reader.lerp(c,smoothstep(.25,.43,t))
		h.draw_line(reader,tip,Color(SKY,.6*f),4.,true)
		if t>.4:
			h.draw_arc(c,59.+35.*k,-PI*.94,-PI*.06,42,Color(SKY,f),5.,true)
	if t<s.impact:return
	var intensity=f*(.7 if r.blocked else 1.)
	# The cast follows the affected hexes, including secondary targets on slopes.
	for tile in r.tiles:
		var a=s.point(tile)
		var wave=clampf((k-.067*b.dist(r.at,tile))/.47,0.,1.)
		if wave>0. and wave<1.:
			var ring=PackedVector2Array()
			for j in 25:
				var theta=j*PI/12.
				ring.append(a+Vector2(1.,.65)*Vector2.from_angle(theta)*(7.+31.*sqrt(wave)))
			h.draw_polyline(ring,Color(tint,intensity*sin(PI*wave)),2.5,true)
	h.draw_arc(c,18.+(98. if r.tiles.size()>1 else 49.)*sqrt(k),0,TAU,48,Color(tint,f),3.,true)
	match r.name:
		"火攻":
			for p in r.burn:
				var a=s.point(p)
				for j in 7:
					var life=fposmod(k*1.55+j*.37,.999)
					var ash=a+Vector2(sin(j*2.4)*20.+life*12.,-life*49.)
					h.draw_line(ash,ash+Vector2(-1.7,4.),Color(1.,.81,.35,(1.-life)*intensity),2.,true)
				h.draw_circle(a,39.*intensity,Color(.8,.13,.01,.36*f))
				flames(h,a+Vector2(0,12),t*1.7+float(p.x),intensity*(1.38 if p==r.at else .84))
		"水淹":
			for j in 4:
				var q=fposmod(k*1.2+j*.25,1.)
				var prev=c
				for i in 37:
					var x=i*6.-108.
					var a=c+Vector2(x,(q-.5)*175.+9.*sin(x*.055-q*9.)+x*x*.002)
					if i>0:
						h.draw_line(prev,a,Color(.02,.39,.94,.6*intensity),26.,true)
						h.draw_line(prev,a,Color(.12,.87,1.,.79*intensity),12.,true)
						h.draw_circle(a+Vector2(0,6.),3.+2.*cos(i*4.),Color(WHITE,intensity))
					prev=a
		"雷击":
			var flash=1.-smoothstep(.02,.56,k)
			for branch in [-1,0,1]:
				var a=c
				for j in range(1,16):
					var v=c+Vector2(branch*j*4.+sin(j*74.+floorf(t*10.))*16.,-j*20.)
					h.draw_line(a,v,Color(.34,.1,1.,.47*flash),17. if branch==0 else 7.,true)
					h.draw_line(a,v,Color(.52,.83,1.,flash),8. if branch==0 else 3.,true)
					h.draw_line(a,v,Color(WHITE,flash*intensity),4. if branch==0 else 1.,true)
					a=v
			h.draw_circle(c,31.*intensity,Color(WHITE,.65*flash))
		"东风":
			for u in b.units.values():
				if u.s!=r.side or u.k==8:continue
				var a=s.point(u.p)
				var dir=1. if u.s==b.army.attacker else -1.
				for j in 3:
					var v=a+Vector2((fposmod(k*1.8+j*.31,1.)-.5)*110.*dir,j*15.-28.)
					h.draw_line(v-Vector2(54*dir,-11),v,Color(tint,.9*f),3.,true)
					h.draw_arc(v+Vector2(0,-8),8.,-PI*.92,PI*.5,16,Color(WHITE,f),2.,true)
				h.draw_arc(a,32.,0.,PI,22,Color(tint,f),4.,true)
		"迷阵":
			for i in 30:
				var v=c+Vector2.from_angle(i*2.4+k*1.9)*(34.+i%6*13.)
				h.draw_circle(v,26.+7.*sin(i+k*9.),Color(.8,.92,1.,.26*intensity))
			h.draw_circle(c,88.,Color(.06,.16,.25,.46*f))
			seal(h,c,91.,t*1.7,Color(WHITE,intensity))
		"离间":
			for d in [-1,1]:
				var a=c+Vector2(d*(8.+30.*k),-54.-12.*sin(PI*k))
				h.draw_line(a,a+Vector2(0,66.),Color(GOLD,f),3.,true)
				h.draw_colored_polygon(PackedVector2Array([a,a+Vector2(d*33,-8),a+Vector2(d*24,12),a+Vector2(d*34,28),a+Vector2(0,32)]),Color(tint,intensity))
			h.draw_polyline(PackedVector2Array([c+Vector2(10,-83),c+Vector2(-9,-38),c+Vector2(7,-40),c+Vector2(-11,2)]),Color(WHITE,intensity),5.,true)
		"瘟疫":
			for i in 22:
				var q=fposmod(i*.618+k,1.)
				var a=c+Vector2(40.*cos(i*4.+q),12.-q*74.)
				h.draw_circle(a,11.+12.*q,Color(.26,.48,.07,.42*f))
				h.draw_arc(a,7.*q+3.,0,TAU,14,Color(tint,intensity),2.,true)
		"救治":
			for row in r.rows:
				var a=s.point(s.before[row.id].p)
				for j in 7:
					var v=a+Vector2(30.*sin(j*5.),-75.*fposmod(j*.62+k,1.))
					h.draw_line(v,v+Vector2(0,42),Color(tint,.19*f),6.,true)
					h.draw_line(v-Vector2(6,0),v+Vector2(6,0),Color(WHITE,f),3.,true)
					h.draw_line(v-Vector2(0,6),v+Vector2(0,6),Color(tint,f),4.,true)
	for row in r.rows:
		var v=s.before[row.id]
		var a=s.point(v.p)
		var text=r.name
		if row.amount:text=("-" if row.amount>0 else "+")+str(absi(row.amount))
		if v.k==7:
			text=v.title+text+(" 败退" if row.id not in b.units else "")
			a.y-=30
		s.number(h,a,text,k,WHITE if row.amount>0 else tint)
