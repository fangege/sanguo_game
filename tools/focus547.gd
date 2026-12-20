extends SceneTree

func _initialize():
	call_deferred("run")

func has_key(h,key):
	return h.buttons.any(func(row):return row[1]==key)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	var s=g.sim
	for y in ["190","196","228"]:
		g.begin("wei" if y=="228" else "cao",y)
		var c=s.cities[s.home()]
		var e=s.economy
		var stock=s.corps.ZERO.duplicate()
		c.mix=stock
		c.guard=0
		c.pop=int(e.limits(c).pop*.6)
		g.open_city(c.p)
		g.hud.queue_redraw()
		await process_frame
		await process_frame
		assert(has_key(g.hud,"切换发展") and has_key(g.hud,"切换征兵"))
		for mode in ["发展","征兵"]:
			g.action("切换"+mode)
			var f=e.forecast(s,c)
			assert(c.focus==mode)
			var pop=c.pop
			var men=c.guard
			assert((f.men==0 and f.growth>0) if mode=="发展" else (f.men>0 and f.growth==0))
			var book=e.close_books(s)[c.p]
			e.collect(s,c,book)
			assert(c.pop==pop+f.growth and c.guard==men+f.men)
			book.stage=1
			assert(e.outlook(s,c,book).men==0 and e.outlook(s,c,book).growth==0)
		var path="user://focus547.test"
		assert(s.save_game(path) and s.load_game(path))
		assert(s.cities[s.home()].focus=="征兵")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.panel=""
	var a=s.armies[0]
	var p=s.home()
	a.p=p
	a.station=p
	a.pos=s.point(p)
	a.grain=0
	g.selected=[a.id]
	var dest=s.links[p].filter(func(q):return s.legal(q) and s.path(p,q)).front()
	var grain=s.grain_base(a)
	s.economy.grain[s.player]=grain
	g.orders.travel(g,dest)
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	assert(g.panel=="出城粮草" and has_key(g.hud,"补足后出发"))
	g.action("关闭")
	assert(s.stationed(a) and not a.grain and s.economy.grain[s.player]==grain)
	g.orders.travel(g,dest)
	g.action("补足后出发")
	assert(a.path and a.grain==grain and not s.economy.grain[s.player])
	s.stop(a)
	g.orders.travel(g,dest)
	assert(a.path and not g.panel)
	s.stop(a)
	a.grain=0
	g.orders.travel(g,dest)
	g.action("补足后出发")
	assert(not a.path and g.panel=="出城粮草")
	g.action("仍然出发")
	assert(a.path and not a.grain and not g.panel)
	s.stop(a)
	s.economy.grain[s.player]=grain*2
	g.orders.travel(g,s.cells.size())
	g.action("补足后出发")
	assert(not a.grain and not a.path and s.economy.grain[s.player]==grain*2)
	var b=a.duplicate(true)
	b.id=777
	s.armies[b.id]=b
	g.selected.append(b.id)
	g.orders.travel(g,dest)
	assert(g.orders.pending.need==grain*2)
	g.action("补足后出发")
	assert(a.path and a.grain==grain)
	assert(b.grain==(grain if b.path else 0) and s.economy.grain[s.player]==grain-b.grain)
	s.stop(a)
	s.stop(b)
	a.grain=0
	b.grain=0
	s.economy.grain[s.player]=grain*2
	g.orders.travel(g,dest)
	b.block=dest
	g.action("补足后出发")
	assert(a.grain==grain and b.grain==0 and s.economy.grain[s.player]==grain)
	var port=s.cities.values().filter(func(t):return t.type=="port" and s.destinations(t.p)).front()
	port.side=s.player
	port.ships=1
	s.stop(a)
	a.p=port.p
	a.pos=s.point(port.p)
	a.grain=0
	a.station=port.p
	g.selected=[a.id]
	g.open_city(port.p)
	g.action("启航")
	assert(g.panel=="出城粮草" and port.ships==1)
	g.action("关闭")
	assert(g.panel=="城池" and s.stationed(a))
	g.action("启航")
	g.action("补足后出发")
	assert(a.voyage and port.ships==0 and a.grain==grain and not s.economy.grain[s.player])
	print("PASS focus547")
	quit()
