extends SceneTree
const Relief=preload("res://game/hex/relief.gd")
const Country=preload("res://game/hex/country.gd")
const Board=preload("res://game/hex/board.gd")
var failures=0
var n=0
func check(ok,label):
	n+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():
	var sim=load("res://game/strategy/campaign.gd").new()
	sim.reset("wei","228")
	for kind in 4:
		var prev=[]
		for key in [84,231,84]:
			var req=sim.encounter.build(sim,1)
			req.ground=kind
			req.ground_seed=key
			req.waterway=true
			var b=Board.new(req)
			var t=Country.new()
			t.layout=b.land
			var rules=b.land.duplicate()
			var field=Relief.new()
			field.prepare(t.layout,key)
			field.roads(t)
			for k in 3:
				for x in range(-6,7):
					check(field.trail(x,k)==(k-1)*30.,"crossing")
			for p in t.layout:
				var q=t.flat(p)
				var h=field.elevation(q.x,q.y,100.)
				check(is_finite(h) and h>=0. and h<5.,"height")
			if prev.size():
				check((prev[0]==field.lanes)==(key==84),"deterministic")
			check(b.land==rules,"simulation unchanged")
			prev.append(field.lanes)
	print("TERRAIN ",n," failures=",failures)
	quit(int(failures>0))
