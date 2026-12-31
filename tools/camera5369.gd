extends SceneTree

var count=0
var failed=0
var g
var controls
const OLD="user://camera5368.sav"

func check(ok,note):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",note)

func _initialize():run.call_deferred()

func key_event(code,down):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func move(keys):
	g.focus=Vector2(170,120)
	var p=g.focus
	for k in keys:key_event(k,true)
	g.input_router.continuous(g,.05)
	for k in keys:key_event(k,false)
	return g.focus-p

func view():
	return [g.focus,g.smooth,g.zoom,g.distance,g.pitch,g.yaw,g.cam.transform]

func position():
	g.focus=Vector2(181,113)
	g.smooth=g.focus
	g.distance=73.
	g.zoom=73.
	g.pitch=1.02
	g.yaw=-.73
	g.follow=false
	g.camera(.2)

func advance(repeat_days=false):
	var s=g.sim
	var t=g.turns
	position()
	var original=view()
	var chosen=g.selected.duplicate()
	g.follow=true
	if repeat_days:g.action("连行")
	else:controls.key(g,KEY_ENTER)
	check(t.active and not g.follow,"enter")
	var stable=true
	for i in 200:
		if not t.active or s.event:break
		t.advance(g,.2)
		g.camera(.2)
		if view()!=original:stable=false
	check(stable and g.selected==chosen and not g.follow,"stay on map through settlement")
	check(not t.active and s.state.day==(5 if repeat_days else 1),"turn count "+str(s.state.day))

func run():
	if OS.get_cmdline_user_args().has("write"):
		var campaign=load("res://game/strategy/campaign.gd").new()
		campaign.reset("cao","190")
		campaign.state.auto_focus=true
		check(campaign.save_game(OLD),"legacy save")
		print("OLD ",count," checks ",failed," errors")
		quit(int(failed>0))
		return
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.set_process_input(false)
	controls=load("res://game/controls_test.gd").new()
	g.begin("cao","190")
	var s=g.sim
	check(not g.turns.auto_focus,"fresh game")
	check(g.restore_campaign(OLD) and not g.turns.auto_focus,"old save default on")
	g.action("自动定位")
	check(g.turns.auto_focus and g.save_campaign("user://manual.sav"),"opt in")
	check(g.restore_campaign("user://manual.sav") and g.turns.auto_focus,"opt in persisted")
	g.action("自动定位")
	check(not g.turns.auto_focus,"opt out")
	position()
	var a=s.armies[g.selected[0]]
	var p=s.links[a.p].filter(func(j):return j not in s.cities and s.legal(j) and not s.hostile(j))[0]
	check(s.travel([a.id],p),"move order")
	var original=a.path.duplicate()
	for k in [KEY_W,KEY_A,KEY_S,KEY_D]:controls.key(g,k)
	check(original and a.path==original and g.selected==[a.id],"letters leave army orders intact")
	for angle in [0.,1.24,-.81]:
		g.yaw=angle
		for pair in [[KEY_W,KEY_UP],[KEY_S,KEY_DOWN],[KEY_A,KEY_LEFT],[KEY_D,KEY_RIGHT]]:
			var shift=move([pair[0]])
			check(shift.length()>.1 and shift.is_equal_approx(move([pair[1]])),"same direction "+str(pair))
			check(shift.is_equal_approx(move(pair)),"no doubling")
		check(move([KEY_W,KEY_D]).is_equal_approx(move([KEY_UP,KEY_RIGHT])),"diagonal")
		check(move([KEY_LEFT,KEY_D]).is_zero_approx() and move([KEY_UP,KEY_S]).is_zero_approx(),"opposite")
		check(g.yaw==angle and g.pitch==1.02 and g.zoom==73.,"no angle change")
	check(not g.follow,"pan cancels tracking")
	controls.key(g,KEY_BACKSPACE)
	check(not a.path,"stop army")
	move([KEY_PAGEUP])
	check(g.pitch>1.02,"pitch up")
	move([KEY_PAGEDOWN])
	check(is_equal_approx(g.pitch,1.02),"pitch down")
	g.panel="军务"
	check(move([KEY_D]).is_zero_approx(),"modal")
	g.panel=""
	g.turns.active=true
	position()
	var prior=view()
	s.event={kind="宣战",p=s.home(),id=a.id}
	g.turns.interrupt(g)
	check(view()==prior,"interruption")
	s.event={}
	g.turns.active=false
	g.begin("cao","190")
	s.save_path="user://test5369"
	advance()
	var before=g.focus
	controls.key(g,KEY_SPACE)
	check(g.focus!=before,"manual next")
	g.begin("wu")
	g.selected=[0,1]
	g.action("驻扎")
	s.economy.rules.ai.active=false
	advance(true)
	s.economy.rules.ai.active=true
	g.begin("wei","228")
	position()
	var town=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	a=s.armies[0]
	a.p=s.links[town.p].filter(func(j):return s.war.land_edge(s,j,town.p) and j not in s.cities)[0]
	a.pos=s.point(a.p)
	town.guard=1200
	town.grain=50000
	s.corps.sync(town)
	s.war.start(s,a,town)
	a.elapsed=a.need
	a.siege_notice=true
	g.selected=[1]
	prior=view()
	check(g.turns.offer_siege(g) and g.panel=="围城就绪" and g.turns.siege_id==0,"siege notification")
	check(view()==prior and g.selected==[1],"no siege jump")
	g.action("继续围困")
	check(not g.panel and not a.has("siege_notice") and g.selected==[1] and view()==prior,"continue siege")
	if OS.get_cmdline_user_args().has("ui"):await load("res://game/menu_test.gd").new().check(g)
	print("CAMERA ",count," checks ",failed," errors")
	quit(int(failed>0))
