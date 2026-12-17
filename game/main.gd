extends Node3D
var sim=preload("res://game/strategy/campaign.gd").new()
var world=preload("res://game/valley.gd").new()
var hud=preload("res://game/hud.gd").new()
var cam=Camera3D.new()
var focus=Vector2(140,26)
var smooth=focus
const MIN_ZOOM=12.0
const MAX_ZOOM=290.0
var pointer_ready=false
var zoom=61.0
var distance=61.0
var yaw=0.0
var pitch=.84
const Turns=preload("res://game/turns.gd")
var turns=Turns.new()
var t=0.0
var selected=[0]
var diplomacy=preload("res://game/diplomacy.gd").new()
var archives=preload("res://game/archives.gd").new()
var panel="选国"
var era_pick=""
var berth=0
var city_id=-1
var draft=[]
var transfer=preload("res://game/transfer.gd").new()
var troops=1000
var unit_type=0
var recruit_type=0
var kinds=["民兵","盾兵","枪兵","弓箭兵","轻骑兵","重骑兵","投石兵"]
var layout=preload("res://game/formation_ui.gd").new()
var mouse=Vector2.ZERO
var drag=null
var middle=false
var hidden=false
var preview=false
var demo=-1
var demo_clock=0.0
var tests=false
var hover=-1
var follow=false
var before_map={}
var labels={}
var office=-1
var chosen=""
var selected_build=-1
var page=0
var hero=""
var seek_hero=false
var styles=preload("res://game/themes/map_styles.gd").new()
const Insignia=preload("res://game/shared/insignia.gd")
var options=false
var preference_ok=true
var preference_dirty=false
func _ready():
	tests=OS.is_debug_build() and "--test" in OS.get_cmdline_user_args()
	if not tests:Insignia.restore()
	preview=OS.has_feature("web")
	add_child(world)
	world.build(sim)
	add_child(cam)
	cam.fov=44
	cam.near=.15
	cam.far=950
	cam.current=true
	styles.notice.connect(sim.msg)
	styles.changed.connect(apply_theme)
	styles.palette_changed.connect(hud.palette)
	styles.start(world.catalog,world.model_dir,tests)
	add_child(styles.surface)
	styles.surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(hud)
	hud.g=self
	hud.menu.art.start(self)
	hud.palette(styles.themes[styles.current])
	focus=sim.point(sim.home())
	smooth=focus
	camera(1)
	world.update(0,cam.position)
	if tests and OS.is_debug_build():call_deferred("selftest")
	if "--demo" in OS.get_cmdline_user_args() or "--record" in OS.get_cmdline_user_args():
		demo=0
		if preview and "--record" in OS.get_cmdline_user_args():RenderingServer.frame_post_draw.connect(record)
func apply_theme(pack,atlas,models):
	world.catalog=models.catalog
	world.model_dir=models.base
	world.templates.clear()
	if models.override_dir:world.external_catalog(models.override_dir)
	world.restyle(pack)
	hud.realm=atlas
	hud.scroll=atlas
	hud.palette(pack)
	hud.queue_redraw()

func location(a):
	var q=a.pos
	if sim.stationed(a):return q
	if a.port>=0:return world.sea_point(a)
	if a.port<0 and a.p in sim.cities:
		var others=sim.armies.values().filter(func(b):return b.p==a.p and not sim.stationed(b))
		var index=others.find(a)
		var offset=Vector2(-9 if index%2==0 else 9,5-int(index/2)*5)
		q+=offset*clampf(1.-q.distance_to(sim.point(a.p))/13,0,1)
	return q
func choose_opening(index):
	if not era_pick:
		if index<sim.eras.YEARS.size():era_pick=sim.eras.YEARS[index]
	else:
		var sides=sim.eras.campaigns[era_pick].starts.keys()
		if index<sides.size():begin(sides[index],era_pick)
	hud.buttons.clear()

func begin(side,year="legacy"):
	hud.menu.reset()
	era_pick=""
	hud.ranks.faction=""
	hud.sorts.clear()
	before_map={}
	hero=""
	seek_hero=false
	sim.reset(side,year)
	squad_page=0
	selected=[0]
	panel=""
	turns=Turns.new()
	focus=sim.armies[0].pos
	smooth=focus
	zoom=54
	distance=zoom
	yaw=0.
	pitch=.78
	follow=false
	hidden=false
	labels={}
	drag=null
func chengdu():
	leave_map()
	follow=false
	focus=sim.point(sim.by_id.cd)
	smooth=focus
	yaw=.36
	pitch=.56
	zoom=25
	distance=zoom
func camera(dt):
	selected=selected.filter(func(i):return i in sim.armies)
	if follow and selected:focus=location(sim.armies[selected[0]])
	focus=focus.clamp(Vector2(-1,-1),Vector2(sim.w*18-9,(sim.h-1)*sim.DZ))
	smooth=smooth.lerp(focus,1-exp(-dt*9))
	distance=lerpf(distance,zoom,1-exp(-dt*11))
	var p=world.at(smooth)+Vector3.UP*2
	cam.position=p+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	cam.look_at(p)
