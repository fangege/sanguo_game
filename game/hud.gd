extends Control
const Art=preload("res://game/ui/imperial.gd")
const Profile=preload("res://game/shared/profile.gd")
var council=preload("res://game/ui/council.gd").new()
var popups=preload("res://game/ui/popups.gd").new()
var g
var buttons=[]
var ranks=preload("res://game/rankings.gd").new()
var hiring=preload("res://game/ui/recruitment.gd").new()
var menu=preload("res://game/ui/menu.gd").new()
var mapbox=Rect2(12,661,215,109)
var font=load("res://art/ui.otf")
var sheets=[preload("res://art/shu.png"),preload("res://art/wu.png"),preload("res://art/wei.png"),preload("res://art/faces.png")]
var portraits=JSON.parse_string(FileAccess.get_file_as_string("res://data/portraits.json"))

var ink=Color("101f26f5")
var brass=Color("9e8252")
var gold=Color("ffda8c")
const white=Color("f8f3df")
const muted=Color("acbfbd")
const red=Color("8d3324")
const jade=Color("23605a")
const blue=Color("214f78")
const pale=Color("36515a")
var s
func box(x,y,w,h,bg=ink,border=brass):
	var r=Rect2(x,y,w,h)
	if Art.active(self) and w>=70 and h>=25:
		Art.facet(self,r,bg.lightened(.05),bg.darkened(.2),border,7)
	else:
		draw_rect(r,bg)
		draw_rect(r,border,false,1.5)
func text(x,y,v,size=18,c=white,width=-1):
	draw_string(font,Vector2(x,y+size),str(v),HORIZONTAL_ALIGNMENT_LEFT,width,size,c)
func center(x,y,v,size=18,c=white):
	text(x-font.get_string_size(str(v),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y,v,size,c)
var lacquer=preload("res://game/lacquer.gd").new()
var serif=preload("res://art/text.otf")
var amber=Color("e8c68b")
const mist=Color("aec4c7")
const dim=Color("809497")
const coral=Color("ff9d82")
const hair=Color("c0dace26")
var heat={}
var atlas_tint=Color.WHITE
func palette(pack):
	atlas_tint=Color(pack.atlas)
	pack=menu.art.apply(self,pack)
	if lacquer.pack==pack:return
	lacquer.pack=pack
	lacquer.cache.clear()
	ink=Color("101f26f5") if pack.mode==0 else Color(pack.panel[1]+"f5")
	brass=Color(pack.edge)
	gold=Color(pack.gold)
	amber=Color("e8c68b") if pack.mode==0 else gold.lerp(brass,.25)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST if pack.mode==3 else CanvasItem.TEXTURE_FILTER_PARENT_NODE

func style_choices(x,y):
	var step=mini(151,int(minf(755.,1108.-x)/g.styles.themes.size()))
	for id in g.styles.themes:
		var entry=g.styles.themes[id]
		var picked=g.styles.current==id
		button(x,y,step-8,("◆ " if picked else "")+entry.title,"主题/"+id,jade if picked else pale,true,36)
		draw_rect(Rect2(x+7,y+8,5,20),Color(entry.edge))
		explain(Rect2(x,y,step-8,36),"切换地图主题，独立菜单皮肤不受影响  [F10]")
		x+=step

func skin(k,x,y,w,h,tint=Color.WHITE):
	draw_texture_rect(lacquer.get_skin(k,int(w),int(h)),Rect2(x,y,w,h),false,tint)
func symbol(k,x,y,d,c=amber):
	skin(k,x,y,d,d,c)
func title(x,y,v,size=22,c=gold):
	draw_string(serif,Vector2(x,y+size),v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func plate(x,y,w,h):
	skin("panel",x+1,y+5,w,h,Color(0,0,0,.24))
	menu.art.panel(self,Rect2(x,y,w,h))
	if not Art.active(self):draw_line(Vector2(x+13,y+1),Vector2(x+58,y+1),amber,2)
func cap(x,y,v,active=true):
	var width=maxi(23,ceili(font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+11)
	skin("key",x,y,width,21,Color(1,1,1,.13 if active else .05))
	center(x+width*.5,y+2,v,12,white if active else dim)
func control(r,k,enabled=true):
	var hot=r.has_point(g.mouse)
	if hot:explain(r,Guide.describe(g,k,enabled))
	if enabled:buttons.append([r,k])
	var id=str(int(r.position.x))+"-"+str(int(r.position.y))+"-"+k.get_slice("/",0)
	var state=heat.get(id,0.)
	state=move_toward(state,1. if hot and enabled else 0.,clampf(get_process_delta_time()*10.,.04,1.))
	if state>0:heat[id]=state
	else:heat.erase(id)
	return state if enabled else 0.
func button(x,y,w,caption,key="",color=pale,enabled=true,h=38):
	var k=caption if key=="" else key
	var r=Rect2(x,y,w,h)
	var light=control(r,k,enabled)
	var down=enabled and r.has_point(g.mouse) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if down:y+=2
	var primary=k in ["确认斩首","确认调配","确认解散","结束回合","确认出征","六角战场","六角演武","出征","重新出征","本轮停","撤退"]
	var secondary=k in ["关闭","城池","收报","上一页","下一页","驻上一页","驻下一页","战上一页","战下一页","旧报","新报","敌情"]
	var active=color==jade or color==blue
	var kind="primary" if primary else "select" if active else "normal"
	if not enabled:kind="quiet"
	if Art.active(self):
		if not secondary and (not k.begins_with("栏目/") or active or light):
			Art.keycap(self,Rect2(x,y,w,h),primary,active,enabled,light,color==red)
		elif light:Art.rule(self,x+7,x+w-7,y+h-1)
	elif not secondary:
		if enabled and not down:skin(kind,x,y+2,w,h,Color(0,0,0,.34))
		skin(kind,x,y,w,h,Color(1,1,1,1.0 if enabled else .65))
	if light>0 and not Art.active(self):
		skin("chip",x,y,w,h,Color(1,.8,.48,light*.15))
		draw_line(Vector2(x+9,y+h-1),Vector2(x+w-9,y+h-1),Color(amber,.8*light),1.6)
	var col=dim if not enabled else Color("fff2d6") if primary else amber if secondary else white
	var icon=k if k in ["关闭","出征","保存","补给","结束回合","切图"] else "上一页" if k.ends_with("上一页") or k=="旧报" else "下一页" if k.ends_with("下一页") or k=="新报" else ""
	if not caption:icon=""
	elif icon=="切图":icon="全图"
	if k=="收报":icon=caption
	var fs=16 if h>=35 else 15
	var tw=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	if tw+34>w:icon=""
	if tw>w-10:fs=14
	if icon:symbol(icon,x+(w-tw-25)*.5,y+(h-18)*.5,18,col)
	center(x+w*.5+(12 if icon else 0),y+(h-fs-5)*.5,caption,fs,col.lerp(gold,light*.4))
func portrait(n,x,y,d):
	skin("chip",x-2,y-2,d+4,d+4,Color("75684e"))
	if not portraits.has(n):
		var face=preload("res://game/portraits5277.gd").texture(n)
		if face:
			draw_texture_rect(face,Rect2(x,y,d,d),false)
			return
		# Missing local art still has a readable name seal.
		var seal=Rect2(x+1,y+1,d-2,d-2)
		draw_rect(seal,cinnabar)
		draw_rect(seal.grow(-2),paper,false,1.)
		var letters=n if d>=44 else n.right(1)
		var fs=int(d*.58) if letters.length()==1 else int(d*.36)
		for j in letters.length():
			var column=j%2 if letters.length()>2 else 0
			var row=int(j/2) if letters.length()>2 else j
			var dx=(.71-.42*column) if letters.length()>2 else .5
			var dy=(.29+.42*row) if letters.length()>1 else .5
			center(x+d*dx,y+d*dy-(fs+5)*.5,letters[j],fs,paper)
		return
	var entry=portraits[n]
	var sheet=sheets[int(entry[0])]
	var cols=2 if int(entry[0])==3 else 6
	var k=int(entry[1])
	var a=sheet.get_width()/float(cols)
	draw_texture_rect_region(sheet,Rect2(x,y,d,d),Rect2(k%cols*a+4,int(k/cols)*a+4,a-8,a-8))
func mini_xy(p):return mapbox.position+chart(p)/atlas.size*mapbox.size
func team(side):return Insignia.color(side,s.player)
func draw_landmarks(rect):
	var scale=rect.size/atlas.size
	for cell in s.summits:
		var spot=rect.position+chart(s.point(cell))*scale
		var r=maxf(2.3,8.*scale.x)
		var ridge=PackedVector2Array([spot+Vector2(-r,.66*r),spot+Vector2(0,-r),spot+Vector2(r,.66*r)])
		draw_colored_polygon(ridge,Color("485c55"))
		if r>4.:draw_line(ridge[1],spot+Vector2(.27*r,.57*r),Color("e0d5ae"),1.4,true)
	for cell in s.lakes:
		var center=rect.position+chart(s.point(cell))*scale
		var tint=Color("4b9899")
		draw_circle(center,8.8*scale.x,tint,true,-1.,true)
		for other in s.links[cell]:
			if other>cell and other in s.lakes:
				draw_line(center,rect.position+chart(s.point(other))*scale,tint,15.*scale.x,true)

func mini_map():
	draw_texture_rect(scroll,mapbox,false,atlas_tint)
	draw_landmarks(mapbox)
	g.world.fog_map.overlay(self,mapbox)
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var p=mini_xy(s.point(c.p))
		var own=c.side==s.player
		if own:draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),Color.WHITE)
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),ink)
		draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),team(c.side))
	for a in s.armies.values():
		if not s.sight.army(s,a):continue
		var p=mini_xy(g.location(a))
		draw_circle(p,5,ink)
		draw_circle(p,4,team(a.side))
		if a.side==s.player:draw_circle(p,1.8,Color.WHITE)
	for cart in s.state.convoys:
		if cart.side!=s.player:continue
		var point=mini_xy(s.point(cart.p))
		draw_rect(Rect2(point-Vector2(4,4),Vector2(8,8)),ink)
		draw_rect(Rect2(point-Vector2(2.5,2.5),Vector2(5,5)),gold)
	var dim=Vector2(g.distance*1.35,g.distance*.81)
	var corners=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		var q=mini_xy(g.smooth+(v*dim*.5).rotated(-g.yaw))
		corners.append(q.clamp(mapbox.position,mapbox.end))
	draw_polyline(corners,gold,1.8)
	draw_rect(mapbox,brass,false,2)
	var classic=Insignia.fixed_red or (Insignia.picks.own==0 and Insignia.picks.enemy==1)
	for i in 2:
		var key=["敌方全红","势力分色"][i]
		var rect=Rect2(12+109*i,774,106,30)
		var active=Insignia.independent if i else not Insignia.independent and classic
		var hot=control(rect,key)
		draw_rect(rect,(jade if active else ink).lightened(.15*hot))
		draw_rect(rect,gold if active else brass,false,1.5 if active else 1.)
		var x=rect.position.x
		for j in 3:
			var col=Color(Insignia.BANNERS[[1,2,4][j]]) if i else Color(Insignia.SWATCH[1])
			draw_rect(Rect2(x+9+6*j,783,5,12),col)
		text(x+33,778,key,15,gold if active else white)
const HP=Color("ed6654")
const STAMINA=Color("54b9fa")
func gauge(x,y,w,h,value,limit,color):
	var portion=clampf(float(value)/maxf(1,limit),0,1)
	draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("070f16"))
	draw_rect(Rect2(x,y,w,h),Color("303f47"))
	if portion>0:
		var fill=roundf(w*portion)
		draw_rect(Rect2(x,y,maxf(1,fill),h),color)
		draw_rect(Rect2(x,y,maxf(1,fill),1),color.lightened(.33))
func health(u):
	return 0 if u.status=="阵亡" else clampi(100-int(u.injury)*25,1,100)
func stamina(u):
	return 0 if u.status=="阵亡" else clampi(int(u.energy),0,u.max_energy)
func strength(a):
	var cap=0
	var energy=0
	for n in a.names:
		cap+=s.growth.troop_limit(s.heroes[n])
		energy+=100.*stamina(s.heroes[n])/s.heroes[n].max_energy
	return [cap,roundi(float(energy)/maxi(1,a.names.size()))]
func army_gauges(a,x,y,w,h):
	var pair=strength(a)
	gauge(x,y,w,h,a.men,pair[0],HP)
	gauge(x,y+h+3,w,h,pair[1],100,STAMINA)
func tag(p,v,color,id,side=""):
	if side!="":
		var enemy="敌 "+s.cfg.factions.get(side,"")+" · " if s.cfg.starts.size()>3 else "敌 "
		if not s.peace.fighting(s,s.player,side):enemy="中 "+s.side_name(side)+" · "
		if s.alliance.linked(s,s.player,side):enemy="盟 "+s.side_name(side)+" · "
		elif s.at_peace(s.player,side):enemy="和 "+s.side_name(side)+" · "
		v=("我 " if side==s.player else "中 " if side=="none" else enemy)+v
	if id==g.hover and (id<20000 or id>=30000):
		p.y=clampf(p.y,102.,625.)
	elif p.y<78 or p.y>644 or p.x<0 or p.x>1440:return
	var w=font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+26
	var unit=id in s.armies
	var h=43 if unit else 30
	p.x=clampf(p.x,w*.5+6,1434-w*.5)
	var r=Rect2(p.x-w/2,p.y+15-h,w,h)
	if id==g.hover and not menu.fold and menu.side_rect.intersects(r):
		r.position.x=menu.side_rect.position.x-w-6 if menu.side_rect.get_center().x>720 else menu.side_rect.end.x+6
		p.x=r.get_center().x
	if not menu.fold and menu.side_rect.intersects(r):return
	if not g.mobile.enabled and not g.before_map:
		if g.selected and Rect2(406,72,628,40).intersects(r):r.position.y=118
		if Rect2(12,74,368,40).intersects(r):r.position.y=120
		if ARRIVAL.intersects(r) and s.arrivals():r.position.y=ARRIVAL.end.y+6
	for j in 4:
		var overlap=false
		for b in g.labels.values():
			if b.intersects(r):overlap=true;break
		if not overlap:break
		r.position.y-=h+1
	if r.position.y<62:return
	g.labels[id]=r
	var hot=id in g.selected or r.has_point(g.mouse)
	var shade=.30 if hot else .45
	if Insignia.independent:shade=maxf(shade,.62 if color.get_luminance()>.42 else .45)
	Art.facet(self,r,color.darkened(shade),color.darkened(shade+.21),gold if hot else brass,7,2. if hot else 1.)
	if lacquer.pack.mode==4:
		draw_rect(r,brass if not hot else gold,false,1.5)
		for x in [r.position.x,r.end.x]:draw_circle(Vector2(x,r.get_center().y),3.2,gold)
	if Insignia.independent:
		draw_rect(r,color,false,2.)
		if side==s.player:draw_rect(r.grow(2),white,false,1.)
	draw_rect(Rect2(r.position+Vector2(4,4),Vector2(5,h-8)),color)
	center(p.x+2,r.position.y+4,v,16)
	if unit:army_gauges(s.armies[id],r.position.x+6,r.position.y+27,w-12,5)
