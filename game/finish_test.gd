extends "res://game/controls_test.gd"
const Colors=preload("res://game/shared/insignia.gd")
func check(g):
	g.begin("wu")
	var w=g.world
	var h=g.hud
	var snapshot=[g.sim.player,g.sim.state.day,g.selected.duplicate(),g.sim.economy.funds.duplicate()]
	assert(Colors.color("wu","wu")!=Colors.color("shu","wu"))
	assert(Colors.color("shu","wu")==Colors.color("wei","wu"))
	key(g,KEY_F11)
	await draw(g)
	assert(g.options and h.buttons.size()>40)
	click(g,Vector2(490+64*4+10,298))
	await draw(g)
	assert(h.team("shu")==Color("bd79ff") and h.team("wu")==Color("2288ff"))
	assert(Colors.battle(["wu","shu"],1)==h.team("shu"))
	var path="user://display_regression.cfg"
	assert(Colors.save(path)==OK)
	Colors.picks.enemy=3
	Colors.restore(path)
	assert(Colors.picks.enemy==4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.action("色/独立")
	g.action("色/wei/6")
	g.action("色/流畅")
	key(g,KEY_ESCAPE)
	assert(not g.options and h.team("wei")==Color("34dbea"))
	g.styles.apply("hero",false)
	await draw(g)
	assert(not w.crowns.has("tuft") and not w.crowns.has("scree"))
	assert(w.light_mode and w.river_paint.get_shader_parameter("simple"))
	assert(w.sun.directional_shadow_max_distance<=88.)
	assert(w.mounts[0].get_child(0).body.get_child(0).material_override is ShaderMaterial)
	assert(w.crowns.has("flowers") or w.crowns.has("reed"))
	var mesh_sizes=[]
	for region in ["cd","jy","n8"]:
		var mesh=preload("res://game/themes/hero_town.gd").new().landmark("city",4,"wu",true,true,region,"34dbea")
		assert(mesh.surface_get_array_len(0) not in mesh_sizes)
		mesh_sizes.append(mesh.surface_get_array_len(0))
	assert(h.lacquer.source("panel",300,200).contains("metal"))
	key(g,KEY_F11)
	g.action("色/默认")
	g.action("色/完成")
	await draw(g)
	assert(not w.light_mode and not Colors.independent and Colors.picks==Colors.DEFAULT)
	assert(snapshot==[g.sim.player,g.sim.state.day,g.selected,g.sim.economy.funds])
	g.panel="选国"
	g.open_field(2)
	assert(g.rts.own_color==Colors.tint("own") and g.rts.enemy_color==Colors.tint("enemy"))
	assert(Colors.battle(g.rts.model.factions,2)==Colors.tint("aid"))
	g.rts.close()
	g.panel=""
	g.styles.apply("classic",false)
	await draw(g)
	assert(w.sun.directional_shadow_max_distance==112.)
	print("PASS finish F11, swatches, local preferences, identity, three capitals, ornaments, foliage, quality and reset")

func minimap_modes(g):
	var h=g.hud
	var s=g.sim
	var path="user://minimap16.test"
	Colors.picks.enemy=4
	for year in s.eras.YEARS:
		var sides=s.eras.campaigns[year].starts.keys()
		g.begin(sides.back(),year)
		var before=[g.focus,g.selected.duplicate(),s.state.day,s.economy.funds.duplicate()]
		await draw(g)
		click(g,Vector2(70,788))
		await draw(g)
		assert(not Colors.independent and Colors.fixed_red)
		assert(h.team(s.player)==Color("2288ff"))
		for side in sides:
			if side!=s.player:assert(h.team(side)==Color("fa4739"))
		assert(Colors.picks.enemy==4)
		click(g,Vector2(178,788))
		await draw(g)
		assert(Colors.independent and not Colors.fixed_red)
		assert(g.world.display_revision==Colors.revision)
		var seen=[]
		for side in sides:
			var col=h.team(side)
			assert(col not in seen and col==Colors.tint(side))
			assert(g.world.dye(side)==col.to_html(false))
			assert(Colors.battle([s.player,side],1)==col)
			seen.append(col)
		assert(seen.size()==(5 if year=="228" else 12))
		assert(before==[g.focus,g.selected,s.state.day,s.economy.funds])
		assert(Colors.save(path)==OK)
		Colors.preset(false)
		Colors.restore(path)
		assert(Colors.independent and not Colors.fixed_red)
		key(g,KEY_F11)
		await draw(g)
		key(g,KEY_ESCAPE)
		await draw(g)
		var point=s.point(s.home())
		click(g,h.mini_xy(point))
		assert(g.focus.distance_to(point)<.1)
		print("PASS banner ",year," distinct=",seen.size())
	Colors.picks.wei=Colors.picks.shu
	assert(h.team("wei")!=h.team("shu"))
	g.action("敌方全红")
	assert(Colors.save(path)==OK)
	Colors.preset(true)
	Colors.restore(path)
	assert(not Colors.independent and Colors.fixed_red)
	g.action("配色")
	g.action("色/关系")
	g.action("色/完成")
	assert(h.team("wei")==Color("bd79ff"))
	g.action("配色")
	g.action("色/默认")
	g.action("色/完成")
	DirAccess.remove_absolute(path)
	g.begin("wei")
	print("PASS minimap switch, persistence, F11, click targeting, duplicate preferences and identity")