func screen(v):
	if cam.is_position_behind(v):return Vector2(-1000,-1000)
	return cam.unproject_position(v)
func unit_xy(a):return screen(world.at(location(a))+Vector3.UP*2.4)
func city_xy(c):return screen(world.place(c.p)+Vector3.UP*(6.4 if c.type=="city" else 4.6))
func hit(pos):
	var ray=cam.project_ray_normal(pos)
	if ray.y>=-.01:return -1
	var origin=cam.project_ray_origin(pos)
	var p=origin-ray*(origin.y/ray.y)
	for j in 3:
		var alt=world.ground(world.logical_map(Vector2(p.x,p.z)))
		p=origin+ray*((alt-origin.y)/ray.y)
	var v=world.logical_map(Vector2(p.x,p.z))
	var n=sim.nearest(v)
	return n if sim.point(n).distance_to(v)<12 else -1
func pick(pos,hover_only=false):
	for idx in labels.keys():
		if labels[idx].has_point(pos):return idx
	var best=clampf(1000/distance,15,62)
	var id=-1
	for a in sim.armies.values():
		if sim.stationed(a):continue
		var feet=screen(world.at(location(a)))
		var top=unit_xy(a)
		if top.x<0 or feet.x<0:continue
		var d=Geometry2D.get_closest_point_to_segment(pos,feet,top).distance_to(pos)
		if d<best:
			id=a.id
			best=d
	if id>=0:return id
	if not hidden:
		# Hit the pavilion, planks or boat, without a permanent marker.
		best=INF
		for p in hud.dock_hits:
			var dock=world.landings[p]
			var head=world.dock_point(p)
			var top=screen(head)
			var base=screen(head-Vector3.UP*2.55)
			if top.x<0 or base.x<0:continue
			var along=Vector3(dock.axis.x,0,dock.axis.y)
			var foot=head-Vector3.UP*2.55
			var start=screen(foot-along*(dock.span-(5. if p in sim.cities else 1.5))+Vector3.UP*world.place(p).y)
			var boat=screen(foot+along*1.7)
			var d=Geometry2D.get_closest_point_to_segment(pos,top,base).distance_to(pos)
			if boat.x>=0:d=minf(d,pos.distance_to(boat))
			if start.x>=0:d=minf(d,Geometry2D.get_closest_point_to_segment(pos,start,base).distance_to(pos)*1.65)
			if d<best and d<clampf(1180./distance,6.,54.):
				best=d
				id=30000+p
		if id>=0:return id
	# Roofs can project outside the ground tile at shallow camera angles.
	var radius=clampf(2200./distance,9.,112.)
	for c in sim.cities.values():
		var top=city_xy(c)
		var foot=screen(world.place(c.p))
		if foot.x<0 or top.x<0:continue
		var d=Geometry2D.get_closest_point_to_segment(pos,foot,top).distance_to(pos)
		if d<radius:
			id=10000+c.p
			radius=d
	if id>=0:return id
	var cell=hit(pos)
	if not hover_only and cell in sim.cities:return 10000+cell
	if cell in sim.state.buildings:return 20000+cell
	return -1
var squad_page=0
var dismiss_from=""
var dismiss_id=-1
var pool_page=0
var prison=false
var execution=""
var team_tab=true
var slider_panel=""
var receiver=0
var cargo=2
func owned():
	var result=sim.cities.keys().filter(func(k):return sim.cities[k].side==sim.player and k!=city_id)
	result.sort_custom(func(a,b):return sim.point(a).distance_to(sim.point(city_id))<sim.point(b).distance_to(sim.point(city_id)))
	return result
func administration(k):
	open_city(k)

func open_city(k):
	hud.menu.city=k
	city_id=k
	team_tab=true
	pool_page=0
	prison=false
	berth=0
	panel="城池"
	draft=[]
	troops=mini(1000,sim.cities[k].guard)
	unit_type=0
	recruit_type=0
	chosen=""
func choose(pos,shift=false,twice=false):
	hud.menu.city=-1
	var id=pick(pos)
	if id>=30000:
		selected_build=id-30000
		panel="渡口"
	elif id>=20000:
		selected_build=id-20000
		panel="设施"
	elif id>=10000:open_city(id-10000)
	elif id>=0:
		var a=sim.armies[id]
		if a.side!=sim.player:
			office=id
			page=0
			panel="军情"
			return
		if not shift:selected=[]
		if id in selected and shift:selected.erase(id)
		elif id not in selected:selected.append(id)
		follow=twice
		if twice:
			leave_map()
			focus=location(a)
			follow=true
	elif not shift:selected=[]