var dock_hits={}
func ferries(full):
	dock_hits.clear()
	for p in s.river.docks:
		if not s.sight.seen(p):continue
		var side=s.river.owner(s,p)
		var spot=chart(s.point(p)) if full else g.screen(g.world.dock_point(p))
		if spot.x<0 or spot.x>1440 or spot.y<0 or spot.y>810:continue
		if full and p in s.cities:spot+=Vector2(11,-9)
		var d=7 if full else clampf(980./g.distance,6.,36.)
		var rect=Rect2(spot-Vector2(d,d),Vector2(d,d)*2)
		dock_hits[p]=rect
		if not full:continue
		var ours=side==s.player
		var neutral=s.river.public_bank(s,p)
		var port=p in s.river.ports
		draw_circle(spot,d+1,mist if neutral else gold if ours else coral)
		draw_circle(spot,d,Color("28525d") if neutral else team(side).darkened(.3))
		center(spot.x,spot.y-d,"港" if port else "渡",11 if full else 18,white)
		var hint=s.river.docks[p]+"  ·  "
		if neutral:
			explain(rect,hint+s.river.bank_label(s,p))
			continue
		hint+=s.side_name(side)+"军"
		if p in s.state.fords:hint+="  守军 "+str(s.state.fords[p].men)
		if p in s.river.opposite:hint+=" · 可渡对岸"
		if port:hint+=" · 港口可远航"
		explain(rect,hint)
# Sample in campaign space so each dash follows the same ground as the riders.
func trail(start,end,color,preview):
	var steps=clampi(ceili(start.distance_to(end)/3.),1,32)
	var lift=Vector3.UP*(.4 if preview else .17)
	var prior=g.screen(g.world.at(start)+lift)
	var offset=fposmod(-g.t*18.,16.) if not preview else 0.
	for j in range(1,steps+1):
		var pt=g.screen(g.world.at(start.lerp(end,float(j)/steps))+lift)
		if prior.x!=-1000 and pt.x!=-1000:
			var length=prior.distance_to(pt)
			if length<.001:
				prior=pt
				continue
			if preview:draw_line(prior,pt,Color("173538"),4,true)
			var dash=7. if preview else 8.
			var x=-offset
			while x<length and length<3000.:
				if x+dash>0.:
					draw_line(prior.lerp(pt,maxf(0.,x)/length),prior.lerp(pt,minf(length,x+dash)/length),color,2.7 if preview else 2.,true)
				x+=2.*dash
			offset=fposmod(offset+length,2.*dash)
		prior=pt
	return prior

# This hint never registers a clickable label or overrides a movement target.
func river_hint(full):
	if hint!="" or g.drag!=null or g.panel or g.options or menu.opened or s.event:return
	var pos
	var hit
	var ray
	if full:
		if not atlas.has_point(g.mouse):return
		for rect in g.labels.values():
			if rect.has_point(g.mouse):return
		for a in s.armies.values():
			if s.sight.army(s,a) and not s.stationed(a) and chart(g.location(a)).distance_to(g.mouse)<7.:return
		pos=unchart(g.mouse)
	else:
		if g.hover!=-1 or menu.side_rect.has_point(g.mouse) or g.mouse.y<=64 or g.mouse.y>=647:return
		if Vector2(1387,123).distance_to(g.mouse)<47.:return
		ray=g.cam.project_ray_normal(g.mouse)
		if ray.y>=-.01:return
		var origin=g.cam.project_ray_origin(g.mouse)
		var depth=(-.05-origin.y)/ray.y
		if depth<=0. or depth>g.cam.far:return
		hit=origin+ray*depth
		pos=g.world.logical_map(Vector2(hit.x,hit.z))
		if g.world.ground(pos)>=-.05:return
	var label=s.river.name_at(pos,4.5 if full else 10.)
	if not label:return
	if not full:
		# At low camera angles a foreground bank may hide the water.
		var slope=-ray.y/maxf(.001,Vector2(ray.x,ray.z).length())
		var direction=-Vector2(ray.x,ray.z).normalized()
		for n in range(1,mini(36,ceili(17./slope))):
			if g.world.ground(g.world.logical_map(Vector2(hit.x,hit.z)+direction*n))>n*slope+.12:return
	hint=label
	hint_target=Rect2(g.mouse+Vector2.DOWN*6,Vector2.ZERO)

func terrain_hint(full):
	if hint!="" or g.drag!=null or g.panel or g.options or menu.opened or s.event:return
	if not full and (g.hover!=-1 or menu.side_rect.has_point(g.mouse) or g.mouse.y<=64 or g.mouse.y>=647):return
	if full and not atlas.has_point(g.mouse):return
	var p=map_pick(g.mouse) if full else g.hit(g.mouse)
	if p<0 or p>=s.cells.size():return
	var label=s.terrain_name(p)
	var district=s.land.label(s,p)
	if p in s.barriers:label=s.barrier_notice(p)
	elif p in s.frontier:label=s.Frontier.NOTICE
	elif s.terrain_at(p)<4:
		label+="  ·  "+("轻骑 %d  步兵 %d"%[roundi(s.Terrain.score([0,0,0,0,1,0,0],s.terrain_at(p))),roundi(s.Terrain.score([1],s.terrain_at(p)))])
	elif s.terrain_at(p)==4:label+=" · 水运速度180"
	else:label+=" · 禁行"
	if district:label=district+"\n"+label
	hint=label
	hint_target=Rect2(g.mouse+Vector2.DOWN*6,Vector2.ZERO)

# Keep persistent labels out of the click map so orders still reach the terrain.
func scroll_names():
	var regions=g.labels.values()
	if not menu.fold:regions.append(menu.side_rect)
	if g.selected:regions.append(Rect2(415,65,610,50))
	regions.append(Rect2(6,65,382,52))
	regions.append(Rect2(1347,76,90,90))
	if s.arrivals():regions.append(ARRIVAL)
	if s.timer>0:regions.append(Rect2(394,596,652,49))
	for k in g.selected:
		if not k in s.armies or g.hover==k:continue
		var a=s.armies[k]
		if s.stationed(a) or not s.sight.army(s,a):continue
		var pos=g.screen(g.world.at(g.location(a)))
		if g.distance>=44.:
			ink_name(regions,pos+Vector2.DOWN*42.,a.names[0]+"  "+str(a.men),a.side)
	for c in s.cities.values():
		if g.hover==10000+c.p or 10000+c.p in g.labels or not s.sight.seen(c.p):continue
		if g.distance>225. and c.type!="city":continue
		var at=g.world.place(c.p)
		var pt=g.screen(at)
		if pt.x<0 or pt.x>1440 or pt.y<65 or pt.y>720:continue
		var offset=48.
		var pair=g.world.local_lod.get(c.id)
		if pair and is_instance_valid(pair[0]):
			var pole=pair[0].get_node("Standard")
			var top=pole.global_position+g.cam.global_basis.y*pole.pixel_size*112.
			if not g.cam.is_position_behind(top):
				offset=maxf(32.,pt.y-g.screen(top).y)
		var title=c.title
		if c.side!=s.player and c.side!="none":
			if s.peace.fighting(s,s.player,c.side):title="战 · "+title
			elif s.alliance.linked(s,s.player,c.side):title="盟 · "+title
			elif s.at_peace(s.player,c.side):title="和 · "+title
		var above=Vector2(pt.x-20,maxf(87.,pt.y-offset-18.))
		if not ink_name(regions,above,title,c.side):
			ink_name(regions,pt+Vector2.DOWN*clampf(3800./g.distance,24.,94.),title,c.side)

	natural_names(regions)

# The place names are purely visual. Never add an entry to g.labels/buttons.
func natural_names(regions):
	if g.distance>300.:return
	var geo=g.world.geography
	for title in geo.anchors:
		var item=geo.MARKS[title]
		if not s.sight.seen(s.nearest(geo.point(item))):continue
		var mountain=item.size()>2
		var stream=not mountain and title not in s.map.lakes
		if stream and g.distance>153.:continue
		var p=g.screen(geo.anchors[title]).round()
		var size=18 if stream else 21
		var width=ceilf(serif.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)+22
		var area=Rect2(p-Vector2(width*.5,36 if mountain else 14),Vector2(width,28))
		if not Rect2(5,68,1430,575).encloses(area):continue
		if regions.any(func(r):return area.intersects(r)):continue
		regions.append(area.grow(4))
		var ink_color=Color("423020" if mountain else "07414a")
		var paper=Color("fff0c8" if mountain else "dcfff3")
		var origin=area.position+Vector2(11,21)
		if mountain:
			draw_line(p+Vector2.UP*9,p,Color("ffebbc"),1.6,true)
			draw_circle(p,2.4,Color("ffc36c"))
		for j in 10:
			draw_rect(Rect2(area.position+Vector2(j,1),Vector2(width-j*2,27)),Color(paper,.21))
		draw_line(area.position+Vector2(8,1),area.position+Vector2(width-8,1),Color(ink_color,.73),1.)
		draw_line(area.end-Vector2(8,1),area.end-Vector2(width-8,1),Color(ink_color,.73),1.)
		draw_string_outline(serif,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,1,ink_color)
		draw_string(serif,origin,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink_color)
		if area.has_point(g.mouse) and not hint and not g.panel and g.hover==-1:
			if stream:hint=title+" · 景观水系，无需渡口，不通航"
			else:hint=s.barrier_notice(s.nearest(geo.point(item)))
			hint_target=area

func ink_name(regions,pos,label,side):
	var w=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+31
	var r=Rect2(pos-Vector2(w*.5,14),Vector2(w,28))
	if not Rect2(4,69,1432,574).encloses(r):return false
	for item in regions:
		if item.intersects(r):return false
	regions.append(r.grow(2))
	var p=r.position
	var z=r.end
	var panel=PackedVector2Array([p+Vector2(6,0),Vector2(z.x-6,p.y),Vector2(z.x,p.y+6),z-Vector2(0,6),z-Vector2(6,0),Vector2(p.x+6,z.y),Vector2(p.x,z.y-6),p+Vector2(0,6)])
	draw_colored_polygon(panel,Color(ink,.94))
	panel.append(panel[0])
	draw_polyline(panel,Color("513e28"),3.,true)
	draw_polyline(panel,Color("e3bb6f"),1.4,true)
	if side==s.player:draw_rect(Rect2(p+Vector2(5,5),Vector2(7,18)),Color.WHITE)
	draw_rect(Rect2(p+Vector2(6,6),Vector2(5,16)),team(side))
	center(pos.x+3,pos.y-11,label,17,Color("fff0bd"))
	return true

var arrival_key=[]
var arrival_start=0.
func mark_arrival():
	var rows=s.arrivals()
	if not rows:
		arrival_key=[]
		return
	var r=rows[0]
	var key=[r.day,r.p,r.body,rows.size()]
	if key!=arrival_key:
		arrival_key=key
		arrival_start=g.t
	var phase=(g.t-arrival_start)/1.35
	if phase<0 or phase>=1 or r.p<0 or not s.sight.seen(r.p):return
	var pt=g.screen(g.world.at(s.point(r.p)))
	if not Rect2(0,110,1440,490).has_point(pt):return
	var radius=clampf(3300./g.distance,11.,58.)+phase*24.
	draw_arc(pt,radius,0,TAU,48,Color(ink,.65*(1.-phase)),5.,true)
	draw_arc(pt,radius,0,TAU,48,Color(gold,1.-phase),2.5,true)

func selection_ring(pos):
	var radius=minf(3.65,g.distance*.13)
	var ring=PackedVector2Array()
	for j in 37:
		var edge=pos+Vector2(radius,0).rotated(j*TAU/36)
		ring.append(g.screen(g.world.at(edge)+.13*Vector3.UP))
	return ring

func tags():
	g.labels={}
	movement()
	mark_arrival()
	ferries(false)
	g.hover=-1
	if not g.panel and not g.options and not menu.opened and not command_overlay(g.mouse) and not s.event and g.mouse.y>64 and (g.mouse.y<651 or open_ground(g.mouse)) and g.drag==null:
		g.hover=g.pick(g.mouse,true)
	for k in g.selected:
		if not k in s.armies:continue
		var a=s.armies[k]
		var pos=g.location(a)
		var start=pos
		for n in a.voyage+a.path if a.side==s.player else a.path:
			var target=s.point(n)
			var tip=trail(start,target,gold,false)
			if tip.x>0:draw_circle(tip,4,gold)
			start=target
		var ring=selection_ring(pos)
		if ring[0].x>-100:
			if g.styles.current=="scroll":
				draw_polyline(ring,Color("794c22d7"),5.,true)
				draw_polyline(ring,Color("ffdf77"),3.,true)
			elif lacquer.pack.mode==4:
				draw_polyline(ring,Color("082418cc"),5.,true)
				draw_polyline(ring,Color("8eff63"),2.6,true)
			else:draw_polyline(ring,gold,2.2,true)
	if g.hover>=30000:
		var bank=g.hover-30000
		var side=s.river.owner(s,bank)
		var title=s.river.docks[bank]
		if bank in s.state.fords:title+="  ·  守军 "+str(s.state.fords[bank].men)
		if s.river.public_bank(s,bank):title+=" · "+s.river.bank_label(s,bank)
		elif bank in s.river.ports:title+=" · 港口可远航"
		tag(g.screen(g.world.dock_point(bank))+Vector2.UP*23,title,team(side) if side else Color("28525d"),g.hover,side)
	if g.hover in s.armies:
		var a=s.armies[g.hover]
		var xy=g.unit_xy(a)
		xy.y-=clampf(3200/g.distance,23,260)
		tag(xy,a.names[0]+"  "+str(a.men),team(a.side),a.id,a.side)
	var posted={}
	for a in s.armies.values():
		if s.stationed(a):posted[a.p]=posted.get(a.p,0)+1
	var passive=[]
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var siege=s.war.current(s,c)
		if siege and not s.sight.army(s,siege):siege=null
		if g.hover!=10000+c.p and not siege:continue
		var suffix=" · %d队"%posted[c.p] if c.p in posted else ""
		if siege:suffix=" · "+s.war.countdown(siege)
		var id=10000+c.p
		tag(g.city_xy(c),c.title+suffix,team(c.side),id,c.side)
		if siege and id in g.labels:
			if g.hover!=id:passive.append(id)
			var rect=g.labels[id]
			gauge(rect.position.x+6,rect.end.y-4,rect.size.x-12,4,mini(siege.elapsed,siege.need),siege.need,coral)
	if not Profile.lite or g.styles.current=="scroll":scroll_names()
	# Visible labels reserve space but must not redirect map orders.
	for id in passive:g.labels.erase(id)
	if g.distance<95:
		for i in s.state.buildings:
			var pos=g.screen(g.world.place(i)+Vector3.UP*2)
			if g.hover==20000+i:tag(pos,s.state.buildings[i],Color("384432"),20000+i)
	if g.hover>=0 and g.hover in s.armies and not g.selected:
		var info=s.armies[g.hover]
		box(549,73,342,36)
		center(720,80,"%s    士气 %d    %s"%[s.corps.field_label(info),info.morale,"行军" if s.sight.enabled and not s.sight.shared(s,info.side) and info.path else "驻留" if s.sight.enabled and not s.sight.shared(s,info.side) else info.mode],15)
		box(549,109,342,info.names.size()*40+4)
		compact_list(info.names,549,110,342,40,"hover")
	if g.drag!=null:
		var rect=Rect2(g.drag,g.mouse-g.drag).abs()
		draw_rect(rect,Color(.3,.76,.85,.14))
		draw_rect(rect,gold,false,1.5)
# Shared by the city register, army book and the garrison rows.
const GRAIN=Color("78cbb0")
func grain_meter(x,y,width,amount,limit,alarm,compact=false):
	var tint=coral if alarm else amber if amount*4<=limit else GRAIN
	var label="%d / %d"%[amount,limit]
	var size=14 if compact else 16
	while size>12 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width+4:size-=1
	center(x,y,label,size,coral if alarm else white)
	gauge(x-width*.5,y+(23 if compact else 27),width,5 if compact else 6,amount,limit,tint)

func unit_grain_hint(a):
	if not s.economy.modern and a.men:
		return s.supply_hint(a).replace("上限","基准")+" · 经典剧本不限制携粮"
	return s.supply_hint(a)

