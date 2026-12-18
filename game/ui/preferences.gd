extends RefCounted

func handle(g,key):
	if key in ["敌方全红","势力分色"]:
		g.Insignia.preset(key=="势力分色")
		g.preference_ok=g.tests or g.Insignia.save()==OK
		if not g.preference_ok:g.sim.msg("已切换配色，本机保存失败")
		g.hud.queue_redraw()
		return true
	if key=="配色":
		g.options=true
		g.middle=false
		g.drag=null
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return true
	if key.begins_with("色/"):
		var op=key.get_slice("/",1)
		match op:
			"完成":
				g.options=false
				if g.preference_dirty:
					g.Insignia.revision+=1
					g.preference_dirty=false
				g.hud.buttons.clear()
			"默认":
				g.Insignia.picks=g.Insignia.DEFAULT.duplicate()
				g.Insignia.independent=false
				g.Insignia.fixed_red=false
				g.Insignia.economy=false
			"关系","独立":
				g.Insignia.independent=op=="独立"
				g.Insignia.fixed_red=false
			"精细","流畅":g.Insignia.economy=op=="流畅"
			_:
				if not g.Insignia.picks.has(op):return true
				if op in ["own","enemy"]:g.Insignia.fixed_red=false
				g.Insignia.picks[op]=clampi(int(key.get_slice("/",2)),0,g.Insignia.SWATCH.size()-1)
		if g.options:
			g.preference_dirty=true
			g.preference_ok=g.tests or g.Insignia.save()==OK
		g.hud.queue_redraw()
		return true
	if key.begins_with("主题/") and not g.rts and not g.sim.event and not g.turns.active:
		g.styles.apply(key.get_slice("/",1))
		return true
	return false