func order(pos,shift=false,merge=false):
	if selected.is_empty():
		sim.msg("请先左键选择我军")
		return
	var id=pick(pos)
	var p=hit(pos)
	var mode="行军"
	var target=-1
	if id>=30000:p=id-30000
	elif id>=20000:p=id-20000
	elif id>=10000:
		p=id-10000
		mode="入城" if not sim.hostile(p) else "攻城"
	elif id>=0:
		var b=sim.armies[id]
		if b.port>=0:sim.msg("船队在水上，请改选渡口或河道");return
		p=b.p
		target=id
		mode="追击" if b.side!=sim.player else "合并" if merge else "跟随"
	elif p in sim.cities:mode="入城" if not sim.hostile(p) else "攻城"
	if p<0:return
	if sim.travel(selected,p,shift,mode,target):follow=true
func leave_map():
	if before_map.is_empty():return
	focus=before_map.focus
	zoom=before_map.zoom
	yaw=before_map.yaw
	pitch=before_map.pitch
	follow=before_map.tracked>=0 and not selected.is_empty() and selected[0]==before_map.tracked and selected[0] in sim.armies
	before_map={}
func toggle_map():
	if not before_map.is_empty():
		leave_map()
		return
	hidden=false
	drag=null
	hud.national=false
	before_map={focus=focus,zoom=zoom,yaw=yaw,pitch=pitch,tracked=selected[0] if follow and selected else -1}
	focus=Vector2(184,135)
	zoom=422
	yaw=0
	pitch=1.5
	follow=false
func zoom_in(factor):
	if before_map:
		if factor<1:leave_map()
		return
	zoom=clampf(zoom*factor,MIN_ZOOM,MAX_ZOOM)
func slide(v):
	follow=false
	focus=world.logical_map(world.project_map(focus)+v.rotated(-yaw))
func _notification(what):
	if what==NOTIFICATION_WM_MOUSE_EXIT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		pointer_ready=false
		if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if rts:
				rts.paused=true
				rts.drag=null
				rts.pan=null
			drag=null
			middle=false
			slider_panel=""

# Use client pixels so letterboxing and DPI scaling cannot move the trigger zone.
func edge_direction(pos:Vector2,size:Vector2)->Vector2:
	if not Rect2(Vector2.ZERO,size).has_point(pos):return Vector2.ZERO
	var edge=clampf(minf(size.x,size.y)*.021,12.,30.)
	var gap=size-Vector2.ONE-pos
	var x=clampf(1.-gap.x/edge,0.,1.)-clampf(1.-pos.x/edge,0.,1.)
	var y=clampf(1.-gap.y/edge,0.,1.)-clampf(1.-pos.y/edge,0.,1.)
	return Vector2(x,y).limit_length()

func pan_camera(dt,keys,edge):
	if panel or sim.event or sim.state.ends or turns.active or before_map or middle or demo>=0 or drag!=null:return
	var v=(keys+edge).limit_length()
	if v.length_squared()>0:slide(v*distance*.79*minf(dt,.1))

func slide_troops(x):
	if panel=="驻城调配":
		var bounds=transfer.bounds(sim,draft,true)
		var cap=sim.capacity(draft)
		var wanted=roundi(clampf((x-558.)/535.,0.,1.)*cap)
		transfer.soldiers=clampi(wanted,bounds[0],maxi(bounds[0],mini(bounds[1],cap)))
	elif panel=="出征":
		var cap=draft_limit()
		var limit=mini(cap,sim.cities[city_id].guard)
		if limit>=100:troops=clampi(roundi(clampf((x-189.)/180.,0.,1.)*cap),100,limit)

func handle_slider(e):
	if slider_panel!=panel:slider_panel=""
	if e is InputEventKey and e.pressed:slider_panel=""
	if not e is InputEventMouse:return false
	if slider_panel:
		if e is InputEventMouseMotion:slide_troops(e.position.x)
		elif e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			slide_troops(e.position.x)
			slider_panel=""
		return true
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT or not e.pressed:return false
	if panel not in ["出征","驻城调配"] or sim.event or not draft:return false
	var area=Rect2(547,496,557,30) if panel=="驻城调配" else Rect2(179,464,200,23)
	if not area.has_point(e.position):return false
	slider_panel=panel
	slide_troops(e.position.x)
	return true

var rts=null
func open_field(practice=false,formation=false):
	if rts:return
	if practice:
		if panel!="选国":return
	elif sim.event.get("kind")!="提示" or sim.event.own<=0 or sim.event.other<=0:return
	rts=preload("res://game/battle/formation_ui.gd").new() if formation else preload("res://game/battle/command.gd").new()
	var request=sim.encounter.build(sim,practice)
	if formation and practice:
		for i in [1,2,3,4]:
			var sample=sim.encounter.build(sim,i)
			if sample.siege:
				sample.groups[int(sample.defending)].mix=[450,950,850,900,600,350,300]
			rts.samples.append(sample)
	styles.suspend(true)
	world.hide()
	add_child(rts.field)
	rts.completed.connect(close_field)
	rts.start(request,mouse)
	hud.buttons=[]
	hud.queue_redraw()