func unit_grain_meter(a,x,y,compact=false):
	var limit=s.grain_base(a)
	var width=102 if compact else 112
	if not limit:
		center(x,y+(7 if compact else 14),"免耗粮" if not a.grain else "携粮 %d"%a.grain,14,mist)
	else:
		grain_meter(x,y+(3 if compact else 6),width,a.grain,limit,s.supply_alarm(a),compact)
	var area=Rect2(x-width*.5-3,y,width+6,37 if compact else 53)
	if area.has_point(g.mouse):
		explain(area,unit_grain_hint(a))

func squad_book():
	var units=s.my_units()
	var pages=maxi(1,ceili(units.size()/7.))
	g.page=clampi(g.page,0,pages-1)
	window("我军队伍"+"  ·  %d 队"%units.size(),112)
	text(515,143,"点击队伍定位，右键目的地即可出发",16,mist)
	for item in [[249,"编队武将"],[367,"队伍"],[480,"位置 / 状态"],[598,"兵种"],[718,"兵力 / 上限"],[863,"携粮 / 上限" if s.economy.modern else "携粮 / 基准"],[1009,"剩余行动力"],[1178,"管理"]]:
		center(item[0],198,item[1],16,amber)
	if not units:center(720,394,"暂无队伍，请在己方城池编队出征",20,mist)
	for i in mini(7,units.size()-g.page*7):
		var a=units[g.page*7+i]
		var y=229+i*56
		var row=Rect2(178,y,912,53)
		var points=s.points(a)
		var cap=s.capacity(a.names)
		buttons.append([row,"队/"+str(a.id)])
		if row.has_point(g.mouse):explain(row,"、".join(a.names)+" · "+unit_grain_hint(a)+" · 士气 %d"%a.morale)
		Art.row(self,row,a.id in g.selected,row.has_point(g.mouse),i)
		for j in a.names.size():portrait(a.names[j],185+j*43,y+7,39)
		center(367,y+14,a.names[0]+"队",17,gold)
		var days=a.get("empty_days",0)
		var place=s.unit_place(a)
		var size=16
		while size>12 and font.get_string_size(place,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>126:size-=1
		center(480,y+(4 if days else 14),place,size,mist)
		if days:center(480,y+26,"断粮 %d/3"%days,15,coral)
		explain(Rect2(551,y,94,53),s.corps.summary(a))
		center(598,y+14,s.corps.field_label(a),15,white)
		center(718,y+4,"%d / %d"%[a.men,cap],16,white)
		gauge(663,y+33,110,6,a.men,cap,HP)
		unit_grain_meter(a,863,y)
		center(1009,y+4,"%d / %d"%[points,s.allowance()],16,amber if points else dim)
		gauge(954,y+33,110,6,points,s.allowance(),STAMINA)
		if s.stationed(a):
			squad_actions(a,y+7,38)
		elif g.exchange.rules.partners(s,a.id):button(1098,y+7,161,"队间互调","互调/"+str(a.id),jade,true,38)
		else:center(1179,y+14,"—",15,dim)
	officer_footer(pages)
	text(185,647,"驻城先用城粮，不足再用携粮",16,mist)
	if s.timer>0:box(340,707,760,40);center(720,715,s.note,16,gold)

func squad_actions(a,y,h):
	var enabled=not s.known_hostile(a.p)
	button(1096,y,52,"调配","调配/"+str(a.id),jade,enabled,h)
	button(1151,y,52,"互调","互调/"+str(a.id),jade,enabled and not g.exchange.rules.partners(s,a.id).is_empty(),h)
	button(1206,y,52,"解散","解编/"+str(a.id),pale,enabled,h)

func confirm_dismiss():
	var a=s.armies.get(g.dismiss_id)
	window("解散队伍")
	if not a or not s.stationed(a):return
	var c=s.cities[a.p]
	var plan=s.disband_plan(c,a)
	center(720,214,a.names[0]+"队    ·    "+c.title,24,gold)
	for j in a.names.size():
		var x=720+(j-(a.names.size()-1)*.5)*143
		portrait(a.names[j],x-45,263,90)
		center(x,363,a.names[j],18,white)
	var room=s.economy.food_room(c)
	if plan.gain and c.type=="city":
		var after=c.duplicate()
		after.pop+=plan.gain
		room=s.economy.food_room(after)
	if s.economy.modern and a.grain>room:
		center(720,400,"%d 名武将回城，%d 粮入库，仓满将损失 %d 粮。"%[a.names.size(),room,a.grain-room],17,coral)
	else:center(720,400,"%d 名武将回城，%d 粮入库，武将行动力不变。"%[a.names.size(),a.grain],17,mist)
	if c.type=="gate":
		center(720,433,"转为驻军 %d 人　 ·　 超额遣散 %d 人"%[plan.kept,plan.retired],20,gold if plan.retired else white)
	else:center(720,433,"转为驻军 %d 人　 ·　 解甲归田 %d 人"%[plan.kept,plan.retired],20,gold if plan.retired else white)
	if plan.retired and c.type=="gate":
		center(720,468,"关隘无民户，超出驻军上限的士兵将被遣散。",18,coral)
	elif plan.retired:
		center(720,468,"城市人口  %d → %d / %d　（+%d）"%[c.pop,c.pop+plan.gain,plan.pop_limit,plan.gain],18,white)
		if plan.overflow:
			center(720,497,"人口达到上限，归田士兵中有 %d 人无法计入本城人口。"%plan.overflow,17,coral)
	else:
		center(720,468,"解散后需重新编队出征。",17,mist)
	button(432,561,240,"取消","取消解散",pale,true,46)
	button(768,561,240,"确认解散","确认解散",red,true,46)

func window(heading,extra=0):
	draw_rect(Rect2(0,0,1440,810),Color(.01,.035,.07,.65))
	plate(254-extra,108,932+2*extra,590)
	var fs=28
	if g.panel=="城池":
		while fs>17 and serif.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>246:fs-=1
	title(296-extra,134+(28-fs)*.5,heading,fs,gold)
	Art.gem(self,277-extra,154,6.)
	Art.rule(self,284-extra,1156+extra,186)
	if not s.event and not s.state.ends:button(1048+extra,133,96,"关闭")
	if not extra and s.timer>0 and not s.event:center(720,654,s.note,16,gold)
func city_squads(units,own):
	for col in [[475,"队中武将"],[613,"队伍"],[725,"兵种"],[847,"兵力 / 上限"],[975,"携粮 / 上限" if s.economy.modern else "携粮 / 基准"],[1068,"行动力"],[1185,"管理" if own else ""]]:
		center(col[0],198,col[1],15,amber)
	if not units:
		Art.landscape(self,Rect2(400,294,855,161))
		Art.coin(self,826,304,39)
		menu.art.icon(self,4,801,279,50)
		center(826,358,"本城暂无驻队",22,gold)
		center(826,398,"地图上右键本城即可入驻，单将无兵自动归入武将名册" if own else "切换到武将查看驻守人员",16,mist)
	for i in units.size():
		var a=units[i]
		var y=229+i*39
		if a.has("cargo"):
			Art.row(self,Rect2(398,y,696,37),false,false,i)
			text(412,y+7,"运输 %03d"%a.id,16,gold)
			text(525,y+7,s.freight.label(a.cargo),15,white,422)
			text(953,y+7,a.status+" · %d金/轮"%s.freight.fee(a.cargo,false,s.economy.court.rebate(s,a.side)),14,amber)
			button(1098,y+2,161,"装卸与出发","运队/"+str(a.id),jade,true,33)
			continue
		var row=Rect2(398,y,696,37)
		if own:buttons.append([row,"队/"+str(a.id)])
		Art.row(self,row,a.id in g.selected,row.has_point(g.mouse),i)
		var hint=PackedStringArray()
		for j in a.names.size():
			var n=a.names[j]
			var u=s.heroes[n]
			var x=407+j*47
			portrait(n,x,y+1,28)
			gauge(x,y+30,28,2,health(u),100,HP)
			gauge(x,y+33,28,2,stamina(u),u.max_energy,STAMINA)
			hint.append(n+" "+str(s.growth.troop_limit(u)))
		explain(row,"带兵上限  "+" + ".join(hint)+("    点击选中并定位" if own else ""))
		center(613,y+7,a.names[0]+"队",16,gold)
		explain(Rect2(678,y,94,37),s.corps.summary(a))
		center(725,y+7,s.corps.field_label(a),15,white)
		var cap=s.capacity(a.names)
		center(847,y+3,"%d / %d"%[a.men,cap],15,white)
		gauge(788,y+26,118,5,a.men,cap,HP)
		unit_grain_meter(a,975,y,true)
		center(1068,y+7,s.points(a),16,amber)
		if own:squad_actions(a,y+2,33)

func troop_bar(x,y,w,value,cap,low,high):
	var scale=float(maxi(cap,1))
	var left=x+w*clampf(low/scale,0.,1.)
	var right=x+w*clampf(high/scale,0.,1.)
	var knob=x+w*clampf(value/scale,0.,1.)
	var area=Rect2(x-9,y-11,w+18,23)
	var hot=area.has_point(g.mouse) or g.slider_panel==g.panel
	draw_rect(Rect2(x,y-4,w,8),Color("0c171c"))
	if high>=low and cap>0:
		draw_rect(Rect2(left,y-4,right-left,8),Color("46646a"))
		draw_rect(Rect2(x,y-3,knob-x,6),Color("42a999"))
		draw_line(Vector2(left,y-6),Vector2(left,y+6),mist,1)
		draw_line(Vector2(right,y-6),Vector2(right,y+6),mist,1)
		draw_circle(Vector2(knob,y),9 if hot else 7,gold)
		draw_circle(Vector2(knob,y),4,ink)
		explain(area,"拖动调整兵力 · 可调 %d 至 %d 兵 · 带兵上限 %d"%[low,high,cap])
	else:explain(area,"请检查带兵上限和城市驻军余量")

func draw_grain_statement(sheet,area,large=false):
	Art.facet(self,area,Color("193a42"),Color("102633"),Color(brass,.48),5)
	var step=area.size.x/sheet.labels.size()
	var top=area.position.y
	var accent=Color("89d2bf")
	for i in sheet.labels.size():
		var left=area.position.x+i*step
		var x=left+step*.5
		var value=sheet.values[i]
		var total=i==sheet.labels.size()-1
		if i in [1,3,6,8]:
			draw_line(Vector2(left,top+6),Vector2(left,area.end.y-6),Color(brass,.55 if total else .22))
		var tint=accent if value>0 else coral if value<0 and (total or i in [2,6]) else white if value else muted
		center(x,top+(6 if large else 2),sheet.labels[i],22 if large else 14,gold if total or i==0 else mist)
		center(x,top+(39 if large else 21),"%+d"%value if value else "0",25 if large else 16,tint)

func city():
	var c=s.cities[g.city_id]
	var own=c.side==s.player
	var type_name=s.war.LABEL[s.war.tier(c)]
	window(c.title+" · "+s.side_name(c.side)+"军 "+type_name,112)
	var ec=s.economy
	var z=ec.limits(c)
	var site=ec.sites[c.id]
	button(1054,133,100,"兵库转兵","预备兵",jade)
	button(438,133,124,"定位本城","定位本城",jade)
	var posted=s.armies.values().filter(func(a):return a.p==c.p and s.stationed(a))
	button(570,133,106,"驻队 %d/%d"%[posted.size(),z.teams],"驻队",jade if g.team_tab else pale)

	if not c.captives:g.prison=false
	var names=sorted_names(c.captives if g.prison else c.pool,"prison" if g.prison else "city")
	if own and g.team_tab:posted.append_array(s.freight.stationed(s,c.p))
	var pages=maxi(1,ceili((posted.size() if g.team_tab else names.size())/6.0))
	g.pool_page=clampi(g.pool_page,0,pages-1)
	var rows=names.slice(g.pool_page*6,g.pool_page*6+6)
	if g.chosen not in rows:g.chosen=""
	button(684,133,123,"武将 %d"%c.pool.size(),"驻将",jade if not g.prison and not g.team_tab else pale)
	button(813,133,100,"俘虏 %d"%c.captives.size(),"俘虏",jade if g.prison else pale,not c.captives.is_empty())
	if own:button(922,133,125,"城池总览","郡府",jade)
	var places={}
	var post=s.muster.defense(s,c)
	var guards=ec.defenders(s,post)
	for n in rows:
		var role="囚 · %d金/轮"%ec.captive_cost() if g.prison else "太守" if n==c.gov else c.title
		if n in guards and n==c.gov and post.has("roster"):role="太守 · 参战"
		elif n in guards:role+=" · "+("主守" if n==guards[0] else "副守")+("定" if n in c.leaders else "")
		places[n]=role
	if g.team_tab:city_squads(posted.slice(g.pool_page*6,g.pool_page*6+6),own)
	else:
		officer_table(rows,places,"city")
		if not rows:center(820,354,"本城暂无驻将",21,muted)
	Art.facet(self,Rect2(176,196,207,423),Color("1c384b"),Color("0c2132"),Color(brass,.63),9)
	var books=ec.accounts(s,c.side)
	var l=books[c.p]
	var sheet=ec.grain_statement(l)
	draw_grain_statement(sheet,Rect2(398,465,861,46))
	var forecast=ec.forecast(s,c)
	var d=s.corps.db.cities[c.id]
	var lines=["太守 %s  +%.1f%%"%[c.gov,l.bonus*100.] if c.gov else "太守空缺 · 自然发展","人口 %d（%+d）"%[c.pop,forecast.net],"自然 +%d   征兵 −%d"%[forecast.growth,forecast.men],"净金 %+d   净粮 %+d"%[l.gold,l.food],"城防 %d/%d  驻军 %d"%[c.wall,l.z.wall,c.guard],"农牧 %d   商业 %d   仓容 %d"%[d.agri,d.commerce,l.capacity] if d.has("agri") and ec.modern else "特产等级（最高五星）","战马 %d   铁矿 %d   木材 %d"%[d.horses,d.iron,d.wood],forecast.reason if forecast.reason else "下轮补兵 +%d"%forecast.men]
	if sheet.siege:lines[3]="净金 %+d   守粮 %+d"%[l.gold,sheet.values.back()]
	if c.type=="port":
		lines[5]="港口 · 水陆中转"
		lines[6]="粮、马、铁、木独立存放"
	if c.type=="gate":
		lines[0]="关隘 · 军事据点"
		lines[1]="驻军 %d / %d"%[c.guard,l.z.guard]
		lines[2]="无民户 · 不征兵"
		lines[4]="城防 %d / %d"%[c.wall,l.z.wall]
		lines[5]="不产金粮、战马与铁木"
		var left=ec.gate_turns(c,l)
		lines[6]="可驻军、存粮与中转" if left<0 else ("请运粮 · 余 %d 回合"%left if left<=8 else "现粮可供 %d 回合"%left)
	if own and not forecast.reason and ec.city_focus(s,c)=="发展":
		lines[7]=ec.development_hint(c,l)
	var hunger=ec.famine_lines(c,forecast)
	if hunger:
		lines[2]=hunger[0]
		lines[5]=hunger[1]
		lines[6]=hunger[2]
		lines[7]="停征 · 停修 · 停工" if c.has("famine") else "请及时补粮"
	if own and l.book:
		var paused=l.stage or (l.book.key=="民书" and forecast.growth==0)
		var effect=s.armory.CIVIC[l.book.key]+(" 暂停" if paused else " +%d%%"%s.armory.CIVIC_RATE[l.book.q])
		lines.append("太守加成 · "+effect)
		explain(Rect2(178,397,202,26),c.gov+"佩戴《"+s.armory.title(l.book)+"》 · "+s.armory.hint(l.book))
	# The governor and the demographic trend are the two anchors of the city card.
	if c.gov:
		portrait(c.gov,188,207,42)
		text(243,204,"太守   "+c.gov,17,gold)
		text(243,229,"关隘 · 驻防" if c.type=="gate" else "治理   +%.1f%%"%(l.bonus*100.),14,Color("92d7ca"))
	else:center(279,215,lines[0],16,amber)
	Art.rule(self,192,366,259)
	var gap=20 if lines.size()>8 else 22
	for i in range(1,lines.size()):
		var color=amber if i in [3,7,8] else mist if i in [2,5,6] else white
		if i==1 and forecast.net<0:color=coral
		if hunger and i in [2,5,6]:color=coral if i!=6 or forecast.has("famine") else Color("92d7ca")
		center(279,264+(i-1)*gap,lines[i],13 if lines[i].length()>16 else 14 if lines[i].length()>14 else 15,color)
	var detail="关隘不产金粮，须从其他据点调运。" if c.type=="gate" else "产金%d 贪污−%d 支出%d，产粮%d 贪污−%d"%[l.coin+l.coin_loss,l.coin_loss,l.coin-l.gold,l.crop+l.crop_loss+(0 if l.stage else l.get("raided",0)),l.crop_loss]
	if not l.stage and l.get("raided",0):detail+="  劫掠 −%d"%l.raided
	if not l.stage:
		if c.type=="gate":detail+="\n耗粮 · 驻军 %d　驻关部队 %d"%[l.army-l.posted_food,l.posted_food]
		else:detail+="\n耗粮 · 人口 %d　预备兵 %d　驻城部队 %d"%[l.mouths,l.army-l.posted_food,l.posted_food]
		if l.spoilage:detail+="　仓满未入库 %d"%l.spoilage
	else:detail+="\n围城停产，先用城仓 %d，再用驻队携粮 %d。"%[c.get("siege_food",0),s.war.stock(s,c)-c.get("siege_food",0)]
	if c.type=="city" and ec.modern:detail+="\n围城安全量 %d · 本轮预计霉损 %d（含驻队）"%[s.Works.safe_food(c),l.decay]
	explain(Rect2(178,199,202,60),detail)
	var storage_tip="城级决定仓容，粮仓每级多存一轮。\n平时无霉损。围城时城粮和驻队携粮合算，超出安全量部分每轮损耗 25%。"
	if c.type=="gate":storage_tip="关隘仓储固定，须从其他据点调运补给。"
	elif c.type=="port":storage_tip="港口使用固定中转仓，满仓时多余物资保留在运输队。"
	if hunger:
		storage_tip="断粮只统计预备兵和人口流失。驻队、欠饷与战损另计。"
		if c.has("famine"):storage_tip+="\n本轮士气 −%d　城防 −%d"%[c.famine.spirit,c.famine.wall]
		if forecast.has("famine"):storage_tip+="\n下轮预计士气 −%d　城防 −%d"%[forecast.famine.spirit,forecast.famine.wall]
	explain(Rect2(178,264+4*gap,202,2*gap),storage_tip)
	explain(Rect2(178,264,202,2*gap),storage_tip if hunger else "关隘仅驻军。兵员需由运输队或军队带入。" if c.type=="gate" else "下轮人口净变化 %+d。自然增长 +%d，每补入 1 兵消耗 1 人，预计征兵消耗 %d 人。训练和调兵不扣人口。"%[forecast.net,forecast.growth,forecast.men])
	var front=ec.line(s,post)
	var status="Lv.%d %s  首阵 %d  预备 %d"%[c.level,s.war.LABEL[s.war.tier(c)],front.men,c.guard-front.men]
	if post.has("roster"):status="守城 %d 将 · 驻军 %d · 队伍 %d"%[guards.size(),c.guard,post.guard-c.guard]
	if s.war.current(s,c):status=s.war.countdown(s.war.current(s,c))+" · "+s.war.supply(s,s.war.current(s,c),c)
	elif ec.siege(s,c):status+="   ·   遭围城"
	if own and g.prison:status="本城关押 %d 人 · 每回合 %d 金"%[c.captives.size(),l.custody]
	text(181,637,status,14,gold,198 if own and g.chosen in c.pool else 328)
	explain(Rect2(181,637,328,32),status+(" · "+"、".join(guards) if post.has("roster") and guards else ""))
	if own:
		var valid=g.chosen in c.pool and not g.prison and not g.team_tab
		if valid:button(396,639,106,"遣散","遣散",pale,g.chosen!=s.recruits.lord(s,s.player))
		var appointed=valid and g.chosen in c.leaders
		var automatic=valid and post.has("roster") and g.chosen==c.gov and not appointed
		button(949,640,148,"撤下守将" if appointed else "太守随军" if automatic else "指定守将","守将",jade,valid and not automatic and (appointed or (not s.heroes[g.chosen].injury and c.leaders.size()<3)))
		button(1107,640,146,"自动守城","自动守城",pale,not c.leaders.is_empty())
	Art.rule(self,192,366,426)
	if c.type=="port" and own:
		var dest=s.destinations(c.p)
		center(279,432,"港口  ·  船只 %d"%c.ships,16,gold)
		if dest:
			var target=s.cities[dest[g.berth%dest.size()]]
			button(190,460,178,"换港 · "+target.title+"  >","换港",team(target.side) if s.sight.seen(target.p) else pale)
		button(190,508,178,"造船 · %d金"%ec.ship(c),"造船")
		button(190,556,178,"选中部队启航","启航",jade,not dest.is_empty())
	else:
		center(279,432,site.region+" · 士气 %d"%c.spirit,15,amber)
		if c.type=="gate":
			text(191,460,"储粮上限",15,mist)
			text(299,460,l.capacity,15)
			gauge(191,482,176,3,c.grain,l.capacity,Color("6fb8af"))
		else:
			text(191,460,"人口上限",15,mist)
			text(299,460,z.pop,15)
			gauge(191,482,176,3,c.pop,z.pop,Color("6fb8af"))
		if ec.modern and c.type=="city" and c.level<s.Works.POP.size():
			var goal=s.Works.POP[c.level]
			var tip="%s需要 %d 人，尚差 %d 人。"%[s.war.LABEL[c.level],goal,goal-c.pop]
			tip+="本城人口上限不足。" if goal>z.pop else "按当前太守、民居和典籍估算，发展模式暂停征兵。"
			explain(Rect2(181,456,199,32),tip)
		text(191,490,"驻军容量",15,mist)
		text(299,490,z.guard,15)
		gauge(191,514,176,3,c.guard,z.guard,amber)
		var focus=ec.city_focus(s,c)
		if focus and own:
			var tips=["人口增长 150%，暂停驻兵补充，民兵补充准备 50%","正常增长与补兵，每补 1 兵消耗 1 人","补兵 200%，民兵补充准备 150%，暂停自然增长，每补 1 兵消耗 1 人"]
			for i in 3:
				var label=["发展","均衡","征兵"][i]
				var x0=184+i*64
				button(x0,532,61,label,"切换"+label,jade if focus==label else pale)
				if focus==label:draw_line(Vector2(x0+10,571),Vector2(x0+51,571),gold,2)
				explain(Rect2(x0,532,61,38),tips[i])
		elif focus:
			var job=s.strategy.plan(s,c.side).get("jobs",{}).get(c.p,"")
			center(279,540,(job+" · " if job else "")+("暂停征兵" if c.has("famine") else focus+"中"),16,gold)
		if own and c.type=="city":
			var building=c.get("project",{})
			var label="建设  ·  %d / %d"%[s.Works.occupied(c),s.Works.slots(c)]
			if building:label="%s · %s"%[building.kind,"停工" if s.Works.paused(s,c) else "还需 %d 回合"%building.left]
			button(184,576,190,label,"城市建设",jade,true,36)
		else:center(279,579,"驻城休整 · 体力 +12" if g.team_tab else g.chosen if g.chosen else "点选武将任命或设防",15,gold)
	var stock=s.freight.assets(c)
	if sheet.siege:stock[4]=s.war.stock(s,c)
	var caps=s.freight.limits(s,c)
	var bases=s.corps.base_depot(c)+[z.guard,s.Works.base_storage(c)]
	var stars=[d.horses,d.iron,d.wood,0,c.get("agri",1)]
	var gains=s.corps.output(c,l.bonus,l.resources) if not l.stage and not forecast.shortage else [0,0,0]
	gains+=[forecast.men,sheet.values.back()]
	for i in 5:
		var x=467+143*i
		Art.facet(self,Rect2(x-68,518,137,60),Color("213d4d"),Color("122837"),Color.TRANSPARENT,4)
		gauge(x-54,517,108,2,stock[i],maxi(1,caps[i]),amber)
		var pool=i==4 and sheet.siege
		center(x,520,"守粮合计" if pool else s.freight.NAMES[i],14,gold)
		center(x,540,str(stock[i]) if pool else "%d / %d"%[stock[i],caps[i]],14)
		var hint=s.freight.NAMES[i]+"上限 %d"%caps[i]
		if i==3:hint+=(" · 关隘固定驻军容量" if c.type=="gate" else " · 当前人口的 8.5%")
		elif c.type!="city":hint+=" · "+("港口中转仓" if c.type=="port" else "关隘军需仓")
		else:
			var kind=["马厩","铁匠铺","","","粮仓"][i]
			if i==4 and s.economy.modern:
				hint+=" · 围城安全量 %d · 每轮标准 %d\n平时无霉损。围城时吃粮后城仓与驻队合计，超额损耗 25%%。\n预计霉损 %d（含驻队） · 仓满未入 %d"%[s.Works.safe_food(c),s.Works.grain_unit(c),l.decay,l.spoilage]
			else:
				hint+=" · 基础 %d · %s %d 星 +%d%%"%[bases[i],"农牧" if i==4 else s.freight.NAMES[i],stars[i],s.Works.storage_bonus(stars[i])]
				if kind and s.Works.level(c,kind)>0:hint+="\n按扩仓后容量再计%s +%d%%"%[kind,roundi(100*(s.Works.factor(c,kind)-1.))]
		if pool:hint="城仓 %d · 驻队携粮 %d"%[c.get("siege_food",0),stock[i]-c.get("siege_food",0)]+"\n"+hint
		explain(Rect2(x-68,518,137,60),hint)
		var gain=mini(gains[i],maxi(0,caps[i]-stock[i]-l.incoming[i]))
		center(x,559,"%+d"%gain if gain else "已满" if stock[i]>=caps[i] else "—",13,coral if gain<0 else Color("89d2bf"))
	if own:
		button(1116,518,141,"物资运输","物资运输",jade,true,29)
		button(1116,549,141,"驻运 %d/%d"%[s.freight.stationed(s,c.p).size(),z.teams],"本城运输",pale,true,28)
	else:center(1180,538,"本地库存",16,mist)
	if own:
		if g.prison:appeal_button(names,c)
		else:
			var ready=not g.team_tab and ec.eligible(s,c,g.chosen)
			var remove=ready and g.chosen==c.gov
			var posts=ec.court.appointments(s,c.side)
			var extra=ec.governor_cost(s,c,g.chosen,posts) if ready else 0
			var net=ec.governor_net(s,c.side,books)
			var ok=remove or net>=maxi(0,extra)
			var label="任太守" if not c.gov else "更换太守"
			var tip="先在驻将中选一人任命，选中现任太守可撤任。"
			if remove:
				label="撤任太守"
				tip="卸任后仍为驻将，职位保留空缺。"
			elif ready:
				label+=(" · +%d金/轮"%extra if extra>0 else " · 不加俸")
				tip="势力净金 %+d / 轮，任命需至少 %d 金 / 轮。兼任中枢按最高职位计薪。"%[net,maxi(0,extra)]
				if not ok:label="净金不足 · 需%d"%extra if extra>0 else "净金为负 · 暂不可任"
			button(398,582,210,label,"任命",pale,ready and ok,39)
			explain(Rect2(398,582,210,39),tip)
		button(615,582,210,"征召武将 %d"%s.recruits.available(s,s.player).size(),"招募",jade,not s.war.current(s,c),39)
		button(832,582,210,"劝降 · 200金","劝降",pale,g.chosen in c.captives and s.heroes[g.chosen].get("appeal_day",-1)!=s.state.day,39)
		if s.war.current(s,c):button(1049,582,210,"出城野战","守军出击",red,c.guard>0 and c.get("sortie_day",-1)!=s.state.day,39)
		else:button(1049,582,210,"出征 · "+g.chosen if not g.team_tab and not g.prison and g.chosen in c.pool and not s.heroes[g.chosen].injury else "编队出征","出征",red,true,39)
	else:center(824,589,"选择我方部队后，右键此城发起进攻。",18)
	officer_footer(pages,g.pool_page,"驻")
	if s.timer>0 and s.note:box(380,706,680,40);center(720,714,s.note,16,gold)
func dispatch():
	var c=s.cities[g.city_id]
	window(c.title+"  ·  编队出征",112)
	text(535,142,"点击行选将或取消，首位领军",17,muted)
	text(931,142,"驻军  %d"%c.guard,18,gold)
	var pages=maxi(1,ceili(c.pool.size()/8.0))
	g.page=clampi(g.page,0,pages-1)
	officer_table(sorted_names(c.pool,"draft").slice(g.page*8,g.page*8+8),{},"draft")
	if not c.pool:center(827,380,"本城暂无驻将",22,muted)
	officer_footer(pages)
	button(178,640,144,"返回城池","城池")
	Art.facet(self,Rect2(173,193,212,425),Color("173647"),Color("0b1d2c"),Color(brass,.58))
	text(188,200,"出征武将     %d / 3"%g.draft.size(),17,gold)
	compact_list(g.draft,178,231,202,54,"draft")
	for i in range(g.draft.size(),3):
		box(178,231+i*54,202,50,Color("13242c"),pale)
		center(279,245+i*54,"待选领军" if i==0 else "待选同行",16,muted)
	var cap=g.draft_limit()
	var limit=mini(cap,c.guard)
	var manual=g.layout.saved and s.corps.total(g.layout.saved)==g.troops
	var mix=g.layout.saved if manual else (s.corps.plan(s,c,null,g.draft,g.troops) if g.draft else [])
	var goal=s.economy.provisions(g.troops,mix,s.economy.court.rate(s,c.side).rations)
	var food=s.economy.departure_food(c,g.troops,mix,0,s.economy.court.rate(s,c.side).rations)
	var fee=s.war.equipment(mix) if g.draft and s.economy.modern else 0
	var issue=""
	if not g.draft:issue="请先选择武将"
	elif g.troops<0 or g.troops>limit:issue="请调整兵力"
	elif s.corps.total(mix)!=g.troops:issue="可带兵力不足，请调整"
	elif s.corps.conflict(c,mix):issue=s.corps.conflict(c,mix)
	elif s.economy.funds[c.side]<fee:issue="国库金钱不足"
	button(178,403,202,"分兵调配","分兵",jade,not g.draft.is_empty())
	text(180,442,"带兵上限   %d"%cap,16,muted)
	troop_bar(189,476,180,g.troops,cap,0,limit)
	button(178,488,51,"−","减兵",pale,g.troops>0)
	center(279,495,"%d 兵"%g.troops,17,gold)
	button(329,488,51,"+","加兵",pale,g.troops<limit)
	button(178,535,97,"仅武将","仅武将",jade,g.troops>0)
	button(282,535,98,"全军","全军",pale,limit>0)
	var projected=s.recruits.preview(s,c,g.draft,[],g.troops,null,mix)
	text(180,580,"携粮 %d   净金 %+d"%[food,projected],15,coral if projected<0 or food<goal else muted)
	if g.draft and not issue and food<goal:
		var warning=s.economy.departure_warning(g.troops,mix,food,s.economy.court.rate(s,c.side).rations)
		if warning:
			box(584,640,423,40,Color("601e1b"),amber)
			center(795,649,warning,15,white)
	explain(Rect2(178,575,205,24),"最多携带 6 回合普通行军粮。粮少时带走余粮，敌境和围城耗粮更快。")
	text(180,603,"仅武将 · 速度 %d · 不可进攻"%s.Terrain.OFFICER_PACE if not g.troops else "兵库调入 · "+("自选配兵" if manual else "自动配兵"),14,amber)
	explain(Rect2(178,600,205,29),"已训练兵种直接出征，无需再付费。投石占5%、10%、20%分别少等1、2、3轮")
	if mix:
		text(338,648,"出征后城内剩 %d 人"%(c.guard-g.troops),15,amber)
	if issue:center(1098,649,issue,16,gold)
	else:button(1023,640,237,"确认调将" if not g.troops else "确认出征","确认出征",red)
func meet():
	popups.meet(self)
func popup():
	popups.popup(self)
func officer_places(enemy):
	var places={}
	for a in s.armies.values():
		if (enemy and a.id==g.office and s.sight.army(s,a)) or (not enemy and a.side==s.player):
			for n in a.names:places[n]=a.names[0]+"队"
	if not enemy:
		for c in s.cities.values():
			if c.side!=s.player:continue
			for n in c.pool:places[n]=c.title
			for n in c.captives:places[n]=c.title+" · 囚"
		if not s.sight.enabled:
			for n in s.state.fallen:places[n]="—"
	return places
func officer_book():
	var enemy=g.panel=="军情"
	window("敌军将领" if enemy else "武将录",112)
	var places=officer_places(enemy)
	var names=sorted_names(places.keys(),"enemy" if enemy else "book",places)
	if names.is_empty():
		center(720,380,"暂无武将",22,muted)
		return
	const COUNT=8
	var pages=ceili(names.size()/float(COUNT))
	if g.seek_hero:
		g.page=maxi(0,int(names.find(g.hero)/COUNT))
		g.seek_hero=false
	g.page=clampi(g.page,0,pages-1)
	var rows=names.slice(g.page*COUNT,(g.page+1)*COUNT)
	if g.hero not in rows:g.hero=rows[0]
	var h=s.heroes[g.hero]
	button(354,133,139,"全国武将榜","全国武将",jade)
	text(516,143,"共 %d 人   ·   点表头排序"%names.size(),16,muted)
	gauge(872,153,40,7,100,100,HP)
	text(923,143,"健康",16)
	gauge(1002,153,40,7,100,100,STAMINA)
	text(1053,143,"体力",16)
	skin("quiet",178,210,202,396)
	portrait(g.hero,188,220,182)
	center(279,411,"%s  ·  %d 级"%[g.hero,h.level],22,gold)
	center(279,446,("名将 · " if g.hero in s.economy.rules.renowned else "")+h.status+"   "+places[g.hero],15,muted)
	for j in 2:
		var y=477+j*40
		var value=health(h) if j==0 else stamina(h)
		text(194,y,["健康","体力"][j],16,white)
		var limit=100 if j==0 else h.max_energy
		text(276,y,"%d / %d"%[value,limit],15,muted)
		gauge(195,y+26,168,9,value,limit,HP if j==0 else STAMINA)
	if not enemy:
		button(182,560,100,"成长详情","成长",jade)
		button(182,640,194,"人物详情 · 换装","人物",jade)
		control(Rect2(188,220,182,182),"人物")
	button(286,560,90,"兵种","将才",jade)
	officer_table(rows,places,"book")
	officer_footer(pages)
func officer_table(rows,places,mode):
	var drafting=mode in ["draft","transfer"]
	var city_list=mode=="city"
	var battle=mode=="battle"
	var stats=["武力","统率","智力","政治","魅力","忠诚"]
	var keys=["war","lead","wit","politics","charm","loyal"]
	if not battle:Art.facet(self,Rect2(398,194,862,34),Color("25425a"),Color("173447"))
	var scope="prison" if city_list and g.prison else "enemy" if mode=="book" and g.panel=="军情" else mode
	sort_head(scope,"武将",439,80)
	sort_head(scope,"等级",504,48)
	sort_head(scope,"健康",567,72)
	sort_head(scope,"体力",644,76)
	var columns=[706,783,860,907,954,1001]
	for j in 6:sort_head(scope,stats[j],columns[j],104 if j==1 else 46)
	sort_head(scope,"状态",1056,56)
	sort_head(scope,"编队" if drafting else "原属 / 去向" if battle and s.event.has("roster") else "阵营" if battle else "驻地 / 身份" if city_list else "原属 / 关押地" if mode=="captives" else "所在城池 / 队伍",1172,168)
	for i in rows.size():
		var n=rows[i]
		var u=s.event.roster[n] if battle and s.event.has("roster") else s.heroes[n]
		var y=231+i*48
		var r=Rect2(398,229+i*39,862,37) if city_list else Rect2(398,y,862,46)
		if city_list:y=int(r.position.y)-4
		var slot=g.draft.find(n) if drafting else -1
		var picked=slot>=0 if drafting else n==g.chosen if city_list or mode=="captives" else not battle and n==g.hero
		var returning=mode=="transfer" and n in s.armies[g.transfer.uid].names
		var enabled=not battle and (not drafting or picked or ((not u.injury or returning) and g.draft.size()<3))
		if r.has_point(g.mouse):
			if mode=="transfer":
				explain(r,"调回城内 · "+n if picked else "调入队伍 · "+n if enabled else "养伤中" if u.injury and not returning else "已满三人，请先点队中武将调回")
			elif drafting:
				explain(r,"点击移除"+n if picked else "点击将"+n+"加入编队" if enabled else "正在养伤，暂时不能出征" if u.injury else "已选满三人，请先移除一人")
			elif city_list:
				explain(r,"选择"+n+("，然后点击劝降" if g.prison else "，点击出征可直接领军") if s.cities[g.city_id].side==s.player else n+"  ·  "+u.status)
			elif mode=="captives":explain(r,"选择处置"+n)
			elif not battle:explain(r,"点击查看"+n+"的画像与状态")
		if enabled:buttons.append([r,("选俘/" if mode=="captives" else "将/" if drafting or city_list else "选像/")+n])
		Art.row(self,r,picked,enabled and r.has_point(g.mouse),i)
		if city_list:portrait(n,403,y+7,30)
		else:portrait(n,403,y+6,34)
		text(441,y+12,n,15,gold if picked else white)
		center(510,y+12,u.level,15,amber)
		gauge(533,y+10,109,8,health(u),100,HP)
		gauge(533,y+27 if city_list else y+29,109,8,stamina(u),u.max_energy,STAMINA)
		center(664,y+4 if city_list else y+2,health(u),14)
		center(664,y+20 if city_list else y+21,stamina(u),14)
		for j in 6:
			var v=int(u[keys[j]])
			center(columns[j],y+11,"%d / %d"%[v,s.growth.troop_limit(u)] if j==1 else v,16 if j==1 else 17,gold if v>=90 else white)
		center(1056,y+12,u.status,16,muted if u.status=="在役" else gold)
		if drafting:
			var label=["领军","同行一","同行二"][slot] if picked else "养伤中" if u.injury else "可选" if enabled else "已满"
			if mode=="transfer" and not picked:
				var c=s.cities[g.transfer.city]
				label="太守" if n==c.gov else "守将" if n in c.leaders else "驻将"
			center(1172,y+11,label,17,gold if picked else white if enabled else muted)
		else:center(1172,y+11,places[n],16,Color("ffad91") if places[n]=="敌军" else Color("96d8ef") if places[n]=="我军" or places[n].ends_with("队") else gold if "太守" in places[n] else white)
func officer_footer(pages,page=-1,prefix=""):
	if page<0:page=g.page
	Art.rule(self,180,1258,626)
	button(513,640,119,"上一页",prefix+"上一页",pale,page>0)
	center(720,647,"%d   /   %d"%[page+1,pages],18,gold)
	button(808,640,119,"下一页",prefix+"下一页",pale,page+1<pages)
func compact_list(names,x,top,w,step,mode):
	for i in names.size():
		var n=names[i]
		var h=s.heroes[n]
		var y=top+i*step
		var r=Rect2(x,y,w,step-3)
		var draft=mode=="draft"
		var live=draft or mode=="team"
		if live:explain(r,"从编队移除"+n if draft else "在武将录中查看"+n)
		if live:buttons.append([r,("将/" if draft else "画像/")+n])
		var d=step-11
		skin("chip",x,y,w,step-3,Color(.56,.8,.78,.22 if live and r.has_point(g.mouse) else .09))
		portrait(n,x+5,y+4,d)
		var left=x+d+12
		text(left,y+int((step-24)/2),n,16,gold if i==0 else white)
		var bw=63 if draft else 69
		var mid=y+int(step/2)
		gauge(left+55,mid-10,bw,5,health(h),100,HP)
		gauge(left+55,mid-2,bw,5,stamina(h),h.max_energy,STAMINA)
		if draft:
			text(left+55,mid+6,"带兵 %d"%s.growth.troop_limit(h),13,muted)
			text(x+w-26,y+13,"×",18,gold)
		else:
			text(left+132,mid-18,"%d级  武%d"%[h.level,h.war],13,white)
			text(left+132,mid,"上限 %d"%s.growth.troop_limit(h),13,amber)
			if w>=295:text(x+w-48,mid-12,h.status,15,muted)
func _draw():
	if g:
		g.sim.sight.refresh(g.sim)
		if not g.sim.sight.seen(menu.city):menu.city=-1
		if g.panel=="城池" and not g.sim.sight.seen(g.city_id):g.panel=""
		if g.panel=="军情" and (g.office not in g.sim.armies or not g.sim.sight.army(g.sim,g.sim.armies[g.office])):g.panel=""
	if g and g.mobile.enabled:
		g.mobile.draw(self)
		return
	draw_game()
	if g and g.options:display_options()
func departure_strip(phone=false):
	var warning=s.departure_notice()
	if not warning:return
	var y=252 if phone else 126
	var width=1210 if phone else 832
	var size=26 if phone else 19
	box(720-width/2,y,width,58 if phone else 45,Color("601e1b"),amber)
	center(720,y+11,warning,size,white)

func draw_game():
	if g==null:return
	s=g.sim
	buttons=[]
	last_march=""
	march_rect=Rect2()
	if g.t>=menu.news_until or g.turns.folded or menu.opened or g.panel or g.before_map or g.hidden or menu.last_day!=s.state.get("day",-1):
		news_rect=Rect2()
	hint=""
	if g.rts:
		g.rts.draw(self)
		paint_hint()
		return
	if g.layout.mode:
		g.layout.draw(self)
		paint_hint()
		return
	if g.panel in ["中枢任免","军粮告急","守城告急"] and not s.event:
		council.draw(self)
		return
	if g.panel=="队间互调":
		g.exchange.draw(self)
		return
	if g.panel=="物资运输":
		g.freight_panel.draw(self)
		return
	if g.panel=="城市建设":
		g.builder.draw(self)
		paint_hint()
		return
	if g.panel=="外交":
		g.diplomacy.draw(self)
		paint_hint()
		return
	if g.panel=="战役档案":
		g.archives.draw(self)
		paint_hint()
		return
	if g.panel=="选国":
		opening()
		paint_hint()
		return
	if s.state.weather in ["雨","雪"]:
		var snow=s.state.weather=="雪"
		for j in 340:
			var p=Vector2(fposmod(j*747.34-g.t*48,1440),fposmod(j*135.72+g.t*(61 if snow else 474),810))
			if snow:draw_circle(p,1.8,Color(1,1,1,.73))
			else:draw_line(p,p+Vector2(-1,12),Color(.75,.87,1,.41),1.2)
	if not g.hidden:
		if g.before_map:overview()
		else:
			tags()
			g.world.freight_view.tags(self)
			march_info()
			menu.draw(self)
			if not command_overlay(g.mouse):
				river_hint(false)
				terrain_hint(false)
			compass(Vector2(1387,123),g.yaw)
		if not g.panel and not s.event and not s.state.ends and not g.options:departure_strip()
	else:g.labels={}
	if g.panel or s.event or s.state.ends:
		buttons=[]
		hint=""
		popup()
	paint_hint()
const atlas=Rect2(0,0,1440,740)
var plan=JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas.json"))
var scroll=preload("res://art/realm.jpg")
var realm=preload("res://art/realm.jpg")
var national=false
var seals={}
const paper=Color("fff3d2")
const charcoal=Color("38372b")
const cinnabar=Color("963e29")
func chart(p):return Vector2(9+p.x,7+14.8*p.y/s.DZ)
func unchart(p):return Vector2(p.x-9,(p.y-7)*s.DZ/14.8)
func map_pick(p):
	for i in pinned:
		if pinned[i].has_point(p):return i
	for i in seals:
		if seals[i].distance_to(p)<10:return i
	for i in g.labels:
		if g.labels[i].has_point(p):return i-10000
	return s.nearest(unchart(p))
var positions={}
var territories=preload("res://game/ui/territories.gd").new()
var domains={}
func layout():
	if positions:return
	territories.build(s)
	domains=s.land.districts
	var obstacles=[Rect2(23,20,80,240),Rect2(1306,15,134,121)]
	for bank in s.river.docks:obstacles.append(Rect2(chart(s.point(bank))-Vector2(10,10),Vector2(20,20)))
	for c in s.cities.values():
		var p=chart(s.point(c.p))
		obstacles.append(Rect2(p-Vector2(11,10),Vector2(22,20)))
	for c in s.cities.values():
		var p=chart(s.point(c.p))
		var area=atlas
		var size=Vector2(16*c.title.length()+7,21)
		var best=INF
		var loc=p
		for radius in [0,10,22,36,55,75]:
			for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
				var offset=dir*(size*.5+Vector2(11+radius,11+radius))
				var rect=Rect2(p+offset-size*.5,size)
				if not area.grow(-10).encloses(rect):continue
				var score=offset.length()+absf(offset.x)*.06
				for other in obstacles:
					if other.intersects(rect):score+=500+rect.intersection(other).get_area()
				if score<best:best=score;loc=p+offset
			if best<500:break
		positions[c.p]=loc
		obstacles.append(Rect2(loc-size*.5,size))
func pigment(side):
	return Insignia.color(side,"" if g.panel=="选国" else s.player).darkened(.32)
func print_name(p,v,size,col,rim=4):
	var w=font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var loc=Vector2(round(p.x-w*.5),round(p.y+size*.35))
	draw_string_outline(font,loc,v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,rim,paper)
	draw_string_outline(font,loc,v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,1,col)
	draw_string(font,loc,v,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
	return Rect2(loc.x-4,p.y-size*.5-3,w+8,size+6)
func fort(p,kind,tint,large=false):
	var k=.71 if large else .57
	draw_set_transform(p,0,Vector2.ONE*k)
	draw_circle(Vector2(1,2),13,Color("5b492747"))
	draw_circle(Vector2.ZERO,12,paper)
	if kind=="port":
		draw_colored_polygon(PackedVector2Array([Vector2(-13,4),Vector2(13,4),Vector2(7,10),Vector2(-8,10)]),charcoal)
		draw_line(Vector2(0,-12),Vector2(0,5),charcoal,2)
		for side in [-1,1]:
			var pts=PackedVector2Array([Vector2(side,-10),Vector2(side*9,1),Vector2(side,1),Vector2(side,-10)])
			draw_colored_polygon(pts,tint)
			draw_polyline(pts,charcoal,1.4,true)
		draw_line(Vector2(-12,12),Vector2(12,12),Color("377782"),2)
	else:
		for d in [-1,1]:
			draw_rect(Rect2(d*10-4,-1,8,10),charcoal)
			draw_rect(Rect2(d*10-3,1,6,6),paper)
			for j in 2:draw_rect(Rect2(d*10-4+5*j,-4,3,4),charcoal)
		draw_rect(Rect2(-8,-6,16,16),charcoal)
		draw_rect(Rect2(-6,-5,12,13),paper)
		draw_rect(Rect2(-3,2,6,8),charcoal)
		draw_circle(Vector2(0,2),3,charcoal)
		for x in [-5,0,5]:draw_rect(Rect2(x-1,-5,2,4),tint)
		for i in (2 if large or kind=="gate" else 1):
			var y=-5-i*6
			var w=11-3*i
			draw_rect(Rect2(-5,y-5,10,4),tint)
			var roof=PackedVector2Array([Vector2(-w,y-3),Vector2(-w*.63,y-3),Vector2(0,y-8),Vector2(w*.63,y-3),Vector2(w,y-3),Vector2(w-2,y),Vector2(2-w,y)])
			draw_colored_polygon(roof,charcoal)
			draw_line(Vector2(-w+2,y),Vector2(w-2,y),tint,2)
	draw_set_transform(Vector2.ZERO)
func compass(p,angle):
	draw_circle(p,28,Color("f8ebcbdc"))
	draw_arc(p,26,0,TAU,48,charcoal,1.2,true)
	for i in 16:
		var v=Vector2.UP.rotated(i*TAU/16)
		draw_line(p+v*22,p+v*26,charcoal,1)
	var v=Vector2.UP.rotated(angle)
	var u=v.orthogonal()*5
	for j in [-1,1]:
		draw_colored_polygon(PackedVector2Array([p+u,p-u,p+v*j*22]),cinnabar if j==1 else charcoal)
	draw_circle(p,2,paper)
	print_name(p+v*38,"北",16,cinnabar)
var pinned={}
func siege_pins():
	pinned.clear()
	var occupied=g.labels.values()
	for p in seals:
		var c=s.cities[p]
		if not c.has("besieger"):continue
		var enemy=s.war.current(s,c)
		if not enemy or not s.sight.army(s,enemy):continue
		var point=seals[p]
		var hot=Color("a22f20")
		draw_arc(point,11,0,TAU,32,hot,3,true)
		var left=s.war.remaining(enemy)
		var label="围%d"%left if left else "破墙" if enemy.get("wall_phase",false) else "可攻"
		var best=INF
		var rect=Rect2()
		for offset in [Vector2(-27,-21),Vector2(27,-21),Vector2(28,22),Vector2(-28,22),Vector2(0,-35),Vector2(0,35)]:
			var trial=Rect2(point+offset-Vector2(22,12),Vector2(44,24))
			if not Rect2(6,50,1428,622).encloses(trial):continue
			var overlap=0.
			for item in occupied:overlap+=trial.intersection(item).get_area()
			for other in seals.values():
				if trial.grow(6).has_point(other):overlap+=500.
			if overlap<best:
				best=overlap
				rect=trial
			if best==0:break
		if not rect.has_area():continue
		pinned[p]=rect
		occupied.append(rect.grow(2))
		draw_line(point,rect.get_center(),hot,1.8,true)
		draw_rect(rect,hot)
		draw_rect(rect,paper,false,1.2)
		center(rect.get_center().x,rect.position.y+2,label,15,white)

func overview():
	g.labels={}
	seals={}
	layout()
	draw_texture_rect(realm,atlas,false,atlas_tint)
	draw_landmarks(atlas)
	g.world.fog_map.overlay(self,atlas)
	if national:
		var colors={}
		for side in s.cfg.starts:colors[side]=pigment(side)
		territories.draw(self,atlas,colors,"",true)
		for n in s.map.regions:
			var spot=chart(s.point(s.idx([n[1],n[2]])))
			if not positions.values().any(func(loc):return loc.distance_to(spot)<36):
				print_name(spot,n[0],21,Color("766344"),2)
	else:
		for road in s.map.roads:
			var ribbon=PackedVector2Array()
			for n in road:ribbon.append(chart(s.point(s.idx(n))))
			draw_polyline(ribbon,Color("784f2c90"),1.5,true)
		for v in s.state.convoys:
			if v.side==s.player or s.sight.seen(v.p):print_name(chart(s.point(v.p)),"运",15,charcoal,1)
	movement(true)
	ferries(true)
	for k in g.selected:
		if k not in s.armies:continue
		var a=s.armies[k]
		var p=chart(a.pos)
		for step in a.voyage+a.path if a.side==s.player else a.path:
			var q=chart(s.point(step))
			draw_line(p,q,paper,4,true)
			draw_dashed_line(p,q,cinnabar,2.5,6)
			p=q
	draw_rect(atlas.grow(-8),Color("866339a0"),false,1.5)
	draw_rect(atlas.grow(-12),Color("86633970"),false,1.)
	var title="天下形势" if national else "九州军略"
	box(33,32,53,176,Color("f8eccedb"),Color("735939"))
	for i in 4:print_name(Vector2(60,57+40*i),title[i],29,charcoal,2)
	box(44,215,33,34,pigment(s.player),paper)
	print_name(Vector2(60,232),s.cfg.factions[s.player],20,paper,0)
	compass(Vector2(1364,78),0)
	print_name(Vector2(1364,117),"南",15,charcoal)
	print_name(Vector2(1325,78),"西",15,charcoal)
	print_name(Vector2(1403,78),"东",15,charcoal)
	print_name(Vector2(1288,459),"东   海",25,Color("496b70"),2)
	print_name(Vector2(1033,675),"南   海",22,Color("496b70"),2)
	var available=[]
	if g.selected and g.selected[0] in s.armies:
		var unit=s.armies[g.selected[0]]
		if unit.p in s.cities and not unit.voyage:available=s.destinations(unit.p)
	for c in s.cities.values():
		if not s.sight.seen(c.p):continue
		var p=chart(s.point(c.p))
		var tint=pigment(c.side)
		seals[c.p]=p
		if c.p in available:draw_circle(p,14,Color("3dccc6"))
		var loc=positions[c.p]
		if loc.distance_to(p)>30:draw_line(p,loc,Color(charcoal,.8),1,true)
		fort(p,c.type,tint,c.level==5)
		g.labels[10000+c.p]=print_name(loc,c.title,16 if c.type=="city" else 14,tint,3)
	if not national:
		for a in s.armies.values():
			if s.stationed(a) or not s.sight.army(s,a):continue
			var p=chart(g.location(a))
			var t=pigment(a.side)
			if a.p in seals and not a.voyage and not a.path:p=seals[a.p]+Vector2(-14 if a.id%2==0 else 14,4)
			if a.id in g.selected:draw_arc(p,7,0,TAU,32,cinnabar,2,true)
			draw_circle(p,5,paper)
			draw_circle(p,3,t)
			draw_line(p,p+Vector2(0,-16),charcoal,1.5)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-16),p+Vector2(-12,-14),p+Vector2(0,-8)]),t)
	siege_pins()
	march_info(true)
	var hot=map_pick(g.mouse) if atlas.has_point(g.mouse) else -1
	if hot in seals:
		var c=s.cities[hot]
		draw_arc(seals[hot],13,0,TAU,40,cinnabar,2,true)
		var info=s.side_name(c.side)+" · "+c.title+"    守兵 "+str(s.muster.strength_at(s,c))
		if c.type=="port":info+="    船 "+str(c.ships)
		if hot in pinned:info+=" · "+s.war.countdown(s.war.current(s,c))
		box(466,683,508,39)
		center(720,691,info,17,gold)
	elif s.timer>0:
		box(425,683,590,39)
		center(720,691,s.note,16,gold)
	if hot not in seals:
		river_hint(true)
		terrain_hint(true)
	box(0,740,1440,70)
	var sides=s.cfg.starts.keys()
	for i in sides.size():
		var side=sides[i]
		var x=22+101*(i%6)
		var y=759+int(i/6)*28 if sides.size()>6 else 775
		draw_circle(Vector2(x,y),7,paper)
		draw_circle(Vector2(x,y),6,pigment(side))
		text(x+11,y-11,s.side_name(side)+(" 见" if s.sight.enabled and not s.sight.shared(s,side) else " ")+str(s.sight.count_sites(s,side)),14,gold if side==s.player else paper)
	button(633,753,205,"待命队伍 %d   空格"%g.turns.pending(s).size(),"待命队",jade,true,44)
	button(860,753,210,"结束回合   回车","结束回合",red,true,44)
	button(1096,753,154,"军略  G" if national else "天下  G","切图",pale,true,44)
	button(1268,753,150,"返回  M","全图",jade,true,44)
