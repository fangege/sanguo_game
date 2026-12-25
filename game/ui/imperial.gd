extends RefCounted
# Strategy UI. All geometry uses the same logical coordinates as the hit areas.
static func active(h):
	return h.g and not h.g.rts and h.g.panel!="选国" and not (h.g.panel=="战役档案" and h.g.archives.origin=="选国")

static func facet(h,r,t,b,edge=Color.TRANSPARENT,d=7.,weight=1.):
	d=minf(d,minf(r.size.x,r.size.y)*.44)
	var x=r.position.x
	var y=r.position.y
	var z=r.end.x
	var w=r.end.y
	var v=PackedVector2Array([Vector2(x+d,y),Vector2(z-d,y),Vector2(z,y+d),Vector2(z,w-d),Vector2(z-d,w),Vector2(x+d,w),Vector2(x,w-d),Vector2(x,y+d)])
	h.draw_polygon(v,PackedColorArray([t,t,t,b,b,b,b,t]))
	if edge.a>0:
		v.append(v[0])
		h.draw_polyline(v,edge,weight,true)

static func gem(h,x,y,s=4.,c=null):
	var a=h.gold if c==null else c
	h.draw_colored_polygon(PackedVector2Array([Vector2(x-s,y),Vector2(x,y-s),Vector2(x+s,y),Vector2(x,y+s)]),a)
	h.draw_colored_polygon(PackedVector2Array([Vector2(x-s,y),Vector2(x+s,y),Vector2(x,y+s)]),a.darkened(.36))

static func rule(h,x,z,y):
	if z-x<20:return
	h.draw_line(Vector2(x,y),Vector2(z,y),Color(h.brass,.68),1.,true)
	gem(h,x,y,2.8)
	gem(h,z,y,2.8)

# Layered mountain silhouettes, kept in the lower margin of the frame.
static func landscape(h,r):
	var bottom=r.end.y-1
	for layer in 3:
		var v=PackedVector2Array()
		for i in 49:
			var k=i/48.
			var a=.47+.18*sin(i*.47+layer*3)+.09*cos(i*1.19)+.07*sin(i*2.9+layer)
			v.append(Vector2(r.position.x+r.size.x*k,bottom-r.size.y*a*(1.-layer*.29)))
		h.draw_polyline(v,Color(h.amber,.14-layer*.025),1.,true)
		v.append(Vector2(r.end.x,bottom))
		v.append(Vector2(r.position.x,bottom))
		h.draw_colored_polygon(v,Color("395a64").lerp(Color("041423"),.5*layer)*Color(1,1,1,.29+layer*.14))

static func frame(h,r):
	var wide=r.size.x>530 and r.size.y>250
	var d=15 if wide else 9
	var base=Color(h.ink,1.).lerp(Color("07172c"),.52)
	facet(h,r,base.lightened(.04),base.darkened(.4),h.brass,d,1.6)
	facet(h,r.grow(-3),Color.TRANSPARENT,Color.TRANSPARENT,Color(h.amber,.31),d-2)
	if wide:
		var texture=h.menu.art.frame
		if texture:
			var inset=r.grow(-14)
			h.draw_texture_rect_region(texture,inset,Rect2(Vector2.ZERO,texture.get_size()*Vector2(1.,.48)),Color(1,1,1,.13))
		facet(h,Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,66)),Color("3156689e"),Color("15334b08"),Color.TRANSPARENT,10.)
		landscape(h,Rect2(r.position.x+15,r.end.y-72,r.size.x-30,67))
	for i in [-1,1]:
		for j in [-1,1]:
			var corner=r.get_center()+r.size*.5*Vector2(i,j)
			var dx=Vector2(-i,0)
			var dy=Vector2(0,-j)
			h.draw_polyline(PackedVector2Array([corner+dx*(d+15),corner+dx*d,corner+dy*d,corner+dy*(d+10)]),h.amber,1.6,true)
			if wide:gem(h,corner.x-i*12,corner.y-j*12,3.2)

static func keycap(h,r,primary,selected,enabled,hot,danger=false):
	var c=Color("253e52").lerp(Color(h.ink,1.),.2)
	if selected:c=Color("12605e")
	if primary or danger:c=Color("8d362d")
	if not enabled:c=Color("152732")
	c=c.lerp(h.amber,.17*hot)
	var edge=h.gold if hot or (enabled and primary) else h.brass if enabled and selected else Color("839da678") if enabled else Color("57748045")
	facet(h,r,c.lightened(.083 if enabled else .012),c.darkened(.24),edge,6,1.35 if primary or hot else 1.)
	if (primary or selected) and enabled and r.size.x>=68:
		facet(h,r.grow(-3),Color.TRANSPARENT,Color.TRANSPARENT,Color(h.gold,.28),4.)
		if primary and r.size.x>=150:
			for x in [r.position.x+11,r.end.x-11]:gem(h,x,r.get_center().y,3.3)

static func row(h,r,selected,hot,i):
	if selected:
		facet(h,r,Color("286564"),Color("124344"),h.amber,6)
		gem(h,r.end.x-12,r.get_center().y,4)
	else:
		h.draw_rect(r,Color("284761") if hot else Color("183044bd") if i%2==0 else Color("102435bf"))
		h.draw_line(Vector2(r.position.x,r.end.y),r.end,Color(h.mist,.13))

static func coin(h,x,y,d):
	h.draw_circle(Vector2(x,y),d,Color("0a1823"),true,-1,true)
	h.draw_circle(Vector2(x,y),d,h.brass,false,1.4,true)
	h.draw_circle(Vector2(x,y),d-3,Color(h.gold,.33),false,1.,true)