func close_field(answer):
	if not rts:return
	if not rts.trial and not sim.encounter.accept(sim,answer):
		sim.encounter.cancel()
		sim.msg("战斗数据不一致，未结算，请重新进入战斗")
	cam.current=true
	world.show()
	rts.field.queue_free()
	rts=null
	styles.suspend(false)
	hud.buttons=[]
	drag=null
	middle=false
	hud.queue_redraw()

func _input(e):
	if demo>=0:return
	if e is InputEventMouse:mouse=e.position
	if e is InputEventMouseMotion:pointer_ready=true
	if sim.event.get("kind")=="宣战":
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
			action("知悉" if sim.event.incoming else "取消进攻")
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in hud.buttons:
				if btn[0].has_point(mouse):action(btn[1]);break
		return
	if rts:rts.input(e,hud.buttons);return
	if layout.mode:layout.input(self,e);return
	if options:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_F11,KEY_ENTER]:action("色/完成")
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in hud.buttons:
				if btn[1].begins_with("色/") and btn[0].has_point(mouse):
					action(btn[1])
					break
		return
	if hud.menu.input(self,e):return
	if handle_slider(e):return
	if turns.active and not sim.event:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_SPACE:turns.fast=not turns.fast
			if e.keycode==KEY_ESCAPE:turns.until_day=sim.state.day+1
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in hud.buttons:
				if btn[0].has_point(mouse) and btn[1] in ["快进","本轮停"]:action(btn[1]);return
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if sim.event:
			if e.keycode==KEY_ESCAPE and sim.event.kind=="战报":action("返回地图")
			return
		if e.keycode==KEY_F11 and panel in ["选国","","帮助"] and not sim.state.ends:
			action("配色")
			return
		if e.keycode==KEY_F10 and panel in ["选国","","帮助","菜单设置"] and not sim.state.ends:
			styles.cycle()
			return
		if panel=="外交" and sim.alliance.pending(sim):return
		if panel=="战役档案":
			if e.keycode==KEY_ESCAPE:archives.cancel(self)
			return
		if panel=="选国":
			match e.keycode:
				KEY_F4:open_field(1,true)
				KEY_F5:open_field(4)
				KEY_F6:open_field(3)
				KEY_F7:open_field(2)
				KEY_F8:open_field(true)
				KEY_ESCAPE:era_pick=""
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:choose_opening(e.keycode-KEY_1)
				KEY_F9:action("读取")
			return
		if e.keycode==KEY_ESCAPE:
			if panel in ["征召武将","遣散确认"]:action("关闭")
			elif panel=="处置俘将" and execution:execution=""
			elif panel=="解散确认":action("取消解散")
			elif panel=="驻城调配":transfer.leave(self)
			elif panel!="":panel=""
			elif before_map:leave_map()
			elif hidden:hidden=false
			else:selected=[]
			return
		if panel=="城池" and e.keycode==KEY_Z:action("部队列表");return
		if panel=="敌情" and e.keycode==KEY_I:turns.open_agenda(self,3);return
		if panel=="军务" and e.keycode==KEY_K:turns.open_scout(self);return
		if panel!="" or sim.event:return
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER:turns.start(self,e.shift_pressed)
			KEY_SPACE:turns.next(self)
			KEY_J:turns.review(self)
			KEY_L:turns.open_agenda(self)
			KEY_K:turns.open_scout(self)
			KEY_I:turns.open_agenda(self,3)
			KEY_V:hud.show_range=not hud.show_range
			KEY_X:action("前线")
			KEY_F1:panel="帮助"
			KEY_F5:action("保存")
			KEY_F9:action("读取")
			KEY_H:leave_map();hidden=not hidden
			KEY_S:action("停止")
			KEY_TAB:action("武将")
			KEY_F:leave_map();yaw=0.0;focus=sim.point(sim.by_id[sim.cfg.starts[sim.player].port]);zoom=52;follow=false
			KEY_N:leave_map();yaw=0.0
			KEY_G:action("切图")
			KEY_C:chengdu()
			KEY_Z:action("部队列表")
			KEY_P:action("全国武将")
			KEY_U:action("全国城池")
			KEY_T:panel="战局"
			KEY_Y:action("外交")
			KEY_B:action("郡府")
			KEY_HOME:leave_map();yaw=0.0;focus=sim.point(sim.home());zoom=52;follow=false
			KEY_M:action("全图")
			KEY_R:panel="重开"
	if e is InputEventMouseMotion and middle and not before_map and panel=="" and not sim.event:
		if e.shift_pressed:
			yaw-=e.relative.x*.006
			pitch=clampf(pitch+e.relative.y*.004,.34,1.5)
		else:slide(-e.relative*distance*.0012)
	if not e is InputEventMouseButton:return
	if e.button_index==MOUSE_BUTTON_MIDDLE:
		middle=e.pressed
		return
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and drag!=null:
			if panel=="" and not sim.event and not sim.state.ends:
				if drag.distance_to(mouse)>8:
					hud.menu.city=-1
					var r=Rect2(drag,mouse-drag).abs()
					if not e.shift_pressed:selected=[]
					for a in sim.armies.values():
						if a.side==sim.player and not sim.stationed(a) and a.id not in selected and r.has_point(unit_xy(a)):selected.append(a.id)
				else:choose(mouse,e.shift_pressed)
			drag=null
		return
	if e.button_index==MOUSE_BUTTON_LEFT:
		for btn in hud.buttons:
			if btn[0].has_point(mouse):
				action(btn[1])
				return
	if panel!="" or sim.event or sim.state.ends!="":return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_in(.83 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.21)
		return
	if not hidden and not before_map and (hud.menu.side_rect.has_point(mouse) or hud.news_rect.has_point(mouse)):return
	if not hidden and not before_map and e.button_index==MOUSE_BUTTON_LEFT and mouse.distance_to(Vector2(1387,123))<30:
		yaw=0.0
		return
	if not hidden and not before_map and hud.mapbox.has_point(mouse):
		var pos=hud.unchart((mouse-hud.mapbox.position)/hud.mapbox.size*hud.atlas.size)
		if e.button_index==MOUSE_BUTTON_LEFT:leave_map();yaw=0.0;focus=pos;follow=false
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if sim.travel(selected,sim.nearest(pos),e.shift_pressed):leave_map();follow=true
		return
	if not hidden and not before_map and (mouse.y<64 or mouse.y>655):return
	if before_map and not hidden and hud.atlas.has_point(mouse):
		if mouse.distance_to(Vector2(1364,78))<50 and e.button_index==MOUSE_BUTTON_LEFT:return
		var target=hud.map_pick(mouse)
		if e.button_index==MOUSE_BUTTON_LEFT:
			leave_map()
			follow=false
			focus=sim.point(target)
			yaw=0.0
			smooth=focus
			distance=zoom
			labels={}
			return
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if sim.travel(selected,target,e.shift_pressed,"攻城" if sim.hostile(target) else "行军"):
				leave_map()
				follow=true
			return
	if before_map and e.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return
	match e.button_index:
		MOUSE_BUTTON_LEFT:
			if e.double_click:choose(mouse,false,true)
			else:drag=mouse
		MOUSE_BUTTON_RIGHT:order(mouse,e.shift_pressed,e.ctrl_pressed)