var era_scroll=preload("res://game/ui/era_scroll.gd").new()
var lords=preload("res://game/ui/lords.gd").new()
func opening():
	if g.era_pick and not Profile.lite:
		g.labels={}
		lords.draw(self)
		return
	if not g.era_pick and not Profile.lite:
		g.labels={}
		era_scroll.draw(self)
		return
	g.labels={}
	draw_texture_rect(realm,Rect2(0,0,1440,810),false,Color(.86,.83,.74)*atlas_tint)
	draw_rect(Rect2(0,0,1440,810),Color("15252b35"))
	draw_rect(Rect2(19,19,1402,772),Color("f3d69c"),false,1.5)
	draw_rect(Rect2(25,25,1390,760),Color("866c42"),false,1.)
	print_name(Vector2(720,102),"三 国 乱 世",68,Color("192b2d"),7)
	box(881,60,40,84,cinnabar,paper)
	for j in 2:center(901,66+36*j,"九州"[j],25,paper)
	var year=g.era_pick
	if not year:
		print_name(Vector2(720,181),"第一步    ·    选择时代",24,charcoal,3)
		for i in 3:
			var id=s.eras.YEARS[i]
			var era=s.eras.data.eras[id]
			var x=175+i*381
			var rect=Rect2(x,238,328,391)
			var hot=rect.has_point(g.mouse)
			var color=[Color("803930"),Color("405b78"),Color("25605b")][i]
			draw_rect(rect,ink)
			draw_rect(Rect2(x,238,328,157),color.lightened(.1) if hot else color)
			draw_rect(rect.grow(-6),gold if hot else brass,false,1.6)
			center(x+164,264,"公元 "+id+" 年",20,paper)
			center(x+164,308,era.title,37,paper)
			center(x+164,413,era.tag,18,gold)
			center(x+164,455,["董卓 · 袁绍 · 孙坚 · 曹操","吕布 · 刘备 · 孙策 · 袁术","魏 · 蜀 · 吴 · 公孙渊 · 孟获"][i],16,white)
			center(x+164,493,"%d 个可选势力"%s.eras.campaigns[id].starts.size(),17,mist)
			box(x+33,545,262,54,color,gold if hot else brass)
			center(x+164,558,"选择时代    "+str(i+1),19,paper)
			buttons.append([rect,"起兵/"+str(i)])
	else:
		var cfg=s.eras.campaigns[year]
		print_name(Vector2(720,181),year+" 年  ·  "+s.eras.title(year)+"    /    选择势力",24,charcoal,3)
		button(175,104,234,"AI 难度 · "+["简单","普通","困难","极难"][g.difficulty],"难度",blue)
		explain(Rect2(175,104,234,38),"点击切换    简单 / 普通 / 困难 / 极难")
		button(175,157,234,"AI 策略 · "+s.ai.MODES[g.ai_mode],"策略",jade)
		explain(Rect2(175,157,234,38),"点击切换    原版 / 君主性格 / 随机 / 自定义")
		var fog_x=1090 if Profile.lite else 1031
		var fog_w=175 if Profile.lite else 124
		button(fog_x,104,fog_w,"战争迷雾 · "+("开" if g.fog_choice else "关"),"战争迷雾",jade if g.fog_choice else pale)
		explain(Rect2(fog_x,104,fog_w,38),"开启后，据点看四格，部队看三格。盟友共享视野，解盟即停止。")
		if Profile.lite:button(1090,157,175,"返回选时代","重选时代")
		else:
			button(1163,104,102,"重选时代","重选时代")
			var degree=str(g.romance_choice)+"%"+("（原版）" if not g.romance_choice else "")
			button(1031,157,234,"演绎程度 · "+degree,"演绎程度",jade if g.romance_choice else blue)
			explain(Rect2(1031,157,234,38),"六角战场 · 点击切换 0% / 25% / 50% / 75% / 100%\n越高，武将攻防差距越大，单将对士兵越强。双方同效，随战役存档。")
		var compact=cfg.starts.size()>6
		var cols=4 if compact else 3
		var width=270 if compact else 356
		var height=126 if compact else 191
		var sides=cfg.starts.keys()
		for i in sides.size():
			var side=sides[i]
			var start=cfg.starts[side]
			var n=s.eras.owners[year].values().count(side)
			var x=720-cols*width*.5+width*(i%cols)
			var y=226+int(i/cols)*(height+12)
			var r=Rect2(x,y,width-14,height)
			var hot=r.has_point(g.mouse)
			var col=Insignia.tint(side)
			draw_rect(r,ink.lightened(.08) if hot else ink)
			draw_rect(r.grow(-3),gold if hot else brass,false,1.5)
			draw_rect(Rect2(x+12,y+15,53,55),col.darkened(.24))
			center(x+38,y+22,cfg.factions[side],28,paper)
			text(x+77,y+12,s.eras.label(year,side),22,gold)
			text(x+77,y+46,"%s   ·   %d 据点"%[s.cities[s.by_id[start.capital]].title,n],16,white)
			if not compact:
				var roster=start.troops[0].names+start.troops[1].names
				for j in roster.size():
					portrait(roster[j],x+21+57*j,y+85,46)
			var names=[]
			for group in start.troops:names.append(group.names.front())
			text(x+17,y+height-42,"、".join(names),15,mist)
			text(x+width-94,y+height-44,"起兵 "+(str(i+1) if i<9 else "›"),17,gold)
			explain(r,"首队 "+"、".join(start.troops[0].names)+"    次队 "+"、".join(start.troops[1].names))
			if g.ai_mode==1:
				var id=s.ai.LORDS.get(s.eras.label(year,side),"balanced")
				text(x+width-85,y+17,s.ai.entries[id].title,15,jade)
			if g.ai_mode==3:
				var pick=g.ai_choices.get(side,"v1")
				button(x+width-110,y+8,88,s.ai.entries[pick].title,"策略/"+side,jade,true,32)
			buttons.append([r,"起兵/"+str(i)])
	if Profile.lite:
		button(412,674,220,"六角演武 · 推荐","六角演武",red,true,48)
		button(644,674,220,"即时演武 RTS","演武",jade,true,48)
		button(876,674,175,"势力配色","配色",jade,true,48)
		text(1064,686,"英雄战纪  ·  流畅",18,gold)
		if not OS.is_userfs_persistent():text(180,740,"本机保存失败",18,coral)
	button(180,674,220,"加载档案","档案",jade,true,48)
	if not Profile.lite:
		button(412,674,201,"守城演武    F5","守城演武",jade,true,48)
		button(625,674,201,"攻城演武    F6","攻城演武",jade,true,48)
		button(838,674,205,"援军演武    F7","援军演武",jade,true,48)
		button(1055,674,205,"野战演武    F8","演武",jade,true,48)
		button(180,737,310,"六角演武 · 推荐   F3","六角演武",red,true,36)
		style_choices(501,737)
		button(1110,737,150,"配色  F11","配色",jade,true,36)
	if s.timer>0 and s.note=="没有可用存档":center(720,640,s.note,16,gold)
