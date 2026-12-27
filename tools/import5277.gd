extends SceneTree
# Usage: godot --headless --path . --script tools/import5277.gd -- /path/to/atlas
# Sheets 01-18 contain 4x4 independent sprites. 19 and 20 are approved singletons.
func _initialize():
	var source=OS.get_cmdline_user_args()[0]
	var people=JSON.parse_string(FileAccess.get_file_as_string("res://data/portraits5277.json"))
	var slots={}
	for person in people:
		slots[int(people[person].slot)]=person
	for page in range(1,21):
		var path=source.path_join("%02d.png"%page)
		var img=Image.load_from_file(path)
		if not img or img.get_width()!=img.get_height():
			printerr("Invalid sheet ",path)
			quit(1)
			return
		var grid=4 if page<19 else 1
		var side=float(img.get_width())/grid
		var edges=[]
		for axis in 2:
			var bounds=[0]
			for line in range(1,grid):
				var center=roundi(line*side)
				var peak=-1.
				var at=center
				for d in range(center-32,center+33):
					var sum=0.
					for t in range(0,img.get_width(),2):
						var a=img.get_pixel(d,t) if axis==0 else img.get_pixel(t,d)
						var b=img.get_pixel(d-1,t) if axis==0 else img.get_pixel(t,d-1)
						sum+=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
					if sum>peak:
						at=d
						peak=sum
				bounds.append(at)
			bounds.append(img.get_width())
			edges.append(bounds)
		print("Sheet ",page," ",edges)
		for j in grid*grid:
			var slot=(page-1)*16+j+1 if grid==4 else 270+page
			var x=j%grid
			var y=int(j/grid)
			var rect=Rect2i(edges[0][x],edges[1][y],edges[0][x+1]-edges[0][x],edges[1][y+1]-edges[1][y])
			var pixels=mini(rect.size.x,rect.size.y)-(10 if grid>1 else 0)
			var sprite=img.get_region(Rect2i(rect.get_center()-Vector2i.ONE*int(pixels/2),Vector2i.ONE*pixels))
			var data=sprite.save_webp_to_buffer(true,.94)
			var dst=FileAccess.open("res://game/gallery/ink5277_%03d.bin"%slot,FileAccess.WRITE)
			if not slots.has(slot) or pixels<230 or data.size()<4000 or not dst or not dst.store_buffer(data):
				printerr("Bad portrait ",slot)
				quit(1)
				return
			dst.close()
	quit()