func draft_limit():
	return sim.capacity(draft)
func decide_prisoner(key):
	var hosts=sim.prisoners()
	var n=chosen
	var confirm=execution
	execution=""
	hud.buttons=[]
	if key=="关闭":panel=""
	elif key.begins_with("选俘/"):chosen=key.get_slice("/",1)
	elif key.begins_with("排序/"):
		hud.change_sort("captives",key.get_slice("/",2))
		chosen=""
	elif key in ["下一页","上一页"]:
		page+=1 if key=="下一页" else -1
		chosen=""
	elif n in hosts:
		if key=="斩首":execution=n
		elif key in ["释放","劝降"] or (key=="确认斩首" and confirm==n):
			if sim.manage(hosts[n],"斩首" if key=="确认斩首" else key,n):
				chosen=""
				if not sim.prisoners():panel=""

func action(key):
	if sim.event.get("kind")=="宣战":
		if key in (["知悉"] if sim.event.incoming else ["确认宣战","取消进攻"]):
			hud.buttons=[]
			sim.answer_conflict(key=="确认宣战")
			hud.queue_redraw()
		return
	if hud.menu.action(self,key):return
	if hud.hiring.handle(self,key):return
	if key in ["确认出征","待命队","本营","结束回合","连行","前线","告急","重新出征"] or key.begins_with("队/"):hud.menu.city=-1
	if panel=="外交":diplomacy.action(self,key);return
	if key=="外交":
		if not panel and not sim.event and not turns.active and not sim.state.ends:diplomacy.open(self)
		return
	if panel=="战役档案":archives.action(self,key);return
	if panel=="选国" and key.begins_with("起兵/"):
		choose_opening(int(key.get_slice("/",1)))
		return
	if key=="重选时代":era_pick="";return
	if key in ["敌方全红","势力分色"]:
		Insignia.preset(key=="势力分色")
		preference_ok=tests or Insignia.save()==OK
		if not preference_ok:sim.msg("已切换配色，本机保存失败")
		hud.queue_redraw()
		return
	if key=="配色":
		options=true
		middle=false
		drag=null
		hud.buttons.clear()
		hud.queue_redraw()
		return
	if key.begins_with("色/"):
		var op=key.get_slice("/",1)
		match op:
			"完成":
				options=false
				if preference_dirty:
					Insignia.revision+=1
					preference_dirty=false
				hud.buttons.clear()
			"默认":
				Insignia.picks=Insignia.DEFAULT.duplicate()
				Insignia.independent=false
				Insignia.fixed_red=false
				Insignia.economy=false
			"关系","独立":
				Insignia.independent=op=="独立"
				Insignia.fixed_red=false
			"精细","流畅":Insignia.economy=op=="流畅"
			_:
				if not Insignia.picks.has(op):return
				if op in ["own","enemy"]:Insignia.fixed_red=false
				Insignia.picks[op]=clampi(int(key.get_slice("/",2)),0,Insignia.SWATCH.size()-1)
		if options:
			preference_dirty=true
			preference_ok=tests or Insignia.save()==OK
		hud.queue_redraw()
		return
	if key.begins_with("主题/") and not rts and not sim.event and not turns.active:
		styles.apply(key.get_slice("/",1))
		return
	if panel=="处置俘将":
		decide_prisoner(key)
		return
	if key in ["集结","分兵","预备兵","将才"]:
		layout.begin(self,key)
		return
	if key=="回合演武":open_field(1,true);return
	if key=="攻城演武":open_field(3);return
	if key=="守城演武":open_field(4);return
	if key=="援军演武":open_field(2);return
	if key=="演武":open_field(true);return
	if key.begins_with("排序/"):
		hud.change_sort(key.get_slice("/",1),key.substr(key.find("/",3)+1))
		return
	if sim.event:
		match key:
			"战上一页":sim.event.list_page=maxi(0,sim.event.get("list_page",0)-1)
			"战下一页":sim.event.list_page=sim.event.get("list_page",0)+1
			"撤退":sim.retreat()
			"战术":
				if sim.event.kind=="提示":sim.growth.forecast(sim.event,(sim.event.plan+1)%(sim.event.rank+1))
			"手动战斗":open_field()
			"军阵回合":open_field(false,true)
			"自动战斗":sim.resolve()
			"返回地图":
				if sim.event.kind=="战报":
					if not sim.event.get("replay",false):turns.remember(sim)
					sim.event={}
					sim.war.process_ready(sim)
					if sim.state.ends:turns.active=false
		return
	if transfer.action(self,key):return
	if hud.ranks.action(self,key):return
	var c=sim.cities.get(city_id)
	if c and c.side==sim.player:
		match key:
			"守军出击":
				sim.war.sortie(sim,c)
				return
			"守将":
				if chosen in c.leaders:c.leaders.erase(chosen)
				elif chosen in c.pool and not sim.heroes[chosen].injury and c.leaders.size()<3:c.leaders.append(chosen)
				return
			"自动守城":c.leaders=[];return
	if key=="敌情":turns.open_scout(self);return
	if key=="收报":turns.folded=not turns.folded;return
	if key in ["旧报","新报"]:
		turns.scout_day=clampi(turns.scout_day+(1 if key=="旧报" else -1),0,maxi(0,sim.state.get("scout_days",[]).size()-1))
		page=0
		return
	if key.begins_with("快报/") or key.begins_with("报位/") or key.begins_with("报城/"):
		if key.begins_with("快报/"):turns.scout_day=0
		turns.scout_jump(self,int(key.get_slice("/",1)),not key.begins_with("报位/"))
		return
	if key.begins_with("分类/"):turns.open_agenda(self,int(key.get_slice("/",1)));return
	if key.begins_with("定位/"):turns.jump(self,int(key.get_slice("/",1)));return
	if key=="出征":layout.saved=[];page=0;panel="出征";return
	if key=="部队列表":
		page=0
		panel="部队列表"
		return
	if key=="队上一页":squad_page=maxi(0,squad_page-1);return
	if key=="队下一页":squad_page+=1;return
	if key.begins_with("解编/") and panel in ["部队列表","城池"]:
		var uid=int(key.get_slice("/",1))
		if uid in sim.armies and sim.armies[uid].side==sim.player and sim.stationed(sim.armies[uid]):
			if panel=="城池" and (not team_tab or sim.armies[uid].p!=city_id):return
			if sim.hostile(sim.armies[uid].p):return
			dismiss_from=panel
			dismiss_id=uid
			panel="解散确认"
		return
	if panel=="解散确认" and key in ["确认解散","取消解散","关闭"]:
		if key=="确认解散" and sim.disband(dismiss_id):
			selected.erase(dismiss_id)
			if not selected:follow=false
		dismiss_id=-1
		panel=dismiss_from
		dismiss_from=""
		return
	if key in ["驻队","驻将","俘虏","驻上一页","驻下一页"]:
		chosen=""
		if key in ["驻队","驻将","俘虏"]:
			team_tab=key=="驻队"
			prison=key=="俘虏"
			pool_page=0
		else:pool_page=maxi(0,pool_page+(1 if key=="驻下一页" else -1))
		return
	if key=="劝降":
		if chosen in c.captives:
			sim.manage(c,key,chosen)
			if chosen in c.pool:
				prison=false
				pool_page=int(hud.sorted_names(c.pool,"city").find(chosen)/6)
		return
	if key=="补给":
		for uid in selected:
			if uid in sim.armies:sim.reinforce(sim.armies[uid])
		return
	if key=="上一页":page=maxi(page-1,0);return
	if key=="下一页":page+=1;return
	if key=="成长" and panel=="武将":panel="成长";return
	if key=="返回武将":panel="武将";return
	if key.begins_with("佩戴/") and panel=="成长":
		sim.growth.equip(sim,hero,int(key.get_slice("/",1)))
		return
	if key.begins_with("选像/"):
		hero=key.get_slice("/",1)
		return
	if key=="武将" or key.begins_with("画像/"):
		hero=key.get_slice("/",1) if key!="武将" else ""
		seek_hero=hero!=""
		page=0
		panel="武将"
		return
	if key.begins_with("敌情/"):
		office=int(key.substr(3))
		panel="军情"
		return
	if key.begins_with("将/"):
		layout.saved=[]
		var n=key.substr(2)
		chosen=n
		if panel=="出征":
			if n in draft:draft.erase(n)
			elif n in c.pool and not sim.heroes[n].injury and draft.size()<3:draft.append(n)
			if draft:troops=mini(troops,mini(c.guard,draft_limit()))
		return
	if key.begins_with("队/"):
		leave_map()
		var uid=int(key.substr(2))
		if uid not in sim.armies or sim.armies[uid].side!=sim.player:return
		panel=""
		selected=[uid]
		squad_page=int(sim.my_units().find(sim.armies[uid])/3)
		focus=location(sim.armies[selected[0]])
		follow=true
		return
	match key:
		"战局":panel="战局"
		"前线":
			var a=sim.armies.get(selected.front()) if selected else null
			var origin=a.p if a else sim.home()
			var targets=sim.cities.keys().filter(func(k):return sim.cities[k].side!=sim.player and not sim.at_peace(sim.player,sim.cities[k].side))
			targets.sort_custom(func(i,j):return sim.point(origin).distance_to(sim.point(i))<sim.point(origin).distance_to(sim.point(j)))
			for k in targets:
				if sim.path(origin,k):
					panel=""
					leave_map()
					focus=sim.point(k)
					smooth=focus
					follow=false
					zoom=55.
					sim.msg("前线 · "+sim.cities[k].title+"    右键城名下令")
					return
			sim.msg("没有可达目标，请先处理周围敌军")
		"成都":chengdu()
		"郡府":
			hud.ranks.action(self,"全国城池")
			hud.ranks.faction=sim.player
		"定位本城":
			panel=""
			turns.focus_at(self,c.p)
		"全境择优":
			for town in sim.cities.values():
				if town.side==sim.player:town.gov=sim.economy.best_officer(sim,town)
			sim.msg("已为各城选择政治最高的健康驻将")
		"军务":turns.open_agenda(self)
		"自动定位":turns.auto_focus=not turns.auto_focus
		"结束回合":turns.start(self)
		"连行":turns.start(self,true)
		"快进":turns.fast=not turns.fast
		"本轮停":turns.until_day=sim.state.day+1
		"待命队":turns.next(self)
		"回看":turns.review(self)
		"告急":
			var targets=turns.threats(sim)
			if targets:turns.focus_at(self,targets[(targets.find(sim.nearest(focus))+1)%targets.size()])
		"关闭":panel=""
		"重开","帮助","军报","武将","设施","城池","编制":panel=key
		"重新出征":
			before_map={}
			era_pick=""
			sim.reset()
			selected=[0]
			panel="选国"
			hidden=false
			follow=false
			turns=Turns.new()
		"切图":
			if not before_map:toggle_map()
			hud.national=not hud.national
			hud.seals={}
			labels={}
		"全图":toggle_map()
		"本营":leave_map();panel="";focus=sim.point(sim.home());zoom=52;pitch=.84;yaw=0.0;follow=false
		"档案":archives.open(self)
		"保存":sim.msg("已保存当前战役" if save_campaign(sim.save_path) else "无法写入存档")
		"读取":
			if not restore_campaign(sim.save_path):sim.msg("没有可用存档")
		"驻扎","停止","入城":
			for k in selected.duplicate():
				if not k in sim.armies:continue
				var a=sim.armies[k]
				if a.retreat or a.port>=0:continue
				if key=="入城":
					var dest=-1
					var towns=sim.cities.values().filter(func(town):return town.side==sim.player)
					towns.sort_custom(func(x,y):return sim.point(x.p).distance_to(a.pos)<sim.point(y.p).distance_to(a.pos))
					for town in towns:
						if a.p==town.p or sim.path(a.p,town.p):
							dest=town.p
							break
					if dest>=0:sim.command(a,dest,false,"入城")
					else:sim.msg("没有可达的己方城市")
				else:
					sim.stop(a)
					if key=="驻扎" and not sim.stationed(a):a.camp=true;a.mode="扎营"
		"造船","启航":
			if sim.port_action(c,key,selected,sim.destinations(c.p)[berth]) and key=="启航":
				leave_map()
				panel=""
				follow=true
		"换港":berth=(berth+1)%sim.destinations(c.p).size()
		"任命":
			if c.side==sim.player and chosen in c.pool and not sim.heroes[chosen].injury:c.gov=chosen;sim.msg(chosen+"出任太守")
			else:sim.msg("请先点击一名城内武将")
		"减兵":troops=maxi(100,troops-100)
		"加兵":troops=mini(draft_limit(),mini(c.guard,troops+100))
		"全军":troops=mini(draft_limit(),c.guard)
		"兵种":unit_type=(unit_type+1)%kinds.size()
		"确认出征":
			var pick_mix=layout.saved if layout.saved and sim.corps.total(layout.saved)==troops else []
			var uid=sim.dispatch(c,draft,troops,kinds[unit_type],pick_mix)
			if uid>=0:
				leave_map()
				selected=[uid]
				squad_page=int(sim.my_units().find(sim.armies[uid])/3)
				focus=location(sim.armies[uid])
				panel=""
				follow=false
		"利用":
			var a=sim.armies.get(selected.front()) if selected else null
			if a==null or a.p!=selected_build:sim.msg("请先派队伍到此处");return
			var type=sim.state.buildings[a.p]
			if sim.state.get("used"+str(a.p),-1)==sim.state.day:sim.msg("今日已使用");return
			match type:
				"农田":a.grain+=300
				"市集","矿场":sim.economy.deposit(sim.economy.nearest(sim,a.p),240,0)
				"兵营":sim.msg("请入城调配兵力");return
				"营寨":a.morale=100
				"烽火台":
					for unit in sim.armies.values():
						if unit.side!=sim.player:sim.msg("%s部在 %d 列 %d 行，兵力 %d"%[unit.names[0],unit.p%sim.w+1,int(unit.p/sim.w)+1,unit.men])
					panel="军报"
					return
				_:return
			sim.state["used"+str(a.p)]=sim.state.day
			sim.msg(type+"已完成补给")
		_:
			if c:sim.manage(c,key)
