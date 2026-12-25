extends RefCounted
const Profile=preload("res://game/shared/profile.gd")
# Only the presentation layer owns scenes. Campaign simulations do not load these.
var factories={}
var themes
var active_mode=""
func _init():
	if not Profile.lite:register("rts",load("res://game/battle/command.gd"))
	if not Profile.lite:
		themes=load("res://game/hex/themes/catalog.gd").new("" if "--test" in OS.get_cmdline_user_args() else "user://hex_theme.cfg")
		register("hex",load("res://game/hex/ui.gd"))
	register("formation",preload("res://game/battle/formation_ui.gd"))

func register(id,factory):
	if id.is_empty() or id=="auto" or id in factories or not factory is Script or not factory.can_instantiate():return false
	for method in ["start","input","advance","draw"]:
		if not factory.has_script_method(method):return false
	if not factory.has_script_signal("completed"):return false
	factories[id]=factory
	return true

func open(g,id,practice=false):
	if g.rts or id not in factories:return false
	if practice:
		if g.panel!="选国":return false
	elif g.sim.event.get("kind")!="提示" or g.sim.event.own<=0 or g.sim.event.other<=0:return false
	var ui=factories[id].new()
	if not ui.get("field") is Node or not "trial" in ui or not "pointer" in ui:
		if ui.get("field") is Node:ui.field.free()
		return false
	var request=g.sim.encounter.build(g.sim,practice)
	# Practice follows the opening screen. Campaigns always use the saved setting.
	if id=="hex":
		request.hex_romance=g.romance_choice if practice else g.sim.state.get("hex_romance",0)
		if practice:request.difficulty=g.difficulty
	if practice and ui.has_method("add_sample"):
		for i in [1,2,3,4]:
			var sample=g.sim.encounter.build(g.sim,i)
			if id=="hex":
				sample.hex_romance=request.hex_romance
				sample.difficulty=request.difficulty
			if id=="hex" and i==2:
				# Offer an archer in reinforcement practice without changing the campaign.
				sample.names[0][1]="黄忠"
				sample.groups[0].names[1]="黄忠"
				sample.heroes.erase("张飞")
				sample.heroes["黄忠"]=g.sim.encounter.officer(g.sim,"黄忠",true)
				if typeof(practice)==TYPE_INT and practice==2:request=sample
			if id=="hex" and sample.siege:
				sample.city_level=4
				var side=1-int(sample.defending)
				var governor="刘备" if side==0 else "荀彧"
				sample.governor=governor
				sample.names[side].append(governor)
				sample.groups[side].names=sample.names[side].duplicate()
				sample.heroes[governor]=g.sim.encounter.officer(g.sim,governor,true)
				if typeof(practice)==TYPE_INT and practice==i:request=sample
			ui.add_sample(sample)
		if id=="hex":
			for names in [["周瑜","张角","华佗"],["徐庶","贾诩","诸葛亮"]]:
				var drill=ui.samples[0].duplicate(true)
				drill.drill=true
				drill.arena="计策演武"
				drill.names[0]=names
				drill.groups[0].names=names
				for n in names:drill.heroes[n]=g.sim.encounter.officer(g.sim,n,true)
				ui.add_sample(drill)
			var valley=ui.samples[0].duplicate(true)
			valley.merge({ "ground":2, "ground_seed":2504, "waterway":true, "southern":true },true)
			valley.arena="青溪谷 · 南方山地"
			ui.add_sample(valley)
	active_mode=id
	g.rts=ui
	g.styles.suspend(true)
	g.world.hide()
	g.add_child(ui.field)
	ui.completed.connect(g.close_field,CONNECT_ONE_SHOT)
	if id=="hex":ui.themes=themes
	ui.start(request,g.mouse)
	g.hud.buttons=[]
	g.hud.queue_redraw()
	return true

func close(g,answer):
	if not g.rts:return
	if not g.rts.trial and not g.sim.encounter.accept(g.sim,answer,active_mode):
		g.sim.encounter.cancel()
		g.sim.msg("战斗数据不一致，未结算，请重新进入战斗")
	g.cam.current=true
	g.world.show()
	g.rts.field.queue_free()
	g.rts=null
	active_mode=""
	g.styles.suspend(false)
	g.hud.buttons=[]
	g.drag=null
	g.middle=false
	g.hud.queue_redraw()

func advance(g,dt):
	var edge=g.edge_direction(g.rts.pointer,Vector2(1440,810)) if g.pointer_ready and g.get_window().has_focus() else Vector2.ZERO
	g.rts.advance(dt,edge)

func pause(ui):
	if not ui:return
	for key in ["paused","drag","pan"]:
		if key in ui:ui.set(key,true if key=="paused" else null)
