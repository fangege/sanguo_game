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
	for theme in ["classic","hero"]:
		for still in [false,true]:
			Insignia.economy=still
			g.styles.apply(theme,false)
			w.refresh_display()
			var seen={}
			for c in s.cities.values():
				if c.type in seen:continue
				g.smooth=s.point(c.p)
				w.stream()
				var b=w.local_lod[c.id][0].get_node("Standard")
				assert(b.is_processing()!=still)
				assert(b.frames.size()==(1 if still else 28))
				var img=b.texture.get_image()
				var pole=img.get_region(Rect2i(0,0,16,112)).get_data()
				var tail=img.get_region(Rect2i(84,0,28,76)).get_data()
				var changes=0
				for f in b.frames:
					var fimg=f.get_image()
					assert(fimg.get_region(Rect2i(0,0,16,112)).get_data()==pole)
					if fimg.get_region(Rect2i(84,0,28,76)).get_data()!=tail:changes+=1
				assert(changes==0 if still else changes>=24)
				var start=b.texture
				b._process(.33)
				assert((start==b.texture)==still)
				seen[c.type]=changes
			assert(seen.size()==3)
			print(theme," static=",still," changed tails ",seen)
	print("PASS cloth534")
	quit()
