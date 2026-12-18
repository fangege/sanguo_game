extends RefCounted

var fingers={}
var start=Vector2.ZERO
var since=0
var moved=false
var multiple=false
var context=[]

func cancel():
	fingers.clear()
	context=[]

func state(g):
	return [g.panel,g.rts,g.options,g.layout.mode,g.hud.menu.opened,g.sim.event.get("kind",""),g.turns.active]

func handle(g,e):
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return true
	if e is InputEventScreenTouch:
		if e.canceled:
			cancel()
			return true
		if e.pressed:
			if fingers.is_empty():
				start=e.position
				since=Time.get_ticks_msec()
				moved=false
				multiple=false
				context=state(g)
			else:multiple=true
			fingers[e.index]=e.position
			g.pointer_ready=false
		elif fingers.erase(e.index) and not multiple and not moved and start.distance_to(e.position)<14 and context==state(g):
			var tap=InputEventMouseButton.new()
			tap.button_index=MOUSE_BUTTON_RIGHT if Time.get_ticks_msec()-since>=480 else MOUSE_BUTTON_LEFT
			tap.position=e.position
			tap.pressed=true
			g.input_router._input(g,tap)
			tap.pressed=false
			g.input_router._input(g,tap)
		return true
	if not e is InputEventScreenDrag:return false
	if not fingers.has(e.index):return true
	var old=fingers[e.index]
	fingers[e.index]=e.position
	if context!=state(g) or g.rts or g.panel or g.options or g.sim.event or g.turns.active or g.layout.mode or g.hud.menu.opened or g.sim.state.ends:
		moved=moved or start.distance_to(e.position)>=14
		return true
	if fingers.size()==2:
		var other=fingers.values()[1 if fingers.keys()[0]==e.index else 0]
		var span=other.distance_to(e.position)
		if span>12 and other.distance_to(old)>12:g.zoom_in(other.distance_to(old)/span)
	elif not multiple and not g.before_map:
		moved=moved or start.distance_to(e.position)>=14
		if moved:g.slide((old-e.position)*g.distance*.0012)
	return true
