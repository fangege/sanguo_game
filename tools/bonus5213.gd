extends SceneTree
const Board=preload("res://game/hex/board.gd")
var checks=0
var failures=0

func _initialize():
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.begin("wu","228")
	g.panel="选国"
	g.difficulty=1
	g.battles.open(g,"hex",3)
	var ui=g.rts
	for i in [2,3,0]:
		ui.start(ui.samples[i],Vector2.ZERO)
		var b=ui.b
		var hero=b.units[15]
		var first=ui.command_info(hero)
		check(first.names==["民兵","盾兵","枪兵","弓兵","轻骑","重骑"],"Zhao branches")
		check(first.rate==97 and first.applied==0 and first.status=="可加攻","unbound")
		check(ui.command_info(b.units[4]).is_empty(),"no general")
		if b.urban():
			var governor=b.units[21]
			var card=ui.display_state(null,b.city,false).command
			check(card.names==["民兵","弓兵"] and card.applied==0,"governor hover")
			check("无法斩将" in ui.unit_detail(governor),"keep castle restriction")
			var still=ui.display_state(governor,b.gate,false)
			check(still.command==card and "65%" in still.hint,"gate hover")
			check(ui.display_state(governor,b.platforms[0],false).command==card,"deck hover")
		var idle=b.units.duplicate(true)
		for u in b.units.values():
			if u.k!=7:continue
			var data=ui.command_info(u)
			check(data.names.size()==u.types.size() and data.rate==u.lead_war,"roster")
			u.skill="射将"
			check(ui.display_state(u,b.VOID,false).command==data,"skill")
			u.skill=idle[u.id].skill
			var expected=0
			for k in u.types:expected+=1 if ui.COMMAND_NAMES[k] in data.names else 0
			check(expected==data.names.size(),"type names")
		check(b.units==idle,"display is read-only")
		var original=hero.p
		for k in 7:
			var troop=b.units[k]
			hero.p=troop.p
			b.bind_at(hero)
			var data=ui.command_info(hero)
			check(ui.command_info(troop)==data and ui.display_state(null,troop.p,false).command==data,"companion")
			check(data.names==first.names and data.applied==b.command_bonus(troop),"rule parity")
			check(data.status==("已加攻" if k!=6 else "未匹配"),"active state")
			check(data.current==(ui.COMMAND_NAMES[k] if k!=6 else ""),"highlight")
			if k==4:
				hero.war=108
				check(ui.command_info(hero).rate==97,"use lead, not equipment")
				hero.war=idle[15].war
				troop.effects["离间"]={"penalty":.2,"left":1}
				data=ui.command_info(troop)
				check(data.disabled and data.applied==0 and data.current=="" and b.aura(troop)==0,"disabled")
				troop.effects.erase("离间")
				check(ui.command_info(hero).applied==97,"restored")
			hero.p=original
			b.bind_at(hero)
			check(ui.command_info(hero)==first and ui.command_info(troop).is_empty(),"detach")
		if i==2:
			ui.select(hero.id)
			for theme in 3:
				check(ui.display_state(hero,b.gate,true).command==first and ui.selected==hero.id,"theme")
				ui.command("战场换肤")
			var click=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			click.position=ui.point(b.units[4].p)
			check(b.move(hero,b.units[4].p),"move to cavalry")
			ui.input(click,[])
			check(ui.selected==4 and ui.command_info(b.units[ui.selected]).applied==97,"select companion")
			ui.input(click,[])
			check(ui.selected==15 and ui.command_info(b.units[ui.selected]).current=="轻骑","reselect hero")
			hero.types=[]
			check(ui.command_info(hero).names.is_empty(),"empty list")
	print("BONUS5213 checks=",checks," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
