extends "res://game/battle/warfield.gd"
const Scenery=preload("res://game/battle/skirmish.gd")
var spots={}
var model

func position_cam():
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=50.625
	cam.position=Vector3(0,65,48)
	cam.look_at(Vector3.ZERO)

func arrange(m):
	model=m
	var land=Scenery.new()
	land.siege=m.spec.siege
	land.factions=m.spec.factions
	land.barrier=.01
	land.post=Vector2(4,-25)
	land.gate=m.gate
	land.gate_max=maxi(1,m.gate)
	start(land)
	spots[14]=Vector2.ZERO
	bodies.resize(14)
	for id in 14:
		if not m.initial[id]:continue
		var k=id%7
		var side=m.side(id)
		var direction=1 if side==m.attacker else -1
		var row=m.ROW[k]
		var peers=[]
		for j in 7:
			if m.initial[7*side+j] and m.ROW[j]==row:peers.append(j)
		var z=(peers.find(k)-(peers.size()-1)*.5)*(13. if peers.size()==3 else 18.)
		spots[id]=Vector2(-direction*(11+10*row),z)
		var u=Scenery.Fighter.new()
		u.role=2 if k in [4,5] else 1 if k in [3,6] else 0
		u.id=id
		u.side=side
		u.branch=k
		spawn(u)
		var nodes=bodies[id]
		nodes[0].rotation.y=direction*PI*.5
		nodes[1].position.y=.65 if u.role==2 else 0.
		var mm=nodes[3].multimesh
		var slots=[]
		for y in [-1,0,1]:
			for x in ([0,-1,1] if k==6 else [0,-1,1,-2,2]):
				if y==0 and x==0:continue
				slots.append(Vector3(x*(1.9 if k==6 else 1.34),0,y*(2.63 if u.role==2 else 1.62)))
		mm.instance_count=slots.size()
		for i in slots.size():
			mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,slots[i]))
			mm.set_instance_custom_data(i,Color(.5,.4,1.,float(u.role==2)))
	refresh()

func refresh():
	if door:door.visible=model.gate>0
	for id in spots:
		if id==14:continue
		var root=bodies[id][0]
		root.visible=model.count[id]>0
		root.position=pt(spots[id])
		var mm=bodies[id][3].multimesh
		mm.visible_instance_count=ceili(mm.instance_count*float(model.count[id])/model.initial[id])
		bodies[id][4].rotation.x=0.

func play(move,t):
	var id=move.id
	var target=move.target
	var root=bodies[id][0]
	var k=id%7
	var wave=sin(t*PI)
	bodies[id][4].rotation.x=wave*.78
	if target<0:return
	if k not in [3,6]:
		var toward=spots[id].direction_to(spots[target])
		var reach=3. if model.gate>0 and model.side(id)!=model.attacker else minf(8.,spots[id].distance_to(spots[target])*.48)
		root.position=pt(spots[id]+toward*reach*wave,.16*absf(sin(PI*6*t)))
	if t>.5:
		if door:door.visible=model.gate>0
		if target!=14:
			bodies[target][0].position=pt(spots[target]+spots[id].direction_to(spots[target])*.65*sin((t-.5)*TAU))
