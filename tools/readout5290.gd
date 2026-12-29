extends SceneTree
const Board=preload("res://game/hex/board.gd")
var failures=0
var checks=0
func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",msg)

func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	var panel=load("res://game/hex/readout.gd").new()
	for i in 7:
		for j in 7:
			var b=Board.new(s.encounter.build(s,1))
			b.phase=0
			b.begin()
			var u=b.units[i]
			var v=b.units[j+7]
			u.p=b.at(4,4)
			v.p=b.at(5,4)
			b.land[v.p]="丘陵"
			var before=b.army.count.duplicate()
			var row=b.preview(u,v.p)
			var f=panel.comparison(b,u,v.p,row)
			check(f.size()>0 and "丘陵−20%" in f.tags,"terrain")
			check(v.p in panel.danger(b) or u.p in panel.danger(b),"reach")
			check(b.army.count==before and panel.pending(b).x==7,"pure preview")
			check(b.attack(u,v.p),"attack")
			check(f.z-f.hit==b.army.count[v.id],"target")
			check(f.a-f.loss==b.army.count[u.id],"self")
			check(panel.pending(b).x==6,"action")
	var ui=load("res://game/hex/ui.gd").new()
	ui.b=Board.new(s.encounter.build(s,1))
	ui.command("射界")
	ui.command("军列")
	check(ui.readout.threats and ui.readout.expanded,"toggles")
	ui.command("列队/2")
	check(ui.selected==2 and not ui.readout.expanded,"select")
	ui.field.free()
	print("READOUT ",checks," failures=",failures)
	quit(int(failures>0))
