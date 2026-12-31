extends Node3D
const Profile=preload("res://game/shared/profile.gd")
var mobile=preload("res://game/mobile/landscape.gd").new()
var dialogs=preload("res://game/ui/dialogs.gd").new()
var view_control=preload("res://game/control/camera.gd").new()
var selection_control=preload("res://game/control/selection.gd").new()
var orders=preload("res://game/control/orders.gd").new()
var input_router=preload("res://game/control/input_router.gd").new()
var commands=preload("res://game/ui/actions.gd").new()
var sim=preload("res://game/strategy/campaign.gd").new()
var world=preload("res://game/valley.gd").new()
var hud=preload("res://game/hud.gd").new()
var cam=Camera3D.new()
var focus=Vector2(140,26)
var smooth=focus
var MIN_ZOOM=22.0 if Profile.lite else 12.0
var MAX_ZOOM=110.0 if Profile.lite else 290.0
var pointer_ready=false
var zoom=61.0
var distance=61.0
var yaw=0.0
var pitch=.84
const Turns=preload("res://game/turns.gd")
var turns=Turns.new()
var t=0.0
var wash=preload("res://game/ui/district_wash.gd").new()
var selected=[0]
var builder=preload("res://game/ui/construction.gd").new()
var diplomacy=preload("res://game/diplomacy.gd").new()
var archives=preload("res://game/archives.gd").new()
var panel="选国"
var difficulty=1
var fog_choice=false
var romance_choice=0
var ai_mode=0
var ai_choices={}
var era_pick=""
var berth=0
var city_id=-1
var draft=[]
var carts=preload("res://game/control/freight_control.gd").new()
var exchange=preload("res://game/ui/exchange_panel.gd").new()
var freight_panel=preload("res://game/ui/freight_panel.gd").new()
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
	if Profile.lite:
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		mobile.enabled="--phone" in OS.get_cmdline_args()
		get_viewport().scaling_3d_scale=.68 if mobile.enabled else .8
		Engine.max_fps=30
		print("WebLite ",OS.is_userfs_persistent()," ",styles.themes.keys()," ",battles.factories.keys())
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
	if Profile.lite:world.hide()
	else:world.update(0,cam.position)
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
	return selection_control.location(self,a)
func choose_opening(index):
	if not era_pick:
		if index>=0 and index<sim.eras.YEARS.size():
			hud.era_scroll.selected=index
			era_pick=sim.eras.YEARS[index]
			hud.lords.enter(era_pick)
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
	sim.reset(side,year,false,fog_choice)
	sim.ai.configure(sim,ai_mode,ai_choices,Time.get_ticks_usec())
	sim.state.difficulty=difficulty
	sim.state.hex_romance=romance_choice
	squad_page=0
	selected=[0]
	wash.muted=selected.duplicate()
	panel=""
	turns=Turns.new()
	focus=sim.armies[0].pos
	smooth=focus
	zoom=54 if Profile.lite else 116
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
	view_control.camera(self,dt)
func screen(v):
	return view_control.screen(self,v)
func unit_xy(a):
	return selection_control.unit_xy(self,a)
func city_xy(c):
	return selection_control.city_xy(self,c)
func hit(pos):
	return selection_control.hit(self,pos)
func pick(pos,hover_only=false):
	return selection_control.pick(self,pos,hover_only)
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
	sim.sight.refresh(sim)
	if not sim.sight.seen(k):return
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
	if carts.click(self,pos,twice):return
	return selection_control.choose(self,pos,shift,twice)
func order(pos,shift=false,merge=false):
	return orders.order(self,pos,shift,merge)
func leave_map():
	return view_control.leave_map(self)
func toggle_map():
	return view_control.toggle_map(self)
func zoom_in(factor):
	return view_control.zoom_in(self,factor)
func slide(v):
	return view_control.slide(self,v)
func _notification(what):
	if what==NOTIFICATION_WM_MOUSE_EXIT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		pointer_ready=false
		if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			touch.cancel()
			battles.pause(rts)
			drag=null
			middle=false
			slider_panel=""

# Use client pixels so letterboxing and DPI scaling cannot move the trigger zone.
func edge_direction(pos:Vector2,size:Vector2)->Vector2:
	return view_control.edge_direction(self,pos,size)
func pan_camera(dt,keys,edge):
	view_control.pan_camera(self,dt,keys,edge)
func slide_troops(x):
	return input_router.slide_troops(self,x)
func handle_slider(e):
	return input_router.handle_slider(self,e)
var rts=null
var battles=preload("res://game/control/battles.gd").new()
func open_field(practice=false):
	return battles.open(self,"rts",practice)
func close_field(answer):
	battles.close(self,answer)
var touch=preload("res://game/control/touch.gd").new()
func _input(e):
	if (Profile.lite or mobile.enabled) and touch.handle(self,e):return
	if mobile.enabled and not rts and e is InputEventMouse:
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:mobile.tap(self,e.position,false)
		return
	input_router._input(self,e)
func draft_limit():
	return commands.draft_limit(self)
func decide_prisoner(key):
	return commands.decide_prisoner(self,key)
func action(key):
	if carts.action(self,key):
		hud.buttons=[]
		hud.queue_redraw()
		return
	commands.action(self,key)
func _process(dt):
	if tests:return
	if rts:
		wash.sync(self)
		battles.advance(self,dt)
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
		for uid in selected.duplicate():
			if uid not in sim.armies:selected.erase(uid)
		input_router.continuous(self,dt)
	if Profile.lite:
		world.visible=panel!="选国" and not (panel=="战役档案" and archives.origin=="选国")
		if not world.visible:
			hud.queue_redraw()
			return
	camera(.1 if demo>=0 else dt)
	world.update(t,cam.position)
	wash.sync(self)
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
	await load("res://game/realm_test.gd").new().run(self)
	get_tree().quit()

func save_campaign(path):
	sim.state.report_day=turns.report_day
	sim.state.erase("auto_focus")
	sim.state.turn_auto_focus=turns.auto_focus
	sim.state.last_reports=turns.reports.duplicate(true)
	return sim.save_game(path)

func restore_campaign(path):
	hud.menu.reset()
	if not sim.load_game(path):return false
	era_pick=""
	hud.ranks.faction=""
	turns=Turns.new()
	turns.report_day=sim.state.get("report_day",-1)
	# Existing saves carried a default-on flag even without player input.
	turns.auto_focus=sim.state.get("turn_auto_focus",false)==true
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
	zoom=54 if Profile.lite else 116
	wash.muted=selected.duplicate()
	sim.msg("已恢复战役")
	hud.sorts.clear()
	labels={}
	squad_page=0
	draft=[]
	layout.saved=[]
	city_id=sim.home()
	return true
