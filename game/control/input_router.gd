extends RefCounted
const Profile=preload("res://game/shared/profile.gd")

func slide_troops(g, x):
	if g.panel=="驻城调配":
		var bounds=g.transfer.bounds(g.sim,g.draft,true)
		var cap=g.sim.capacity(g.draft)
		var wanted=roundi(clampf((x-558.)/535.,0.,1.)*cap)
		g.transfer.soldiers=clampi(wanted,bounds[0],maxi(bounds[0],mini(bounds[1],cap)))
	elif g.panel=="出征":
		var cap=g.draft_limit()
		var limit=mini(cap,g.sim.cities[g.city_id].guard)
		g.troops=clampi(roundi(clampf((x-189.)/180.,0.,1.)*cap),0,limit)

func handle_slider(g, e):
	if g.slider_panel!=g.panel:g.slider_panel=""
	if e is InputEventKey and e.pressed:g.slider_panel=""
	if not e is InputEventMouse:return false
	if g.slider_panel:
		if e is InputEventMouseMotion:g.slide_troops(e.position.x)
		elif e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			g.slide_troops(e.position.x)
			g.slider_panel=""
		return true
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT or not e.pressed:return false
	if g.panel not in ["出征","驻城调配"] or g.sim.event or not g.draft:return false
	var area=Rect2(547,496,557,30) if g.panel=="驻城调配" else Rect2(179,464,200,23)
	if not area.has_point(e.position):return false
	g.slider_panel=g.panel
	g.slide_troops(e.position.x)
	return true

