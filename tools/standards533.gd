extends SceneTree
const Insignia=preload("res://game/shared/insignia.gd")
func _initialize():
	call_deferred("run")
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var w=g.world
	var s=g.sim
	var c=s.cities.values()[0]
	var old=c.duplicate(true)
	for theme in ["classic","hero"]:
		for split in [false,true]:
			Insignia.preset(split)
			g.styles.apply(theme,false)
			w.refresh_display()
			g.smooth=s.point(c.p)
			g.distance=55.
			var sizes={}
			var far={}
			for level in [1,2,3,4,5,3,1]:
				c.level=level
				w.stream()
				var pair=w.local_lod[c.id]
				assert(pair[0].get_meta("tier")==level)
				var banner=pair[0].get_node("Standard")
				assert(banner.billboard==BaseMaterial3D.BILLBOARD_ENABLED)
				assert(banner.position.y>pair[1].mesh.get_aabb().end.y-.35)
				sizes[pair[1].mesh.surface_get_array_len(0)]=level
				far[pair[2].mesh.surface_get_array_len(0)]=level
			assert(sizes.size()==5 and far.size()==5)
			var fields=[]
			for side in ["shu","wu","wei","liao","nan"]:
				c.side=side
				w.stream()
				var pair=w.local_lod[c.id]
				assert(pair[0].get_meta("owner")==side)
				var banner=pair[0].get_node("Standard")
				var img=banner.texture.get_image()
				var color=img.get_pixel(64,35)
				assert(color.to_html(false) not in fields)
				fields.append(color.to_html(false))
				assert(img.get_pixel(32,88).to_html(false)==Insignia.color(side,s.player).to_html(false))
				assert((img.get_pixel(50,42)==Color.WHITE)==(side=="wei"))
				assert(img.get_size()==Vector2i(112,112))
			print(theme," split=",split," geometry=",sizes," far=",far," fields=",fields)
	c.level=old.level
	c.side=old.side
	print("PASS standards533")
	quit()