func standings():
	window(s.eras.title(s.eras.year_of(s.state))+" · 战局")
	button(556,133,123,"势力地图","势力地图",jade)
	button(690,133,145,"全国武将榜","全国武将",jade)
	button(845,133,145,"全国城池榜","全国城池",jade)
	text(300,206,"统一进度    %d / %d     ·     第 %d 回合      ·      已攻占 %d 次"%[s.total(s.player),s.cities.size(),s.state.day+1,s.state.conquests],21,gold)
	var stats=ranks.totals(s)
	var sides=s.cfg.starts.keys()
	for j in sides.size():
		var side=sides[j]
		var x=301+426*(j%2)
		var y=253+44*int(j/2)
		var r=stats[side]
		draw_rect(Rect2(x,y+5,9,21),Insignia.tint(side))
		text(x+20,y+3,s.side_name(side),17,gold if side==s.player else white)
		text(x+111,y+4,"%d 据点    %d 将    %d 兵"%[r.sites,r.officers.size(),r.troops] if r.sites or r.troops else "暂无情报" if s.sight.enabled and side not in s.state.defeated else "势力已灭",16,mist)
		draw_rect(Rect2(x+20,y+32,364,3),hair)
		draw_rect(Rect2(x+20,y+32,364.*r.sites/s.cities.size(),3),Insignia.tint(side))
	text(301,530,"迷雾已开启 · 仅统计视野内的据点与部队，盟友共享视野。" if s.sight.enabled else "占领全部据点获胜，失去最后一处据点则败北。定位前线后可右键敌城下令。",17,muted)
	button(300,588,215,"前往本营","本营")
	button(540,588,235,"定位可达敌城","前线",jade)
	button(800,588,161,"军报","军报")
	button(981,588,156,"保存 / 加载","档案")

