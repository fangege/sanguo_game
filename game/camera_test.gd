extends "res://game/controls_test.gd"
func check(g):
	g.begin("shu")
	for dim in [Vector2(1280,720),Vector2(1920,1080),Vector2(1440,1080),Vector2(3440,1440)]:
		var mid=dim*.5
		assert(g.edge_direction(mid,dim)==Vector2.ZERO)
		assert(g.edge_direction(Vector2(-1,0),dim)==Vector2.ZERO)
		assert(g.edge_direction(Vector2(0,mid.y),dim)==Vector2.LEFT)
		assert(g.edge_direction(Vector2(mid.x,0),dim)==Vector2.UP)
		assert(g.edge_direction(Vector2(dim.x-1,mid.y),dim)==Vector2.RIGHT)
		assert(g.edge_direction(Vector2(mid.x,dim.y-1),dim)==Vector2.DOWN)
		assert(g.edge_direction(Vector2.ZERO,dim).is_equal_approx(Vector2(-1,-1).normalized()))
		assert(g.edge_direction(Vector2(8,mid.y),dim).length()<1.)
	var start=g.focus
	g.follow=true
	g.yaw=PI/2
	g.pan_camera(.05,Vector2.ZERO,Vector2.RIGHT)
	assert(not g.follow and g.focus.y<start.y)
	g.yaw=0.
	start=g.focus
	g.panel="帮助"
	g.pan_camera(.05,Vector2.ZERO,Vector2.DOWN)
	assert(g.focus==start)
	g.panel=""
	for i in 30:click(g,Vector2(10,10),MOUSE_BUTTON_WHEEL_DOWN)
	assert(g.zoom==290. and not g.before_map)
	await draw(g)
	var nodes=g.world.landmarks.get("cd",g.world.local_lod.get("cd"))
	assert(g.world.stream_radius>=4 and nodes!=null)
	assert(nodes[2].visible)
	key(g,KEY_M)
	g.pan_camera(.05,Vector2.ZERO,Vector2.DOWN)
	click(g,Vector2(400,400),MOUSE_BUTTON_WHEEL_UP)
	assert(not g.before_map and g.zoom==290. and g.focus==start)
	for i in 30:click(g,Vector2(600,400),MOUSE_BUTTON_WHEEL_UP)
	assert(g.zoom==12.)
	await draw(g)
	assert(g.world.stream_radius==2)
	g.begin("wei")
	print("PASS camera borders, corners, aspect ratios, rotation, modal lock, wheel, streaming, atlas return")
