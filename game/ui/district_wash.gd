extends RefCounted
# Draw in the terrain's own unwarped UV space. Depth testing keeps the wash
# underneath soldiers, roofs, woods and the route preview even at low pitch.
const COLORS={"己方":Color("42e787"),"盟友":Color("519eff"),"中立":Color("ffdc53"),"敌方":Color("ff5950")}
const OFFSET=Vector2(13.5,13.5)
var muted=[]
var shown=false
var key=[]
var stamps={}
var material
var texture
var revision=0

func ready(g):
	if muted!=g.selected:muted=[]
	if not g.selected or g.hidden or g.before_map or g.rts or g.layout.mode or g.panel or g.options:return false
	var s=g.sim
	if g.turns.active or s.event or s.state.ends or g.carts.active(g):return false
	if g.mobile.enabled:
		if not g.mobile.aiming or g.mobile.drawer:return false
	elif not g.hud.show_range or g.hud.menu.opened or muted:return false
	for id in g.selected:
		var a=s.armies.get(id)
		if a and a.side==s.player and not a.retreat and not s.moving(a):return true
	return false

func colors(s):
	var sides={}
	for side in s.cfg.starts:sides[side]=s.land.relation(s,side)
	return sides

func stamp(kind,scale):
	var size_key=kind+str(scale)
	if size_key in stamps:return stamps[size_key]
	var span=9*scale
	var h=ceili(span*2./sqrt(3.))
	var tile=Image.create(2*span,2*h,false,Image.FORMAT_RGBA8)
	for y in 2*h:
		for x in 2*span:
			var dx=absf(x+.5-span)
			var dy=absf(y+.5-h)
			var inset=span-maxf(dx,.5*dx+.8660254*dy)
			if inset>=0:tile.set_pixel(x,y,Color(COLORS[kind],.37 if inset<.56*scale else .24))
	stamps[size_key]=tile
	return tile

func raster(s,sides,scale):
	var img=Image.create(1458*scale,792*scale,false,Image.FORMAT_RGBA8)
	for p in s.land.owner:
		var kind=sides.get(s.land.observed(s,p),"")
		if not kind:continue
		var tile=stamp(kind,scale)
		var origin=Vector2i(((s.point(p)+OFFSET)*scale).round())-tile.get_size()/2
		img.blit_rect_mask(tile,tile,Rect2i(Vector2i.ZERO,tile.get_size()),origin)
	return img

func sync(g):
	var ground=g.world.ground_node
	shown=ready(g)
	if not shown:
		if material and ground.material_overlay==material:ground.material_overlay=null
		return
	var s=g.sim
	s.sight.refresh(s)
	var sides=colors(s)
	var state=[s.player,s.sight.revision,sides]
	for p in s.cities:state.append(s.cities[p].side)
	for p in s.river.seaports:state.append(s.land.control(s,p))
	if state!=key:
		key=state
		revision+=1
		var img=raster(s,sides,1 if g.Profile.lite else 2)
		if not material:
			texture=ImageTexture.create_from_image(img)
			material=StandardMaterial3D.new()
			material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
			material.texture_repeat=false
			material.albedo_texture=texture
		else:texture.update(img)
	if ground.material_overlay!=material:ground.material_overlay=material

func legend(h,phone=false):
	if not shown:return
	var x=504 if phone else 564
	var y=110 if phone else 116
	var w=108 if phone else 78
	var ht=46 if phone else 30
	h.draw_rect(Rect2(x,y,w*4,ht),Color("122623dd"))
	for kind in COLORS:
		h.draw_circle(Vector2(x+w*.22,y+ht*.5),ht*.16,COLORS[kind],true,-1,true)
		h.text(x+w*.36,y+ht*.09,kind,25 if phone else 16,h.white)
		x+=w