func _process(dt):
	if tests:return
	if rts:
		rts.advance(dt,edge_direction(rts.pointer,Vector2(1440,810)) if pointer_ready and get_window().has_focus() else Vector2.ZERO)
		hud.queue_redraw()
		return
	t+=dt
	sim.timer=maxf(0,sim.timer-dt)
	if demo>=0:
		demo_clock+=dt
		if preview or demo_clock>=.10:
			demo_clock=0
			replay()
	if not panel and not turns.active and not sim.event and not sim.state.ends and sim.alliance.pending(sim):diplomacy.open(self)
	if not options and panel=="" and not sim.event and not sim.state.ends and not layout.mode:
		if demo<0:turns.advance(self,dt)
		if not hud.menu.opened and not turns.active and not before_map and not middle and demo<0 and drag==null:
			var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			var edge=Vector2.ZERO
			if pointer_ready and get_window().has_focus():
				edge=edge_direction(Vector2(DisplayServer.mouse_get_position()-get_window().position),Vector2(get_window().size))
			pan_camera(dt,v,edge)
			yaw+=(int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)))*dt*1.72
			pitch=clampf(pitch+(int(Input.is_key_pressed(KEY_W))-int(Input.is_key_pressed(KEY_D)))*dt,.34,1.5)
	camera(.1 if demo>=0 else dt)
	world.update(t,cam.position)
	hud.queue_redraw()
