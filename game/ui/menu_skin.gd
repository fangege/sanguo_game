extends RefCounted

const PREF="user://menu_style.cfg"
var choice="follow"
var current=""
var common={}
var icons
var frame
var cards
var loaded=false
var painted_cards

func start(g):
	if not g.tests:
		var config=ConfigFile.new()
		if config.load(PREF)==OK:choice=config.get_value("menu","skin","follow")
	if not choice is String or not g.styles.themes.has(choice):choice="follow"
	common.icons=texture("res://data/menu_icons.bin",6)
	common.hero=texture("res://data/menu_hero.bin",2)
	loaded=true

func texture(path,kind):
	if not FileAccess.file_exists(path):return null
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>16777216:return null
	var bytes=file.get_buffer(file.get_length())
	if bytes.size()<16 or bytes.slice(8,12).get_string_from_ascii()!="WEBP":return null
	var img=Image.new()
	if img.load_webp_from_buffer(bytes)!=OK:return null
	if img.get_width()>4096 or img.get_width()<128:return null
	if kind==6 and img.get_width()!=img.get_height():return null
	if kind==2 and abs(img.get_width()-2*img.get_height())>4:return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func apply(h,pack):
	var g=h.g
	if not g or not loaded:return pack
	var id="" if g.styles.suspended else g.styles.current if choice=="follow" else choice
	if id!=current:
		current=id
		if id=="scroll" and not painted_cards:
			painted_cards=texture("res://data/menu_scroll_cards.bin",0)
		var folder=g.styles.folder(id)
		icons=texture(folder.path_join("commands.webp"),6) if id else null
		if not icons:icons=common.icons
		frame=texture(folder.path_join("panel.webp"),2) if id else null
		if not frame and id in g.styles.themes and g.styles.themes[id].renderer=="hero":frame=common.hero
		cards=frame if frame else common.hero
	return pack if not id or choice=="follow" else g.styles.themes[id]

func select(h,id):
	if id!="follow" and not h.g.styles.themes.has(id):return
	choice=id
	h.palette(h.g.styles.themes[h.g.styles.current])
	if h.g.tests:return
	var config=ConfigFile.new()
	config.set_value("menu","skin",id)
	if config.save(PREF)!=OK:h.s.msg("已切换，本机偏好无法写入")

func icon(h,i,x,y,d):
	if not icons or i<0 or i>=36:return
	var cell=icons.get_width()/6.
	h.draw_texture_rect_region(icons,Rect2(x,y,d,d),Rect2(i%6*cell+1,int(i/6)*cell+1,cell-2,cell-2))

func panel(h,r):
	if h.Art.active(h):
		h.Art.frame(h,r)
		return
	if current=="scroll" and not frame:
		h.draw_rect(r,Color("072628fb"))
		h.draw_rect(r.grow(-1),Color("c2a064"),false,1.5)
		h.draw_rect(r.grow(-4),Color("af93514c"),false,1.)
		for sign_x in [-1,1]:
			for sign_y in [-1,1]:
				var corner=r.get_center()+r.size*.5*Vector2(sign_x,sign_y)
				var dx=Vector2(-sign_x,0)
				var dy=Vector2(0,-sign_y)
				var a=corner+dx*3+dy*3
				h.draw_polyline(PackedVector2Array([a+dx*15,a+dx*7,a+dx*7+dy*7,a+dy*7,a+dy*15]),h.gold,1.5,true)
		return
	if not frame:
		h.skin("panel",r.position.x,r.position.y,r.size.x,r.size.y)
		return
	var w=frame.get_width()
	var height=int(frame.get_height()*.49)
	var cut=minf(30.,r.size.y*.33)
	var sx=[0,w*.09,w*.91,w]
	var sy=[0,height*.27,height*.73,height]
	var dx=[0,cut,r.size.x-cut,r.size.x]
	var dy=[0,cut,r.size.y-cut,r.size.y]
	for i in 3:
		for j in 3:
			h.draw_texture_rect_region(frame,Rect2(r.position+Vector2(dx[i],dy[j]),Vector2(dx[i+1]-dx[i],dy[j+1]-dy[j])),Rect2(sx[i],sy[j],sx[i+1]-sx[i],sy[j+1]-sy[j]))