var march=preload("res://game/march.gd").new()
var show_range=true
func movement(full=false):
	if not g.selected or g.turns.active or g.panel or s.event:return
	var a=s.armies.get(g.selected[0])
	if not a:return
	if s.moving(a):return
	march.refresh(s,a)
	if show_range and (not full or not national):
		for n in march.reach:
			var p=s.point(n)
			var q=chart(p) if full else g.screen(g.world.place(n))
			if q.x<0 or q.x>1440 or q.y<60 or q.y>735:continue
			var tint=Color("ffab6e") if s.known_hostile(n) else Color("78ecce")
			if not full and g.wash.shown:tint=Color("fff3cf")
			if full:
				draw_circle(q,6,Color(tint,.52))
			else:
				var ring=PackedVector2Array()
				for i in 7:ring.append(g.screen(g.world.at(p+Vector2.UP.rotated(PI*i/3.)*9.8)+Vector3.UP*.22))
				if not ring.has(Vector2(-1000,-1000)):
					if g.styles.current=="scroll" and not g.wash.shown:
						draw_polyline(ring,Color("ffebb681") if not s.known_hostile(n) else Color("b4402fa6"),1.25,true)
					else:
						draw_polyline(ring,Color(tint,.46),1.35,true)
						draw_circle(q,3.,tint)