func replay():
	var f=demo
	t=f*.1
	if f==0:
		begin("wu")
		sim.timer=0
	if f==3:
		open_city(sim.home())
		action("出征")
	if f==7:action("将/孙权")
	if f==11:action("将/陆抗")
	if f==14:action("将/孙尚香")
	if f==17:action("全军")
	if f==21:action("将/陆抗")
	if f==24:action("将/张昭")
	if f==27:action("确认出征")
	if f>=32:
		demo=-1
		return
	demo+=1
func record():
	if demo<=0:return
	var img=get_viewport().get_texture().get_image()
	print("M26FRAME|",demo,"|",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.9)))

func selftest():
	await preload("res://game/realm_test.gd").new().run(self)
	get_tree().quit()

func save_campaign(path):
	sim.state.report_day=turns.report_day
	sim.state.auto_focus=turns.auto_focus
	sim.state.last_reports=turns.reports.duplicate(true)
	return sim.save_game(path)

func restore_campaign(path):
	hud.menu.reset()
	if not sim.load_game(path):return false
	era_pick=""
	hud.ranks.faction=""
	turns=Turns.new()
	turns.report_day=sim.state.get("report_day",-1)
	turns.auto_focus=sim.state.get("auto_focus",true)
	turns.reports=sim.state.get("last_reports",[]).duplicate(true)
	leave_map()
	follow=false
	panel=""
	selected=[]
	for a in sim.armies.values():
		if a.side==sim.player:
			selected=[a.id]
			break
	focus=sim.point(sim.home())
	smooth=focus
	hidden=false
	yaw=0.
	zoom=54
	sim.msg("已恢复战役")
	hud.sorts.clear()
	labels={}
	squad_page=0
	draft=[]
	layout.saved=[]
	city_id=sim.home()
	return true
