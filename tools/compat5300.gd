extends SceneTree
# Run in the SAME isolated data directory, first under M5.29.2 with
# -- write_fixture, then M5.30.0 without arguments. Never uses a real save slot.
const SLOT="user://compat5300-fixture.dat"
const CFG="user://compat5300-fixture.cfg"
func _initialize():run.call_deferred()
func run():
	var s=load("res://game/strategy/campaign.gd").new()
	var colors=load("res://game/shared/insignia.gd")
	s.reset("shu","228")
	var a=s.armies[0]
	var b=s.armies[1]
	if "write_fixture" in OS.get_cmdline_user_args():
		if FileAccess.file_exists(SLOT) or FileAccess.file_exists(CFG):
			quit(2)
			return
		a.mix=[a.men-4000,0,0,4000,0,0,0]
		b.p=a.p
		b.pos=a.pos
		colors.preset(false)
		var ok=s.save_game(SLOT) and colors.save(CFG)==OK
		print("OLD ",ok," ",a.mix)
		quit(int(not ok))
		return
	colors.restore(CFG)
	if not s.load_game(SLOT):
		quit(3)
		return
	a=s.armies[0]
	b=s.armies[1]
	var passed=colors.fixed_red and not colors.independent and a.men==6800 and a.mix[3]==4000 and s.corps.field_label(a)=="弓箭兵为主"
	var x=load("res://game/strategy/exchange.gd").new()
	var d=x.draft(s,a.id,b.id)
	if not d:
		quit(4)
		return
	d.left[3]-=4000
	d.left[0]+=4000
	passed=x.commit(s,d) and passed
	print("NEW ",a.mix," ",b.mix," ",s.note," ",colors.fixed_red)
	passed=passed and s.corps.field_label(a)=="民兵" and s.corps.field_label(b)=="弓箭兵为主"
	if passed:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
		print("PASS prior save, prior palette, mixed troops and exchange")
	quit(int(not passed))
