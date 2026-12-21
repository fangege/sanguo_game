extends SceneTree
const Board=preload("res://game/hex/board.gd")
const Campaign=preload("res://game/strategy/campaign.gd")

# Exercise the projected primitives without a window or GPU.
class Probe:
	var shells=0
	var shields=0
	var gold=0
	func draw_colored_polygon(points,_color):
		assert(Geometry2D.triangulate_polygon(points).size()>0)
		if points.size()==64:shells+=1
		elif points.size()==6:shields+=1
	func draw_polyline(points,color,width,_aa):
		assert(points.size()>=2 and width>0.)
		if color==Color("ffb51b"):gold+=1
	func draw_circle(_p,_r,_color):pass
	func draw_line(_p,_q,_color,_width,_aa):pass

func _initialize():
	call_deferred("run")

func run():
	var s=Campaign.new()
	s.reset("wei","190")
	var req=s.encounter.build(s,true)
	var b=Board.new(req)
	var h=b.units[15]
	var u=b.units[4]
	var neighbor=b.units[1]
	var enemy=b.units[8]
	for p in b.land:b.land[p]="平地"
	h.p=Board.at(4,4)
	u.p=Board.at(5,4)
	neighbor.p=Board.at(5,5)
	enemy.p=Board.at(6,4)
	h.types=[4]
	h.war=80
	h.aura=9
	var baseline=[b.damage(u,enemy),b.damage(enemy,u)]
	var nearby=[b.damage(neighbor,enemy),b.damage(enemy,neighbor)]
	assert(b.aura(h)==0 and b.aura(u)==0 and b.aura(neighbor)==0)
	var stage=preload("res://game/hex/stage.gd").new()
	root.add_child(stage)
	stage.setup(b)
	var scene=preload("res://game/hex/scene.gd").new()
	scene.stage=stage
	scene.reset(b)
	var saved=scene.snapshot()
	assert(b.move(h,u.p))
	scene.animate(saved)
	stage.update_units(scene)
	assert(not stage.aura_fx[u.id].visible)
	scene.tick(scene.duration)
	stage.update_units(scene)
	assert(b.aura(u)==9 and b.command_bonus(u)==80)
	assert(b.aura(neighbor)==0 and b.aura(enemy)==0)
	var hits=[b.damage(u,enemy),b.damage(enemy,u)]
	assert(hits[0]>baseline[0] and hits[1]<baseline[1])
	assert(b.preview(u,enemy.p)[1]==hits[0])
	assert(nearby==[b.damage(neighbor,enemy),b.damage(enemy,neighbor)])
	for id in stage.aura_fx:
		assert(stage.aura_fx[id].visible==(id==u.id))
		assert(stage.command_fx[id].visible==(id==u.id))
	for close in [false,true]:
		if close:stage.close_up(stage.terrain.place(u.p))
		var probe=Probe.new()
		scene.draw_wards(probe)
		scene.buff_badge(probe,Vector2.ZERO,true)
		assert(probe.shells==1 and probe.shields==1 and probe.gold==1)
	print("PASS isolated damage ",baseline," -> ",hits," adjacent unchanged ",nearby," overlay projection x2")
	var snapshot=b.units.duplicate(true)
	# Enemy proximity makes the first move stop. Replenish for manual transfer.
	b.finish()
	b.finish()
	assert(b.move(h,neighbor.p))
	assert(b.aura(neighbor)==9 and b.command_bonus(neighbor)==0)
	assert(b.aura(u)==0 and b.command_bonus(u)==0)
	assert(b.aura(snapshot[u.id],snapshot)==9 and b.command_bonus(snapshot[u.id],snapshot)==80)
	assert([b.damage(u,enemy),b.damage(enemy,u)]==baseline)
	stage.update_units(scene)
	var probe=Probe.new()
	scene.draw_wards(probe)
	assert(probe.shells==1 and probe.gold==0)
	assert(stage.aura_fx[neighbor.id].visible and not stage.command_fx[neighbor.id].visible)
	b.finish()
	b.finish()
	assert(b.move(h,Board.at(4,5)))
	assert(b.aura(neighbor)==0 and b.aura(u)==0)
	stage.update_units(scene)
	probe=Probe.new()
	scene.draw_wards(probe)
	assert(probe.shells==0)
	stage.free()
	print("PASS transfer, detach, snapshots, no remaining effects")
	var city=Board.new(s.encounter.build(s,3))
	assert(city.aura(city.units[14])==0)
	s.reset("wei","228")
	var a=s.armies[0]
	var city_foe=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	var foe=s.armies[s.spawn(city_foe.p,[city_foe.pool.pop_back()],4000,city_foe.side,"普通步兵",50000)]
	assert(foe!=null and a.names)
	s.contact(a,foe.p,foe.id)
	assert(s.event.kind=="提示")
	var real=s.encounter.build(s)
	var original=real.duplicate(true)
	var battle=Board.new(real)
	assert(real==original)
	for group in real.groups:
		assert(is_equal_approx(group.hex_power*s.officer_factor(group.names),group.power))
		if group.names:assert(group.hex_power<group.power)
	# Vary officer attributes alone, holding morale, army and battle plan fixed.
	var plan=s.event.plan
	var initial=battle.army.power[0]
	for name_ in a.names:s.heroes[name_].war+=20
	s.event.force_left=s.economy.army_force(s,a)
	s.event.plan=plan
	var revised=s.encounter.build(s)
	assert(not is_equal_approx(real.groups[0].power,revised.groups[0].power))
	assert(is_equal_approx(initial,Board.new(revised).army.power[0]))
	print("PASS campaign officer multiplier removed only for hex combat, fort excluded")
	quit()
