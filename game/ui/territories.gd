extends RefCounted

# A cartographic catchment only. Never change AStar, the save or campaign RNG.
const REACH=4
const ROAD_REACH=7
var owner={}
var distance={}
var districts={}
var painted={}
var cached=[]
var meshes={}
var outlines={}
var margin
var borders=PackedVector2Array()

func build(s):
	if districts:return
	var queue=s.cities.keys()
	queue.sort()
	for p in queue:
		owner[p]=p
		distance[p]=0
		districts[p]=[p]
	# A faint slate wash distinguishes the forbidden western rim from
	# unclaimed but walkable land, including under the political overlay.
	var vertices=PackedVector2Array()
	var indices=PackedInt32Array()
	for p in s.frontier:
		var origin=Vector2(9+s.point(p).x,7+14.8*int(p/s.w))
		append_tile(vertices,indices,origin)
		# Odd rows at the western edge start half a hex farther right.
		if p%s.w==0 and int(p/s.w)%2:append_tile(vertices,indices,origin-Vector2(18,0))
	if not vertices.is_empty():margin=make_mesh(vertices,indices)
	var roads={}
	for path in s.map.roads:
		for xy in path:roads[s.idx(xy)]=true
	# A multi-source flood over land neighbours only. Ferry and sea edges
	# cannot project claims to the opposite shore. Long roads stay connected.
	var head=0
	while head<queue.size():
		var p=queue[head]
		head+=1
		var steps=distance[p]+1
		for n in s.links[p]:
			if owner.has(n) or not s.graph.has_point(n) or not s.legal(n):continue
			if steps>REACH and (steps>ROAD_REACH or not roads.has(n)):continue
			owner[n]=owner[p]
			distance[n]=steps
			districts[owner[n]].append(n)
			queue.append(n)

# Hexes in the 1440 x 740 chart projection. Three vertices meet at a
# corner. Only draw outlines at the edges of a faction, never within it.
const VERTS=[Vector2(0,-2),Vector2(9,-1),Vector2(9,1),Vector2(0,2),Vector2(-9,1),Vector2(-9,-1)]
func refresh(h):
	var s=h.s
	build(s)
	var key=[s.sight.enabled,s.sight.revision]
	for p in districts:key.append(s.cities[p].side if s.sight.seen(p) else "")
	if key==cached:return
	cached=key
	painted.clear()
	meshes.clear()
	outlines.clear()
	borders.clear()
	var groups={}
	for site in districts:
		if not s.sight.seen(site):continue
		var side=s.cities[site].side
		if not groups.has(side):
			groups[side]=[]
			outlines[side]=PackedVector2Array()
		for p in districts[site]:
			if not s.sight.seen(p):continue
			painted[p]=side
			groups[side].append(p)
	for side in groups:
		var vertices=PackedVector2Array()
		var indices=PackedInt32Array()
		var edges=PackedVector2Array()
		for p in groups[side]:
			var x=p%s.w
			var y=int(p/s.w)
			var d=y%2
			var neighbors=[Vector2i(d,-1),Vector2i(1,0),Vector2i(d,1),Vector2i(d-1,1),Vector2i(-1,0),Vector2i(d-1,-1)]
			var origin=h.chart(s.point(p))
			var base=vertices.size()
			var near=[]
			for v in neighbors:
				var n=p+v.x+s.w*v.y
				near.append(painted.get(n,"") if x+v.x>=0 and x+v.x<s.w else "")
			for j in 6:
				var pt=origin+VERTS[j]*Vector2(1,14.8/3.)
				# Round exposed tips inward without painting a blocked cell.
				if near[j]=="" and near[j-1]=="":pt=pt.lerp(origin,.18)
				vertices.append(pt.clamp(Vector2.ZERO,h.atlas.size))
			for j in range(1,5):
				indices.append_array(PackedInt32Array([base,base+j,base+j+1]))
			for j in 6:
				if near[j]==side:continue
				var a=vertices[base+j]
				var b=vertices[base+(j+1)%6]
				edges.append(a)
				edges.append(b)
				if near[j]!="" and side<near[j]:
					borders.append(a)
					borders.append(b)
		if vertices.is_empty():continue
		meshes[side]=make_mesh(vertices,indices)
		outlines[side]=edges

func append_tile(vertices,indices,origin):
	var base=vertices.size()
	for v in VERTS:vertices.append((origin+v*Vector2(1,14.8/3.)).clamp(Vector2.ZERO,Vector2(1440,740)))
	for j in range(1,5):indices.append_array(PackedInt32Array([base,base+j,base+j+1]))

func make_mesh(vertices,indices):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func draw(h,area,colors,hover="",national=false):
	refresh(h)
	h.draw_set_transform(area.position,0.,area.size/h.atlas.size)
	if margin:h.draw_mesh(margin,null,Transform2D.IDENTITY,Color("26384446"))
	for side in meshes:
		var strength=.19 if national else .65 if hover==side else .49 if not hover else .095
		var ink=colors[side].lerp(Color("966633"),.08)
		h.draw_mesh(meshes[side],null,Transform2D.IDENTITY,Color(ink,strength))
		var line=Color(ink.darkened(.49),.46 if not hover or hover==side else .16)
		h.draw_multiline(outlines[side],line,1.3 if national else 1.8,true)
	if not borders.is_empty():
		h.draw_multiline(borders,Color("624a32ab"),1.4 if national else 2.8,true)
		h.draw_multiline(borders,Color("fff1c5de"),.65 if national else 1.3,true)
	if hover in meshes:h.draw_multiline(outlines[hover],Color("fff4bf"),3.1,true)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