func march_info(full=false):
	if not g.selected or g.panel or s.event or g.turns.active:return
	var a=s.armies.get(g.selected[0])
	if not a:return
	var route=a.voyage if a.voyage else a.path
	var probe=false
	if not s.moving(a) and not a.voyage and not a.retreat and (atlas.has_point(g.mouse) if full else (g.mouse.y>66 and g.mouse.y<648 and not command_overlay(g.mouse) and not menu.opened)):
		var p=map_pick(g.mouse) if full else g.hit(g.mouse)
		if not full:
			var id=g.pick(g.mouse)
			if id in s.armies:p=s.armies[id].p
			elif id>=10000:p=id%10000
		if p>=0 and (a.port>=0 or s.river.water.has_point(p) or (a.p in s.river.seaports and p in s.river.seaports)):
			if (a.port>=0 or a.p in s.river.ports) and (p in s.river.ports or s.river.water.has_point(p)):
				route=s.river.route(a.p,p)
			probe=true
		elif a.port<0 and p!=a.p and s.legal(p):
			route=s.ferry(a.p,p) if a.p in s.cities and p in s.destinations(a.p) and s.cities[a.p].side==s.player else march.hover(s,a,p)
			probe=true
	var caption="速度 %d   移动力 %d    ·    V %s范围"%[roundi(s.Terrain.WATER if a.port>=0 else s.Terrain.score(s.march_mix(a),s.terrain_at(a.p))),march.points(s,a),"隐藏" if show_range else "显示"]
	if route:
		var direct=probe and a.p in s.cities and route.back() in s.destinations(a.p) and s.cities[a.p].side==s.player
		var ship=direct or s.river.water.has_point(route.front())
		var plan=march.forecast(s,a,route,ship)
		var goal=route.back()
		var label="未知区域" if not s.sight.seen(goal) else s.cities[goal].title if goal in s.cities else "目标"
		var cost=plan.ticks
		caption=("预览" if probe else "军令")+"    "+label+"    ·    消耗 %d / %d    ·    约 %d 回合%s"%[cost,march.points(s,a),plan.days,"接战" if s.known_hostile(goal) else "到达"]
		if ship and goal in s.river.docks:caption="登陆"+s.river.docks[goal]+(" · 先攻占" if s.known_hostile(goal) else "")+" · 上岸行动点归零"
		elif ship:caption="水路行军 · 固定速度180 · 预计消耗 %d 点"%cost
		elif goal in s.river.seaports and a.p in s.river.seaports:caption="渡海至"+s.river.docks[goal]+" · 登陆后本轮行动点归零"
		elif s.river.public_bank(s,goal):caption=("迎战驻军" if s.known_hostile(goal) else "前往")+s.river.docks[goal]+" · 仅渡对岸"
		elif goal in s.river.docks and s.known_hostile(goal):caption="攻占"+s.river.docks[goal]+"  ·  约 %d 回合"%plan.days
		if not s.sight.seen(goal):caption="探索未知区域    ·    预计 %d 回合    ·    遇敌可能中断"%plan.days
		if direct and not s.cities[a.p].ships:caption="港口缺船，需先造船"
		if not ship and s.sight.seen(goal) and not s.known_hostile(goal) and goal not in s.river.docks and plan.days==1 and cost<=s.points(a):
			caption="%s  ·  %s    消耗 %d / %d    本轮可达 · 余 %d 点"%["预览" if probe else "军令",label,cost,s.points(a),s.points(a)-cost]
		var origin=a.pos if full else g.location(a)
		for j in plan.costs.size():
			var target=s.point(route[j])
			var color=Color("75ffe0") if plan.costs[j]<=march.points(s,a) else Color("ffbd54")
			var stop_here=plan.costs[j]<=s.points(a) and j+1<plan.costs.size() and plan.costs[j+1]>s.points(a)
			var tip=chart(target) if full else Vector2.ZERO
			if full:
				draw_line(chart(origin),chart(target),Color("173538"),4,true)
				draw_dashed_line(chart(origin),chart(target),color,2.7,7)
			else:
				tip=trail(origin,target,color,true)
			if tip.x>=0 and tip.y>=0:
				if stop_here:
					draw_circle(tip,8,ink)
					draw_circle(tip,6,Color("75ffe0"),false,2.5,true)
					draw_circle(tip,2,white)
				if j==plan.costs.size()-1:
					var from_pt=chart(origin) if full else g.screen(g.world.at(origin)+Vector3.UP*.4)
					if from_pt.x>=0 and tip.distance_to(from_pt)>8:
						var unit=from_pt.direction_to(tip)
						var wing=unit.orthogonal()*(4. if full else 7.)
						var base=tip-unit*(9. if full else 16.)
						var arrow=PackedVector2Array([tip,base+wing,base-wing,tip])
						draw_polyline(arrow,ink,3.,true)
						draw_colored_polygon(arrow.slice(0,3),color)
			origin=target
	elif probe:caption="陆路受阻，请检查沿途敌军或港口航线"
	if s.points(a)==0:caption="移动力 0  ·  下回合自动续行" if a.path or a.voyage else "移动力 0  ·  回车结束回合"
	elif s.moving(a):caption="行军中    ·    剩余移动力 %d    ·    退格键停止"%s.points(a)
	if a.get("landed",-1)==s.state.day:caption="已登陆 · 行动点归零 · 下回合可行动"
	elif a.port>=0 and not a.voyage and not route:caption="水上耗点减半 · 右键水道行船，右键港口上岸"
	elif a.port>=0 and a.voyage:caption="航行中 · 水上耗点减半 · 上岸后行动点归零"
	elif not route and a.p in s.river.docks and not s.moving(a):caption="已抵达海港 · 右键另一座海港直航" if a.p in s.river.seaports else "港口 · 造船后可远航" if a.p in s.river.ports else "渡口 · 右键对岸过河，上岸行动点归零"
	if full and not route and not probe:return
	var y=8 if full else 72
	last_march=caption
	march_rect=Rect2(406,y,628,40)
	skin("tip",406,y,628,40)
	center(720,y+9,caption,16,gold)
	if not full and not s.departure_notice():g.wash.legend(self)

var last_march=""
var march_rect=Rect2()
const ARRIVAL=Rect2(12,121,368,72)
func compact_footer():
	return not g.selected and menu.city<0 and not g.carts.active(g) and not g.mobile.enabled
func open_ground(pos):
	return Rect2(276,655,814,75).has_point(pos) and compact_footer()
func command_overlay(pos):
	if g.mobile.enabled or g.hidden or g.before_map:return false
	if menu.side_rect.has_point(pos) or news_rect.has_point(pos):return true
	if g.selected and Rect2(406,72,628,40).has_point(pos):return true
	if not menu.opened and not menu.target:
		if Rect2(12,74,368,40).has_point(pos):return true
		if ARRIVAL.has_point(pos) and s and s.arrivals():return true
	return false
func duplicate_news():
	if not news_rect.has_area() or g.turns.folded:return false
	for row in g.turns.latest(s).slice(0,3):
		if s.note.begins_with("%s军 %s 率 %d 人自"%[s.side_name(row.side),row.name,row.men]):return true
	return false

func arrival_strip(mobile=false):
	var rows=s.arrivals()
	if not rows:return
	if not mobile:
		plate(12,121,368,72)
		text(25,128,"抵达  ·  %d 条"%rows.size(),16,gold)
		text(25,158,rows[0].body,15,white,340)
		button(220,126,75,"查看","抵达速报",jade,true,30)
		button(300,126,69,"收起","收起抵达",pale,true,30)
		explain(Rect2(15,156,361,34),rows[0].body)
		return
	plate(211,179,1018,66)
	text(225,197,"抵达 %d 条"%rows.size(),24,gold)
	text(383,197,rows[0].body,24,white,565)
	g.mobile.btn(self,965,182,149,"查看","抵达速报","select",60)
	g.mobile.btn(self,1119,182,106,"收起","收起抵达","normal",60)

func agenda_panel():
	window("军务    ·    第 %d 回合"%(s.state.day+1))
	for i in 5:
		button(299+128*i,204,120,["待办","行军与战报","内政记录","敌军动向","抵达记录"][i],"分类/"+str(i),jade if g.turns.tab==i else pale)
	button(940,204,200,"自动定位  ·  "+("开启" if g.turns.auto_focus else "关闭"),"自动定位")
	var rows=g.turns.agenda
	var start=g.page*6
	for i in range(start,mini(start+6,rows.size())):
		var item=rows[i]
		var y=257+(i-start)*53
		var tint=red if item.category in ["告急","缺粮","欠饷","来袭"] else jade
		box(300,y,92,43,tint)
		center(346,y+10,item.category,17,paper)
		var date="第 %d 回合   "%(item.day+1) if item.has("day") else ""
		if item.category=="欠饷":
			var parts=item.body.split(" · ")
			text(415,y+1,date+parts[0]+"  "+parts[1],15,coral,570)
			text(415,y+21,"逃兵人数    "+parts[2],14,white,570)
		else:text(415,y+10,date+item.body,17,white,570)
		if item.p>=0:button(1002,y,136,"查看战报" if item.has("report") else "处理" if item.category in ["空缺","民生"] else "定位","定位/"+str(i))
	if not rows:center(720,388,"暂无记录" if g.turns.tab else "各项军务已安排妥当",21,gold)
	button(300,591,127,"上一页","上一页",pale,g.page>0)
	button(439,591,127,"下一页","下一页",pale,start+6<rows.size())
	center(695,599,"共 %d 项    %d / %d"%[rows.size(),g.page+1,maxi(1,ceili(rows.size()/6.))],16,gold)
	button(870,591,268,"返回地图","关闭",jade)
	if g.turns.tab==3:button(900,134,133,"回合敌情 K","敌情",jade)

var news_rect=Rect2()
func news_color(r):
	if r.rank<=0:return red
	if r.rank==1:return Color("85572c")
	if r.goal>=0:return Color("70443a")
	return pale
func news_strip():
	news_rect=Rect2()
	var turn=g.turns
	if g.panel or s.event or s.state.ends or turn.active or not s.state.get("scout_days",[]):return
	var rows=turn.latest(s)
	var count=0 if turn.folded else mini(rows.size(),3)
	var h=46 if turn.folded else 48+maxi(count*58,34)
	news_rect=Rect2(16,413,355,h)
	plate(16,413,355,h)
	symbol("敌情",29,425,21,coral)
	title(59,423,"敌情快报",18,gold)
	button(181,420,120,"全部 %d  K"%rows.size(),"敌情",jade,true,31)
	button(308,420,55,"展开" if turn.folded else "收起","收报",pale,true,31)
	if turn.folded:return
	if not rows:text(29,461,"本轮未发现敌军行动",16,muted)
	for i in count:
		var r=rows[i]
		var y=457+i*58
		var rect=Rect2(23,y,341,54)
		explain(rect,"点击定位相关据点或事发位置，按 K 查看完整报告")
		buttons.append([rect,"快报/"+str(i)])
		skin("chip",23,y,341,54,Color(.56,.87,.82,.14 if rect.has_point(g.mouse) else .035))
		portrait(r.name,30,y+6,42)
		gauge(32,y+39,38,3,r.hp,100,HP)
		gauge(32,y+44,38,3,r.energy,100,STAMINA)
		text(82,y+3,"%s军  %s   %d兵"%[s.side_name(r.side),r.name,r.men],16,white)
		skin("chip",292,y+4,65,22,news_color(r))
		center(324,y+5,r.category,14,white)
		text(82,y+28,r.action+"  ·  "+(r.alert if r.alert else r.desc),15,gold if r.rank<=1 else muted,277)
func news_panel():
	var turn=g.turns
	var days=s.state.get("scout_days",[])
	window("敌军行动报告",112)
	if not days:
		center(720,360,"结束回合后生成报告，按 I 可查看当前敌军动向",19,muted)
		button(623,510,194,"当前敌军动向","分类/3",jade)
		return
	var report=days[turn.scout_day]
	var rows=report.rows
	text(440,142,"第 %d 回合开始    ·    共 %d 条"%( [report.day+1,rows.size()] ),18,gold)
	button(829,133,141,"上一回合","旧报",pale,turn.scout_day+1<days.size())
	button(980,133,140,"下一回合","新报",pale,turn.scout_day>0)
	var pages=maxi(1,ceili(rows.size()/5.0))
	g.page=clampi(g.page,0,pages-1)
	for item in [[218,"军情"],[346,"敌方武将"],[499,"兵力"],[650,"行动"],[873,"目标 / 战况"],[1144,"回合开始时的位置"]]:
		center(item[0],202,item[1],16,muted)
	for i in range(g.page*5,mini(rows.size(),g.page*5+5)):
		var r=rows[i]
		var y=236+(i%5)*70
		draw_rect(Rect2(176,y,1088,66),Color("182c35") if i%2==0 else Color("14252d"))
		box(186,y+15,66,35,news_color(r))
		center(219,y+22,r.category,16,white)
		portrait(r.name,273,y+8,50)
		gauge(275,y+47,46,4,r.hp,100,HP)
		gauge(275,y+53,46,4,r.energy,100,STAMINA)
		text(336,y+8,r.name,18,gold)
		text(336,y+34,s.side_name(r.side)+"军",15,muted)
		center(499,y+21,str(r.men),18)
		center(650,y+21,r.action,17)
		if r.rank==1:
			center(873,y+8,r.alert,17,gold)
			center(873,y+35,r.desc.get_slice("  ·  ",0),15,muted)
		else:center(873,y+21,r.desc,17,gold if r.rank<=0 else white)
		if r.city!=r.p:button(1040,y+14,96,"事发地" if r.category in ["战况","失守"] else "敌军","报位/"+str(i))
		if r.city>=0:button(1147,y+14,103,s.cities[r.city].title,"报城/"+str(i),jade)
	if not rows:center(720,370,"本轮未发现敌军行动",20,muted)
	text(184,592,"告急  ·  攻向我方且余程不超过 5 格       邻近  ·  5 格内发现敌军，未攻向我方       来袭  ·  远途攻向我方",15,muted)
	officer_footer(pages)
	button(179,640,200,"当前敌军动向  I","分类/3",jade)
	button(1070,640,190,"返回地图","关闭")
