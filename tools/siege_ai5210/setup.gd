extends SceneTree
const Board=preload("res://game/hex/board.gd")
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.difficulty=1
	seed(5210)
	g.battles.open(g,"hex",3)
	var ui=g.rts
	var samples=[]
	for i in [2,3]:
		var req=ui.samples[i].duplicate(true)
		req.practice=false
		req.ticket=5210
		req.hex_romance=0
		samples.append(req)
		print(req.names," ",req.city_level," ",req.governor," ",req.gate_hp)
	for c in g.sim.cities.values():
		if c.type=="city":print("CITY ",c.get("name","")," ",c.p," ",c.level," ",c.wall," ",g.sim.terrain_at(c.p))
	var out=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	out.store_var(samples)
	out.close()
	g.queue_free()
	await process_frame
	quit()