func _input(g, e):
	if g.demo>=0:return
	if e is InputEventMouse:g.mouse=e.position
	if e is InputEventMouseMotion:g.pointer_ready=true
	if g.dialogs.handle_input(g,e):return
	if g.rts:g.rts.input(e,g.hud.buttons);return
	if g.layout.mode:g.layout.input(g,e);return
	if g.options:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_F11,KEY_ENTER]:g.action("色/完成")
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in g.hud.buttons:
				if btn[1].begins_with("色/") and btn[0].has_point(g.mouse):
					g.action(btn[1])
					break
		return
	if g.hud.menu.input(g,e):return
	if g.exchange.slide(g,e):return
	if g.handle_slider(e):return
	if g.turns.active and not g.sim.event:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_SPACE:g.turns.fast=not g.turns.fast
			if e.keycode==KEY_ESCAPE:g.turns.until_day=g.sim.state.day+1
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			for btn in g.hud.buttons:
				if btn[0].has_point(g.mouse) and btn[1] in ["快进","本轮停"]:g.action(btn[1]);return
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if Profile.lite and e.keycode in [KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11]:return
		if g.sim.event:
			if g.sim.event.has("defense_picker"):
				if e.keycode==KEY_ESCAPE:g.action("取消选将")
				if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:g.action("确认选将")
				return
			if e.keycode==KEY_ESCAPE and g.sim.war.can_cancel_sortie(g.sim):g.action("取消出击");return
			if e.keycode==KEY_ESCAPE and g.sim.event.has("escape"):g.action("取消突围");return
			if e.keycode==KEY_ESCAPE and g.sim.event.kind=="战报":g.action("返回地图")
			return
		if g.panel=="选国" and g.era_pick and not Profile.lite and g.hud.lords.navigate(g,e.keycode):return
		if g.panel=="选国" and not g.era_pick and not Profile.lite:
			var scroll=g.hud.era_scroll
			if scroll.popup and e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT]:
				g.action("收卷")
				return
			if e.keycode in [KEY_LEFT,KEY_RIGHT]:
				g.action("画卷/"+str(posmod(scroll.selected+(1 if e.keycode==KEY_RIGHT else -1),3)))
				return
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				g.action("出卷")
				return
			if scroll.popup and (e.keycode in [KEY_F3,KEY_F5,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11] or e.keycode in [KEY_1,KEY_2,KEY_3]):g.action("收卷")
		if e.keycode==KEY_F11 and g.panel in ["选国","","帮助"] and not g.sim.state.ends:
			g.action("配色")
			return
		if not Profile.lite and e.keycode==KEY_F10 and g.panel in ["选国","","帮助","菜单设置"] and not g.sim.state.ends:
			g.styles.cycle()
			return
		if g.panel=="外交" and g.sim.alliance.pending(g.sim):return
		if g.panel=="战役档案":
			if e.keycode==KEY_ESCAPE:g.archives.cancel(g)
			return
		if g.panel=="选国":
			match e.keycode:
				KEY_F3:g.battles.open(g,"hex",1)
				KEY_F5:g.open_field(4)
				KEY_F6:g.open_field(3)
				KEY_F7:g.open_field(2)
				KEY_F8:g.open_field(true)
				KEY_ESCAPE:g.action("重选时代")
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:g.choose_opening(e.keycode-KEY_1)
				KEY_F9:g.action("读取")
			return
		if g.panel=="人物":
			match e.keycode:
				KEY_ESCAPE,KEY_O:g.action("人物返回")
				KEY_LEFT:g.action("上个人物")
				KEY_RIGHT:g.action("下个人物")
			return
		if e.keycode==KEY_ESCAPE:
			if g.panel=="成长" and g.hud.person.in_growth:g.action("返回人物")
			elif g.panel in ["队间互调","物资运输","城市建设","征召武将","遣散确认"]:g.action("关闭")
			elif g.panel=="处置俘将" and g.execution:g.execution=""
			elif g.panel=="解散确认":g.action("取消解散")
			elif g.panel=="驻城调配":g.transfer.leave(g)
			elif g.panel!="":g.panel=""
			elif g.before_map:g.leave_map()
			elif g.hidden:g.hidden=false
			elif g.carts.active(g):g.carts.selected=null
			else:g.selected=[]
			return
		if g.panel=="城池" and e.keycode==KEY_Z:g.action("部队列表");return
		if g.panel=="敌情" and e.keycode==KEY_I:g.turns.open_agenda(g,3);return
		if g.panel=="军务" and e.keycode==KEY_K:g.turns.open_scout(g);return
		if g.panel!="" or g.sim.event:return
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER:g.turns.start(g,e.shift_pressed)
			KEY_SPACE:g.turns.next(g)
			KEY_J:g.turns.review(g)
			KEY_L:g.turns.open_agenda(g)
			KEY_K:g.turns.open_scout(g)
			KEY_I:g.turns.open_agenda(g,3)
			KEY_V:
				g.hud.show_range=not g.hud.show_range
				g.wash.muted=[]
			KEY_X:g.action("前线")
			KEY_F1:g.panel="帮助"
			KEY_F5:g.action("保存")
			KEY_F9:g.action("读取")
			KEY_H:g.leave_map();g.hidden=not g.hidden
			KEY_BACKSPACE:g.action("停止")
			KEY_O:g.action("人物")
			KEY_TAB:g.action("己方武将")
			KEY_F:g.leave_map();g.yaw=0.0;g.focus=g.sim.point(g.sim.by_id[g.sim.cfg.starts[g.sim.player].port]);g.zoom=52;g.follow=false
			KEY_N:g.leave_map();g.yaw=0.0
			KEY_G:g.action("切图")
			KEY_C:g.chengdu()
			KEY_Z:g.action("部队列表")
			KEY_P:g.action("全国武将")
			KEY_U:g.action("全国城池")
			KEY_T:g.panel="战局"
			KEY_Y:g.action("外交")
			KEY_B:g.action("郡府")
			KEY_HOME:g.leave_map();g.yaw=0.0;g.focus=g.sim.point(g.sim.home());g.zoom=52;g.follow=false
			KEY_M:g.action("全图")
			KEY_R:g.panel="重开"
	if e is InputEventMouseMotion and g.middle and not g.before_map and g.panel=="" and not g.sim.event:
		if e.shift_pressed and not Profile.lite:
			g.yaw-=e.relative.x*.006
			g.pitch=clampf(g.pitch+e.relative.y*.004,.34,1.5)
		else:g.slide(-e.relative*g.distance*.0012)
	if not e is InputEventMouseButton:return
	if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT and g.sim.war.can_cancel_sortie(g.sim):
		g.action("取消出击")
		return
	if e.button_index==MOUSE_BUTTON_MIDDLE:
		g.middle=e.pressed
		return
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and g.drag!=null:
			if g.panel=="" and not g.sim.event and not g.sim.state.ends:
				if g.drag.distance_to(g.mouse)>8:
					g.hud.menu.city=-1
					g.carts.selected=null
					g.wash.muted=[]
					var r=Rect2(g.drag,g.mouse-g.drag).abs()
					if not e.shift_pressed:g.selected=[]
					for a in g.sim.armies.values():
						if a.side==g.sim.player and not g.sim.stationed(a) and a.id not in g.selected and r.has_point(g.unit_xy(a)):g.selected.append(a.id)
				else:g.choose(g.mouse,e.shift_pressed)
			g.drag=null
		return
	if e.button_index==MOUSE_BUTTON_LEFT:
		for btn in g.hud.buttons:
			if btn[0].has_point(g.mouse):
				g.action(btn[1])
				if e.double_click and btn[1].begins_with("选像/") and g.panel=="武将":g.action("人物")
				if e.double_click and btn[1].begins_with("诸侯/"):g.action("起兵出征")
				if e.double_click and btn[1].begins_with("画卷/"):g.action("出卷")
				return
	if g.panel!="" or g.sim.event or g.sim.state.ends!="":return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		g.zoom_in(.83 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.21)
		return
	if not g.hidden and not g.before_map and g.hud.command_overlay(g.mouse):return
	if not g.hidden and not g.before_map and e.button_index==MOUSE_BUTTON_LEFT and g.mouse.distance_to(Vector2(1387,123))<30:
		g.yaw=0.0
		return
	if not g.hidden and not g.before_map and g.hud.mapbox.has_point(g.mouse):
		var pos=g.hud.unchart((g.mouse-g.hud.mapbox.position)/g.hud.mapbox.size*g.hud.atlas.size)
		if e.button_index==MOUSE_BUTTON_LEFT:g.leave_map();g.yaw=0.0;g.focus=pos;g.follow=false
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			g.orders.travel(g,g.sim.nearest(pos),e.shift_pressed)
		return
	if not g.hidden and not g.before_map and (g.mouse.y<64 or g.mouse.y>655 and not g.hud.open_ground(g.mouse)):return
	if g.before_map and not g.hidden and g.hud.atlas.has_point(g.mouse):
		if g.mouse.distance_to(Vector2(1364,78))<50 and e.button_index==MOUSE_BUTTON_LEFT:return
		var target=g.hud.map_pick(g.mouse)
		if e.button_index==MOUSE_BUTTON_LEFT:
			g.leave_map()
			g.follow=false
			g.focus=g.sim.point(target)
			g.yaw=0.0
			g.smooth=g.focus
			g.distance=g.zoom
			g.labels={}
			return
		if e.button_index==MOUSE_BUTTON_RIGHT:
			g.orders.travel(g,target,e.shift_pressed,"攻城" if g.sim.known_hostile(target) else "行军")
			return
	if g.before_map and e.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return
	match e.button_index:
		MOUSE_BUTTON_LEFT:
			if e.double_click:g.choose(g.mouse,false,true)
			else:g.drag=g.mouse
		MOUSE_BUTTON_RIGHT:g.order(g.mouse,e.shift_pressed,e.ctrl_pressed)

# Main map only. Keep the menu and combat action maps untouched.
func pan_input():
	var letters=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if letters==Vector2.ZERO:return Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var arrows=Vector2(Input.get_axis("ui_left","ui_right"),Input.get_axis("ui_up","ui_down"))
	return (arrows+letters).clamp(Vector2(-1,-1),Vector2.ONE).limit_length()

func continuous(g,dt):
	if not g.hud.menu.opened and not g.turns.active and not g.before_map and not g.middle and g.demo<0 and g.drag==null:
		var v=pan_input()
		var edge=Vector2.ZERO
		if not Profile.lite and g.pointer_ready and g.get_window().has_focus():
			edge=g.edge_direction(Vector2(DisplayServer.mouse_get_position()-g.get_window().position),Vector2(g.get_window().size))
		g.pan_camera(dt,v,edge)
		if Profile.lite:return
		g.yaw+=(int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)))*dt*1.72
		g.pitch=clampf(g.pitch+(int(Input.is_key_pressed(KEY_PAGEUP))-int(Input.is_key_pressed(KEY_PAGEDOWN)))*dt,.34,1.5)