const Guide=preload("res://game/guide.gd")
var hint=""
var hint_box=Rect2()
var hint_target=Rect2()
func explain(r,body):
	if r.has_point(g.mouse):
		hint=body
		hint_target=r
func paint_hint():
	hint_box=Rect2()
	if not hint:return
	var lines=hint.split("\n")
	var height=43+24*(lines.size()-1)
	var w=30.
	for line in lines:w=maxf(w,ceilf(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+30)
	var x=clampf(g.mouse.x+13,8,1432-w)
	var y=hint_target.end.y+7
	if y>758 or hint_target.size.y>120 or hint_target.position.y==193:y=hint_target.position.y-51
	if hint_target.size.x>=850:y=138
	if y<8:y=clampf(g.mouse.y+23,8,758)
	y=minf(y,801-height)
	if not g.panel and not s.event and not g.rts and not g.mobile.enabled:
		var reserved=[march_rect,news_rect]
		if not g.before_map and s.arrivals():reserved.append(ARRIVAL)
		for area in reserved:
			if area.has_area() and area.intersects(Rect2(x,y,w,height)):
				y=area.position.y-height-6 if area.position.y>height+70 else area.end.y+6
	hint_box=Rect2(x,y,w,height)
	skin("tip",x,y+3,w,height,Color(0,0,0,.33))
	skin("tip",x,y,w,height)
	draw_rect(Rect2(x+1,y+1,3,height-2),gold)
	for j in lines.size():text(x+15,y+11+j*24,lines[j],16,white)
const ATTRS={"等级":"level","武力":"war","统率":"lead","智力":"wit","政治":"politics","魅力":"charm","忠诚":"loyal","健康":"hp","体力":"energy","武将":"name","状态":"status","编队":"slot","原属 / 去向":"place","阵营":"place","驻地 / 身份":"place","所在城池 / 队伍":"place"}
var sorts={}
func change_sort(mode,col):
	if not col in ATTRS:return
	var order=sorts.get(mode,[])
	if not order or order[0]!=col:sorts[mode]=[col,true]
	elif order[1]:sorts[mode]=[col,false]
	else:sorts.erase(mode)
	if mode=="battle":g.sim.event.list_page=0
	elif mode in ["city","prison"]:
		g.pool_page=0
		g.chosen=""
	else:
		g.page=0
		g.seek_hero=false
		if mode in ["book","enemy"]:g.hero=""
func sorted_names(names,mode,places={}):
	if not sorts.has(mode):return names
	var order=sorts[mode]
	var attr=ATTRS[order[0]]
	var out=names.duplicate()
	var values={}
	var original={}
	for i in names.size():
		var n=names[i]
		original[n]=i
		var u=g.sim.event.roster[n] if mode=="battle" and g.sim.event.has("roster") else g.sim.heroes[n]
		match attr:
			"name":values[n]=n
			"hp":values[n]=health(u)
			"energy":values[n]=stamina(u)
			"place":
				if mode=="city":values[n]=int(g.sim.cities[g.city_id].gov==n)
				else:values[n]=places.get(n,"")
			"slot":values[n]=3-g.draft.find(n) if n in g.draft else -1 if u.injury else 0
			_:values[n]=u[attr]
	out.sort_custom(func(a,b):
		if values[a]==values[b]:return original[a]<original[b]
		return values[a]>values[b] if order[1] else values[a]<values[b])
	return out
func sort_head(mode,col,x,w):
	var r=Rect2(x-w/2.0,193,w,34)
	var hot=r.has_point(g.mouse)
	var order=sorts.get(mode,[])
	var active=not order.is_empty() and order[0]==col
	var desc="点击按"+col+"从高到低排序" if col in ["武力","统率","智力","政治","魅力","忠诚","健康","体力","等级"] else "点击按"+col+"排序"
	if active:desc="点击反向排序" if order[1] else "点击恢复原始顺序"
	if col=="体力":desc+="  ·  蓝条"
	if col=="统率":desc+="  ·  影响战力，每点带 50 兵，多将上限相加"
	if col=="健康":desc+="  ·  红条"
	explain(r,desc)
	buttons.append([r,"排序/"+mode+"/"+col])
	draw_rect(r,pale if hot else Color("254646") if active else Color("ffffff07"))
	center(x-5 if active else x,199,"统率 / 上限" if col=="统率" else col,15,gold if active or hot else white)
	if active:
		var a=x+w/2.0-8
		var sign=1 if order[1] else -1
		draw_line(Vector2(a-4,210-sign*2),Vector2(a,210+sign*3),gold,2)
		draw_line(Vector2(a+4,210-sign*2),Vector2(a,210+sign*3),gold,2)
		draw_rect(Rect2(r.position.x,225,w,2),gold)

var person=preload("res://game/ui/person.gd").new()
var vault=preload("res://game/ui/vault.gd").new()
var talent_book=preload("res://game/shared/talents.gd").new()
func career():
	var n=g.hero
	var u=s.heroes[n]
	var sys=s.growth
	var p=sys.profile(n)
	window("武将成长    ·    "+n,112)
	button(962,133,177,"返回人物" if person.in_growth else "返回武将录","返回武将")
	skin("quiet",178,209,248,446)
	portrait(n,192,222,220)
	center(302,457,"%s   ·   %d 级"%[n,u.level],23,gold)
	center(302,503,"经验   %d / %d"%[u.xp,sys.need(u)] if u.level<sys.MAX_LEVEL else "已满级",16)
	gauge(201,537,202,8,u.xp if u.level<sys.MAX_LEVEL else 1,sys.need(u) if u.level<sys.MAX_LEVEL else 1,amber)
	center(302,564,"带兵上限",16,muted)
	center(302,589,"%d 兵"%sys.troop_limit(u),26,amber)
	var cols=[499,610,717,818,919]
	for j in 5:center(cols[j],212,["属性","一级","每级","加成","当前"][j],16,muted)
	for j in sys.data.fields.size():
		var y=251+44*j
		var current=u[sys.data.fields[j]]
		var bonus=current-roundi(p.base[j]+(u.level-1)*p.growth[j])
		draw_rect(Rect2(453,y,514,42),Color("ffffff09") if j%2==0 else Color("ffffff03"))
		var row=[["武力","统率","智力","政治","魅力","体力上限"][j],int(p.base[j]),"+%.2f"%p.growth[j] if j<5 else "+%d"%p.growth[j],"+%d"%bonus if bonus else "—",current]
		for k in 5:center(cols[k],y+8,row[k],17,amber if k==4 else mist if k==2 else white)
	text(460,517,"统率 %d × %d ＝ %d 兵    ·    多将带兵上限相加"%[u.lead,sys.MEN_PER_LEAD,sys.troop_limit(u)],16,mist)
	text(460,553,"天赋 · %s   %s +%d    3 级激活，8 级强化"%[p.skill,sys.SKILL[p.skill],sys.passive(u)],16,amber)
	var fighter={hero=n,labels=[],effects=[],skills=[]}
	talent_book.init(s.encounter.officer(s,n),fighter)
	for i in fighter.labels.size():
		var x=456+128*i
		var rect=Rect2(x,586,123,62)
		var rank=fighter.skills[i]
		skin("select" if rank else "quiet",x,586,123,62)
		center(x+61,591,"QWER"[i]+" "+fighter.labels[i],15,gold if rank else muted)
		center(x+61,617,("被动 " if i==2 else "")+"◆".repeat(rank) if rank else "%d 级解锁"%[1,2,3,6][i],14,mist)
		explain(rect,talent_book.DESC[fighter.effects[i]]+" · 自动加点，名将大招优先")
	title(1000,208,"随身装备",22)
	var own=n in s.armory.roster(s,s.player)
	for i in 4:
		var y=253+i*73
		var item=u.loadout.get(i)
		var name_text=s.armory.title(item) if item else "空位"
		button(998,y,246,s.armory.SLOTS[i]+"   "+name_text,"宝库/"+str(i),jade if item else pale,own,39)
		if item:
			var detail=vault.worn_detail(item,n,s.armory.governors(s,s.player)) if own and item.key in s.armory.CIVIC else s.armory.detail(item)
			text(1000,y+42,vault.life(item)+"  "+detail,13,Color(s.armory.COLORS[item.q]))
	button(998,544,246,"进入宝库","宝库",jade,own,36)
	text(1000,591,"、".join(sys.PLANS.slice(0,1+sys.rank(s,[n]))),15,amber)
	text(1000,621,"太守加成  +%.1f%%"%(s.economy.governor_bonus(u.wit)*100.),16,amber)

func appeal_button(names,city=null):
	var plan=s.appeal_plan(names,city)
	var local=city!=null
	var x=398 if local else 969
	var y=582 if local else 640
	var w=210 if local else 289
	var key="本城招降" if local else "全部招降"
	var label=key+" · %d金"%plan.cost if plan.count else ("不足200金" if plan.targets else "本轮已劝降")
	button(x,y,w,label,key,jade,plan.count>0,39)
	explain(Rect2(x,y,w,39),("本城" if local else "所有城池")+"按列表顺序跨页劝降，每人200金。本次可劝 %d/%d 人，跳过本回合已拒降者。"%[plan.count,plan.targets.size()])

func captive_places(hosts):
	var places={}
	for n in hosts:
		var former=s.heroes[n].get("captured_from","")
		places[n]=(s.side_name(former) if former in s.cfg.starts else "原属不详")+" · "+hosts[n].title
	return places

func prisoner_panel():
	var hosts=s.prisoners()
	window("回合末  ·  俘将处置    %d 人"%hosts.size(),150)
	var fee=s.economy.captive_cost()
	text(625,140,"继续关押每人每回合 %d 金   ·   合计 %d 金 / 回合"%[fee,fee*hosts.size()],18,amber)
	var places=captive_places(hosts)
	var names=sorted_names(hosts.keys(),"captives",places)
	var pages=maxi(1,ceili(names.size()/7.0))
	g.page=clampi(g.page,0,pages-1)
	var rows=names.slice(g.page*7,g.page*7+7)
	if not rows:return
	if g.chosen not in rows:g.chosen=rows[0]
	var n=g.chosen
	var c=hosts[n]
	officer_table(rows,places,"captives")
	officer_footer(pages)
	portrait(n,192,208,146)
	center(265,365,n,24,gold)
	center(265,405,c.title+"关押",16,muted)
	var refused=s.heroes[n].get("appeal_day",-1)==s.state.day
	var funds=s.economy.funds[s.player]
	center(265,439,"国库 %d 金"%funds,16,amber)
	if g.execution==n:
		center(265,485,"确认斩首"+n+"？",19,gold)
		center(265,520,"永久失去该武将",16,white)
		button(164,563,202,"取消","取消处置",jade)
		button(164,630,202,"确认斩首","确认斩首",red)
	else:
		appeal_button(names)
		button(164,482,202,"本回合已拒降" if refused else "劝降 200金 · %d%%"%s.appeal_chance(c,n),"劝降",jade,not refused and funds>=200)
		explain(Rect2(164,482,202,38),"下回合可再劝" if refused else "国库不足 200 金" if funds<200 else "成功后留在本城，拒降则忠诚降低 8 点，每回合限一次")
		button(164,535,202,"释放","释放")
		explain(Rect2(164,535,202,38),"返回原势力最近据点，原势力没有据点时转为在野")
		button(164,588,202,"斩首","斩首",pale,not s.ruler(n))
		explain(Rect2(164,588,202,38),"需要再次确认，确认后该武将永久离场")
	center(824,579,s.note if s.timer>0 else "选择一名俘将进行处置。关闭后继续关押，下回合末再议。",17,gold)

const Insignia=preload("res://game/shared/insignia.gd")
func display_options():
	buttons.clear()
	hint=""
	draw_rect(Rect2(0,0,1440,810),Color("06101699"))
	plate(250,88,940,634)
	title(301,121,"势力配色",30)
	button(805,119,150,"按敌我关系","色/关系",jade if not Insignia.independent else pale)
	button(968,119,155,"按势力","色/独立",jade if Insignia.independent else pale)
	text(302,177,"点击色块预览，完成后更新旗帜和模型。血量与体力颜色保持不变。",18,muted)
	var keys=["wei","shu","wu","aid","none"] if Insignia.independent else ["own","enemy","aid","none"]
	if Insignia.independent and s.cfg.starts.size()>5:
		keys=[]
		var sides=s.cfg.starts.keys()
		for i in sides.size():
			var side=sides[i]
			var x=303+(i%4)*207
			var y=226+int(i/4)*83
			box(x,y,190,67,ink,brass)
			draw_rect(Rect2(x+12,y+14,38,38),Insignia.tint(side))
			text(x+62,y+20,s.side_name(side)+(" · 我" if side==s.player else ""),17,white)
		text(304,486,"本剧本使用十二种固定势力色。选择按敌我关系可自定义我方与敌方颜色。",16,mist)
	elif Insignia.fixed_red:
		text(300,487,"小地图已启用蓝红配色。点按敌我关系可恢复自定义颜色。",15,mist)
	var names={"wei":"魏军","shu":"蜀军","wu":"吴军","own":"我方","enemy":"敌方","aid":"友援","none":"中立"}
	var used=[]
	var conflict=false
	for i in keys.size():
		var k=keys[i]
		var y=225+i*60
		var preset=Insignia.fixed_red and k in ["own","enemy"]
		var choice=Insignia.DEFAULT[k] if preset else Insignia.picks[k]
		var col=Color(Insignia.SWATCH[choice])
		if col in used:conflict=true
		used.append(col)
		box(301,y,152,42,col.darkened(.44),col)
		center(377,y+8,names[k],18)
		for j in Insignia.SWATCH.size():
			var r=Rect2(490+j*64,y,46,42)
			var c=Color(Insignia.SWATCH[j])
			var hot=control(r,"色/"+k+"/"+str(j))
			draw_rect(r,c)
			if hot>0:draw_rect(r.grow(2),white,false,1.)
			if choice==j:
				draw_rect(r.grow(4),gold,false,2.)
				draw_polyline(PackedVector2Array([r.position+Vector2(12,21),r.position+Vector2(19,28),r.position+Vector2(34,12)]),ink,4.,true)
	draw_line(Vector2(301,534),Vector2(1124,534),brass)
	text(301,558,"英雄战纪画质",19,gold)
	if not Profile.lite:
		button(490,549,150,"精细","色/精细",pale if Insignia.economy else jade)
		button(656,549,150,"流畅","色/流畅",jade if Insignia.economy else pale)
		text(830,558,"流畅模式减少植被和远处阴影",16,muted)
	else:text(490,558,"流畅",19,mist)
	text(301,626,"颜色重复，势力分色会自动避开同色" if conflict else "已应用当前配色" if g.preference_ok else "本次生效，无法写入本机",17,coral if conflict or not g.preference_ok else muted)
	button(758,619,155,"恢复默认","色/默认")
	button(932,619,190,"完成    Esc","色/完成",jade)
