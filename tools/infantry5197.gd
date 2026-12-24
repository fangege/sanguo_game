extends SceneTree
var count=0
var failures=0
func check(ok,label):
	count+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():run.call_deferred()

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	var themes=g.battles.themes
	themes.path=""
	themes.choose("hero")
	g.begin("wu","228")
	g.panel="选国"
	check(g.battles.open(g,"hex",1),"open")
	var ui=g.rts
	var b=ui.b
	var scene=ui.scene
	var stage=scene.stage
	for side in 2:
		for k in [0,2,3]:
			var id=side*7+k
			if stage.medium.has(id):
				var batch=stage.medium[id]
				check(batch.role==k and batch.dye==Color(ui.style.dyes[side]),"role and cloth")
				check(batch.multimesh.instance_count==ui.style.ranks(k).size(),"formation")
				continue
			var rank=stage.bodies[id][1]
			var tag={0:"militia",2:"spear",3:"crossbow"}[k]
			check(rank.size()=={0:12,2:16,3:14}[k],"rank count")
			var body=rank[0][0].mesh
			check(body.resource_name==tag+"_body","body")
			var dye=false
			for c in body.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
				if c.a>.48 and c.a<.75:
					dye=(c.r>c.b if side else c.b>c.r)
					break
			check(dye,"cloth")
			for man in rank:
				check(man[0].mesh==body and man[2].mesh.resource_name==tag+"_arm","shared articulated kit")
				check(man[1].size()==2 and man[0].get_child_count()==1,"leg count")
				check(man[2].position==Vector3(0,1.285,0),"shoulder pivot")
		if stage.medium.has(side*7+6):
			check(stage.medium[side*7+6].multimesh.instance_count==1,"single siege crew")
			continue
		check(not stage.bodies[side*7+6][1][0][0].mesh.has_meta("infantry_rig"),"separate siege crew")
	for k in [0,2,3]:
		var u=b.units[k]
		var home=u.p
		var enemy=b.units[7+k]
		var origin=enemy.p
		u.p=b.at(4,4)
		enemy.p=b.at(6 if k==3 else 5,4)
		var saved=scene.snapshot()
		check(b.attack(u,enemy.p),"attack")
		scene.animate(saved)
		check(scene.action=={0:"短兵",2:"长枪",3:"射箭"}[k],"attack type")
		scene.age=scene.duration*(.15 if k==3 else scene.impact)
		stage.update_units(scene)
		if stage.medium.has(k):
			check(stage.medium[k].last_motion.z>.4,"impact")
			scene.age=scene.duration
			stage.update_units(scene)
			check(stage.medium[k].last_motion.z==0.,"recover")
			enemy.p=origin
			u.p=home
			continue
		var man=stage.bodies[k][1][0]
		check(man[2].rotation.y>.16 if k==3 else man[2].rotation.x>.6,"impact posture")
		scene.age=scene.duration
		stage.update_units(scene)
		check(absf(man[2].rotation.x)<.001 and absf(man[2].rotation.y)<.001,"recover")
		enemy.p=origin
		u.p=home
	var before=b.army.count.duplicate()
	for id in ["jade","ink","hero"]:
		themes.choose(id)
		ui.build_view(true)
		check(ui.b==b and b.army.count==before,"no combat replay")
		for k in [0,2,3]:
			if scene.stage.medium.has(k):
				check(id=="hero","theme isolation")
				continue
			var m=scene.stage.bodies[k][1][0][0].mesh
			check(m.has_meta("infantry_rig")==(id=="hero"),"theme isolation")
	print("INFANTRY5197 ",count," checks, ",failures," failures")
	quit(int(failures>0))
