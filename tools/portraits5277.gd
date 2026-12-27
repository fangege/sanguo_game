extends SceneTree
# Run from the shipping executable. Exercise both draw paths, the opening
# portrait cards, cache eviction and the original roster.
var failures=0
var drawn=0
var batch=[]
var court
var jade
var hud
var tested={}
func check(ok,label):
	if not ok:
		failures+=1
		print("FAIL ",label)
func _initialize():go.call_deferred()
func paint():
	for i in batch.size():
		var person=batch[i]
		var p=Vector2(45+i%10*126,80+int(i/10)*112)
		hud.portrait(person,p.x,p.y,42)
		jade.face(hud,person,p+Vector2(72,20),22,Color.NAVY_BLUE)
		court.portrait(hud,person,Rect2(p+Vector2(0,49),Vector2(45,53)))
		tested[person]=true
		drawn+=1
	batch=[]
func go():
	var people=JSON.parse_string(FileAccess.get_file_as_string("res://data/gallery5230.json"))
	var art=load("res://game/portraits5277.gd")
	art.lookup("马腾")
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	hud=g.hud
	jade=load("res://game/hex/themes/jade.gd").new()
	court=load("res://game/ui/lords.gd").new()
	var checksums={}
	var slots={}
	check(people.size()==400 and hud.portraits.size()==110 and art.index.size()==290,"counts")
	for person in people:
		if hud.portraits.has(person):
			check(not art.index.has(person),person)
			continue
		var row=art.lookup(person)
		if row.is_empty():
			check(false,person)
			continue
		check(row.model==people[person][0],person)
		var path=art.path_for(row)
		var digest=FileAccess.get_sha256(path)
		check(digest!="" and not checksums.has(digest) and not slots.has(path),person)
		slots[path]=person
		checksums[digest]=person
		var t=art.texture(person)
		check(t and t.get_width()==t.get_height() and t.get_width()>=230 and art.texture(person)==t,person)
	check(art.recent.size()==art.LIMIT and not art.texture("未录入"),"cache")
	check(art.lookup("张鲁").slot==290 and art.lookup("马腾").slot==289,"approved pair")
	print("PASS roster audit ",checksums.size()," new / ",hud.portraits.size()," classic / ",art.recent.size()," cached, failures=",failures)
	hud.draw.connect(paint)
	var controls=load("res://game/controls_test.gd").new()
	for setup in [["ma","190"],["cao","196"],["shu","228"]]:
		g.begin(setup[0],setup[1])
		await controls.draw(g)
		g.panel="武将"
		g.hero=g.sim.cities[g.sim.home()].gov
		await controls.draw(g)
		print("OPEN ",setup," lord=",g.hero)
		g.panel=""
		await controls.draw(g)
	for i in range(0,400,40):
		batch=people.keys().slice(i,i+40)
		await controls.draw(g)
		check(batch.is_empty(),"HUD redraw")
	check(drawn==400 and tested.size()==400,"400 portraits")
	print("Draw pass ",drawn," square, round and court calls, failures=",failures)
	hud.draw.disconnect(paint)
	g.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
