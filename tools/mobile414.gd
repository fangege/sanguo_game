extends SceneTree

var g
func _initialize():
	call_deferred("run")

func frame():
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func touch(i,p,on):
	var e=InputEventScreenTouch.new()
	e.position=p
	e.index=i
	e.pressed=on
	g._input(e)

func drag(i,p):
	var e=InputEventScreenDrag.new()
	e.position=p
	e.index=i
	g._input(e)

func tap(key):
	await frame()
	for b in g.hud.buttons:
		if b[1]==key:
			var p=b[0].get_center()
			touch(0,p,true)
			touch(0,p,false)
			return
	push_error("Missing "+key+" "+g.panel+" "+str(g.hud.buttons))
	quit(1)

func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.mobile.enabled=true
	g.sim.save_path="user://mobile414.test"
	g.set_process(false)
	await tap("回合演武")
	for i in 4:
		await tap("演/"+str(i))
		assert(g.rts.model.spec.siege==(i>=2))
	await tap("演/0")
	var t=g.rts
	for i in 60:
		t.advance(3.,Vector2.ZERO)
		if t.ready() and t.model.queue[0]<14:break
		if t.ready():t.command("防御")
	assert(t.ready())
	var id=t.model.queue[0]
	var target=t.model.targets(id).front()
	await frame()
	var pt=t.point(target)
	touch(0,pt,true)
	touch(0,pt,false)
	assert(t.inspect==target and not t.timer)
	await tap("@攻击")
	assert(t.timer and t.model.last.target==target)
	g.battles.pause(t)
	await tap("暂停")
	assert(not t.paused)
	await tap("退出")
	await tap("起兵/1")
	await tap("起兵/0")
	assert(not g.panel)
	await frame()
	var p=Vector2(420,380)
	var selected=g.selected.duplicate()
	var z=g.zoom
	touch(0,p,true)
	touch(1,p+Vector2(90,0),true)
	drag(1,p+Vector2(150,0))
	touch(1,p,false)
	touch(0,p,false)
	assert(g.zoom<z and g.selected==selected)
	var focus=g.focus
	touch(0,p,true)
	drag(0,p+Vector2(100,0))
	touch(0,p,false)
	assert(g.focus!=focus and g.selected==selected)
	await tap("@菜单")
	await tap("档案")
	await tap("写档/5")
	if g.archives.pending:await tap("档案确认")
	assert(g.archives.slots[5].valid)
	await tap("读档/5")
	await tap("取消操作")
	await tap("关闭")
	await tap("@菜单")
	await tap("本营详情")
	await tap("招募")
	await tap("关闭")
	await tap("@详情")
	await frame()
	touch(0,p,true)
	touch(1,p+Vector2(90,0),true)
	drag(1,p+Vector2(180,0))
	touch(1,p,false)
	touch(0,p,false)
	assert(g.mobile.scale>1 and g.panel=="城池")
	g.action("关闭")
	await frame()
	g.open_city(g.sim.home())
	await tap("出征")
	var c=g.sim.cities[g.city_id]
	if c.pool:await tap("将/"+c.pool.front())
	await tap("城池")
	await tap("关闭")
	g.selected=[g.sim.my_units()[0].id]
	await tap("@行军")
	await frame()
	var a=g.sim.armies[g.selected[0]]
	var before=a.duplicate(true)
	g.mobile.plan={p=c.p,units=g.selected.duplicate(),target=-1,mode="入城"}
	await tap("@取消")
	assert(before==a and not g.mobile.aiming)
	await tap("结束回合")
	assert(g.turns.active)
	print("PASS mobile414")
	quit()
