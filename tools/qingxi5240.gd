extends SceneTree
const Board=preload("res://game/hex/board.gd")
var checks=0
var failures=0
func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		push_error(str(msg))

func variant(ui):
	return ui.scene.stage.has_node("Qingxi0")
func _initialize():run.call_deferred()

func click(ui,p,button,buttons=[]):
	var e=InputEventMouseButton.new()
	e.position=p
	e.pressed=true
	e.button_index=button
	ui.input(e,buttons)

func hits(ui):
	for p in ui.b.land:
		ui.pointer=ui.point(p)
		check(ui.pick()==p,["hit",p,ui.pointer,ui.pick()])

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	seed(5240)
	g.begin("wu","228")
	g.panel="选国"
	g.battles.open(g,"hex",1)
	var ui=g.rts
	check(not variant(ui) and ui.samples.size()==7,"original sample")
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	var btn=g.hud.buttons.filter(func(r):return r[1]=="南方山地")
	check(btn.size()==1,"entry")
	if btn:click(ui,btn[0][0].get_center(),1,g.hud.buttons)
	else:ui.command("南方山地")
	var b=ui.b
	check(variant(ui) and b.land.size()==117,"valley")
	check(b.land.values().count("桥梁")==3 and b.land.values().count("浅河")==6,"fords")
	hits(ui)
	var control=b.spec.duplicate(true)
	control.erase("southern")
	var original=Board.new(control)
	check(b.land==original.land,"same logical grid")
	for id in b.units:
		var u=b.units[id]
		check(b.movement(u,{})==original.movement(original.units[id],{}),["movement",id])
		for p in b.land:
			if b.land[p]=="山峰":check(not b.movement(u,{}).has(p),"peak collision")
	ui.select(1)
	var before=ui.area.duplicate()
	for pack in ["ink","hero","jade"]:
		ui.command("战场换肤")
		check(ui.themes.current==pack and variant(ui)==(pack=="jade"),pack)
		check(ui.b==b and ui.selected==1 and before==ui.area,"preserve")
	ui.command("镜头")
	check(ui.scene.stage.cinematic,"V")
	ui.command("镜头")
	ui.command("网格")
	check(not ui.grid,"G")
	ui.select(-1)
	var start=b.units[1].p
	click(ui,ui.point(start),1)
	var dst=b.at(3,4)
	check(ui.selected==1 and dst in ui.area,"select")
	click(ui,ui.point(dst),2)
	check(b.units[1].p==dst,"order")
	for req in [ui.samples[2],ui.samples[3]]:
		var siege=req.duplicate(true)
		siege.southern=true
		siege.ground=2
		ui.start(siege,Vector2.ZERO)
		check(not variant(ui) and ui.b.urban(),"siege")
	for kind in [0,1,3]:
		var other=b.spec.duplicate(true)
		other.ground=kind
		ui.start(other,Vector2.ZERO)
		check(not variant(ui),"other terrain")
	ui.command("退出")
	var s=g.sim
	for south in [false,true]:
		g.begin("shu","228")
		var cells=range(s.cells.size()).filter(func(p):return s.legal(p) and p not in s.cities and s.terrain_at(p)==2 and (s.point(p).y>360.)==south)
		check(not cells.is_empty(),"real mountain")
		var pos=cells[0]
		var city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		var uid=s.spawn(pos,[city.pool.pop_front()],1600,"wei","普通步兵",2000)
		s.contact(s.armies[0],pos,uid)
		check(g.battles.open(g,"hex"),"campaign")
		ui=g.rts
		check(not ui.trial and ui.b.spec.southern==south and variant(ui)==south,"regional filter")
		check(ui.scene.stage.terrain.waterway==ui.b.land.values().has("浅河"),"channel flags")
		hits(ui)
		for j in 1600:
			if ui.b.winner>=0:break
			ui.b.brain.step(ui.b)
		check(ui.b.winner>=0,"autoplay")
		var answer=ui.b.result()
		check(not s.encounter.checked_result(s.encounter.pending,answer,"hex").is_empty(),"ticket")
		print("CAMPAIGN south=",south," p=",pos," turn=",ui.b.turn," reason=",ui.b.reason)
		ui.command("完成")
		check(s.event.kind=="战报" and g.rts==null,"settled")
	print("QINGXI5240 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
