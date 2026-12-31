extends RefCounted
var preferences=preload("res://game/ui/preferences.gd").new()

func draft_limit(g):
	return g.sim.capacity(g.draft)

func decide_prisoner(g, key):
	var hosts=g.sim.prisoners()
	var n=g.chosen
	var confirm=g.execution
	g.execution=""
	g.hud.buttons=[]
	if key=="关闭":g.panel=""
	elif key=="全部招降" and not confirm:
		g.sim.appeal_all(g.hud.sorted_names(hosts.keys(),"captives",g.hud.captive_places(hosts)))
		g.chosen=""
		g.page=0
		if not g.sim.prisoners():g.panel=""
	elif key.begins_with("选俘/"):g.chosen=key.get_slice("/",1)
	elif key.begins_with("排序/"):
		g.hud.change_sort("captives",key.get_slice("/",2))
		g.chosen=""
	elif key in ["下一页","上一页"]:
		g.page+=1 if key=="下一页" else -1
		g.chosen=""
	elif n in hosts:
		if key=="斩首":g.execution=n
		elif key in ["释放","劝降"] or (key=="确认斩首" and confirm==n):
			if g.sim.manage(hosts[n],"斩首" if key=="确认斩首" else key,n):
				g.chosen=""
				if not g.sim.prisoners():g.panel=""

func action(g, key):
	if key=="劫掠":
		if g.selected.size()==1 and not g.turns.active and not g.panel:
			g.sim.raid.toggle(g.sim,g.sim.armies.get(g.selected[0]))
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
	if g.hud.council.handle(g,key):
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
	if key in ["抵达速报","收起抵达"]:
		if g.panel or g.sim.event or g.turns.active:return
		if key=="抵达速报":g.turns.open_agenda(g,4)
		else:g.sim.read_arrivals()
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
	if g.exchange.action(g,key) or g.freight_panel.action(g,key):
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
	if g.panel=="城市建设" or key=="城市建设":
		g.builder.action(g,key)
		g.hud.queue_redraw()
		return
	if g.sim.event.has("defense_picker") or key in ["守城选将","推荐守将"]:
		g.hud.popups.pick_action(g.sim,key)
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
	if g.sim.event.has("escape"):
		if key=="取消突围":g.sim.event.erase("escape")
		elif key=="确认突围":
			if g.sim.encounter.settlement.escape(g.sim):g.selected=g.selected.filter(func(id):return id in g.sim.armies)
			else:g.sim.event.erase("escape")
		return
	if key=="突围":
		var plan=g.sim.encounter.settlement.escape_plan(g.sim)
		if plan:g.sim.event.escape=plan
		return
	if g.dialogs.handle_action(g,key):return
	if g.hud.menu.action(g,key):return
	if g.hud.hiring.handle(g,key):return
	if g.hud.person.handle(g,key):
		g.hud.buttons.clear()
		g.hud.queue_redraw()
		return
	if g.hud.vault.handle(g,key):return
	if key in ["确认出征","待命队","本营","结束回合","连行","前线","告急","重新出征"] or key.begins_with("队/"):g.hud.menu.city=-1
	if g.panel=="外交":g.diplomacy.action(g,key);return
	if key=="外交":
		if not g.panel and not g.sim.event and not g.turns.active and not g.sim.state.ends:g.diplomacy.open(g)
		return
	if g.panel=="战役档案":g.archives.action(g,key);return
	if g.panel=="选国" and g.era_pick and not g.Profile.lite and g.hud.lords.act(g,key):return
	if g.panel=="选国" and not g.era_pick and not g.Profile.lite and g.hud.era_scroll.handle(g,key):return
	if g.panel=="选国" and key.begins_with("起兵/"):
		g.choose_opening(int(key.get_slice("/",1)))
		return
	if g.panel=="选国" and g.era_pick and key=="演绎程度" and not g.Profile.lite:
		g.romance_choice=(g.romance_choice+25)%125
		return
	if g.panel=="选国" and g.era_pick and key=="战争迷雾":
		g.fog_choice=not g.fog_choice
		return
	if g.panel=="选国" and g.era_pick and key=="难度":
		g.difficulty=(g.difficulty+1)%4
		return
	if g.panel=="选国" and g.era_pick and key=="策略":
		g.ai_mode=(g.ai_mode+1)%g.sim.ai.MODES.size()
		g.hud.buttons.clear()
		return
	if g.panel=="选国" and g.era_pick and g.ai_mode==3 and key.begins_with("策略/"):
		var side=key.get_slice("/",1)
		var ids=g.sim.ai.entries.keys()
		if side in g.sim.eras.campaigns[g.era_pick].starts:
			g.ai_choices[side]=ids[(ids.find(g.ai_choices.get(side,"v1"))+1)%ids.size()]
		return
	if key=="重选时代":g.era_pick="";g.hud.buttons.clear();return
	if preferences.handle(g,key):return
	if g.panel=="处置俘将":
		g.decide_prisoner(key)
		return
	if key in ["集结","分兵","预备兵","将才"]:
		g.layout.begin(g,key)
		return
	if key=="六角演武":g.battles.open(g,"hex",1);return
	if key=="攻城演武":g.open_field(3);return
	if key=="守城演武":g.open_field(4);return
	if key=="援军演武":g.open_field(2);return
	if key=="演武":g.open_field(true);return
	if key.begins_with("排序/"):
		g.hud.change_sort(key.get_slice("/",1),key.substr(key.find("/",3)+1))
		return
	if g.sim.event:
		match key:
			"战上一页":g.sim.event.list_page=maxi(0,g.sim.event.get("list_page",0)-1)
			"战下一页":g.sim.event.list_page=g.sim.event.get("list_page",0)+1
			"取消出击":
				if g.sim.war.cancel_sortie(g.sim):
					g.hud.buttons.clear()
					g.hud.queue_redraw()
			"撤退":g.sim.retreat()
			"战术":
				if g.sim.event.kind=="提示":g.sim.growth.forecast(g.sim.event,(g.sim.event.plan+1)%(g.sim.event.rank+1))
			"手动战斗":g.battles.open(g,"rts")
			"六角战场":g.battles.open(g,"hex")
			"自动战斗":g.sim.resolve()
			"返回地图":
				if g.sim.event.kind=="战报":
					if not g.sim.event.get("replay",false):g.turns.remember(g.sim)
					g.sim.event={}
					g.sim.war.process_ready(g.sim)
					if g.sim.state.ends:g.turns.active=false
		return
	if g.transfer.action(g,key):return
	if g.hud.ranks.action(g,key):return
	var c=g.sim.cities.get(g.city_id)
	if c and c.side==g.sim.player:
		match key:
			"切换发展","切换均衡","切换征兵":
				if g.panel=="城池" and g.sim.economy.city_focus(g.sim,c):
					c.focus=key.substr(2)
					g.sim.revision+=1
					g.sim.msg(c.title+" · "+("断粮中，恢复供粮后执行"+c.focus if c.has("famine") else c.focus+"中"))
				return
			"守军出击":
				g.sim.war.sortie(g.sim,c)
				return
			"守将":
				if g.chosen in c.leaders:c.leaders.erase(g.chosen)
				elif g.chosen==c.gov and c.type=="city" and g.sim.economy.modern:return
				elif g.chosen in c.pool and not g.sim.heroes[g.chosen].injury and c.leaders.size()<3:c.leaders.append(g.chosen)
				return
			"自动守城":c.leaders=[];return
	if key=="敌情":g.turns.open_scout(g);return
	if key=="收报":g.turns.folded=not g.turns.folded;return
	if key in ["旧报","新报"]:
		g.turns.scout_day=clampi(g.turns.scout_day+(1 if key=="旧报" else -1),0,maxi(0,g.sim.state.get("scout_days",[]).size()-1))
		g.page=0
		return
	if key.begins_with("快报/") or key.begins_with("报位/") or key.begins_with("报城/"):
		if key.begins_with("快报/"):g.turns.scout_day=0
		g.turns.scout_jump(g,int(key.get_slice("/",1)),not key.begins_with("报位/"))
		return
	if key.begins_with("分类/"):g.turns.open_agenda(g,int(key.get_slice("/",1)));return
	if key.begins_with("定位/"):g.turns.jump(g,int(key.get_slice("/",1)));return
	if key=="出征":
		if not c or c.side!=g.sim.player:return
		g.layout.saved=[]
		g.page=0
		g.draft=[]
		if g.panel=="城池" and not g.team_tab and not g.prison and g.chosen in c.pool and not g.sim.heroes[g.chosen].injury:
			g.draft=[g.chosen]
			g.page=int(g.hud.sorted_names(c.pool,"draft").find(g.chosen)/8)
			if g.mobile.enabled:g.mobile.page=int(c.pool.find(g.chosen)/5)
			g.troops=mini(g.troops,mini(c.guard,g.draft_limit()))
		g.panel="出征"
		return
	if key=="部队列表":
		g.page=0
		g.panel="部队列表"
		return
	if key=="队上一页":g.squad_page=maxi(0,g.squad_page-1);return
	if key=="队下一页":g.squad_page+=1;return
	if key.begins_with("解编/") and g.panel in ["部队列表","城池"]:
		var uid=int(key.get_slice("/",1))
		if uid in g.sim.armies and g.sim.armies[uid].side==g.sim.player and g.sim.stationed(g.sim.armies[uid]):
			if g.panel=="城池" and (not g.team_tab or g.sim.armies[uid].p!=g.city_id):return
			if g.sim.hostile(g.sim.armies[uid].p):return
			g.dismiss_from=g.panel
			g.dismiss_id=uid
			g.panel="解散确认"
		return
	if g.panel=="解散确认" and key in ["确认解散","取消解散","关闭"]:
		if key=="确认解散" and g.sim.disband(g.dismiss_id):
			g.selected.erase(g.dismiss_id)
			if not g.selected:g.follow=false
		g.dismiss_id=-1
		g.panel=g.dismiss_from
		g.dismiss_from=""
		return
	if key in ["驻队","驻将","俘虏","驻上一页","驻下一页"]:
		g.chosen=""
		if key in ["驻队","驻将","俘虏"]:
			g.team_tab=key=="驻队"
			g.prison=key=="俘虏"
			g.pool_page=0
		else:g.pool_page=maxi(0,g.pool_page+(1 if key=="驻下一页" else -1))
		return
	if key=="本城招降":
		if g.panel=="城池" and g.prison and c and c.side==g.sim.player:
			g.sim.appeal_all(g.hud.sorted_names(c.captives,"prison"),c)
			g.chosen=""
			g.pool_page=0
			g.prison=not c.captives.is_empty()
			g.hud.buttons=[]
		return
	if key=="劝降":
		if g.chosen in c.captives:
			g.sim.manage(c,key,g.chosen)
			if g.chosen in c.pool:
				g.prison=false
				g.pool_page=int(g.hud.sorted_names(c.pool,"city").find(g.chosen)/6)
		return
	if key=="补给":
		for uid in g.selected:
			if uid in g.sim.armies:g.sim.reinforce(g.sim.armies[uid])
		return
	if key=="上一页":g.page=maxi(g.page-1,0);return
	if key=="下一页":g.page+=1;return
	if key=="成长" and g.panel=="武将":g.hud.person.in_growth=false;g.panel="成长";return
	if key=="返回武将":g.panel="武将";return
	if key.begins_with("选像/"):
		g.hero=key.get_slice("/",1)
		return
	if key=="武将" or key.begins_with("画像/"):
		g.hero=key.get_slice("/",1) if key!="武将" else ""
		g.seek_hero=g.hero!=""
		g.page=0
		g.panel="武将"
		return
	if key.begins_with("敌情/"):
		g.office=int(key.substr(3))
		g.panel="军情"
		return
	if key.begins_with("将/"):
		g.layout.saved=[]
		var n=key.substr(2)
		g.chosen=n
		if g.panel=="出征":
			if n in g.draft:g.draft.erase(n)
			elif n in c.pool and not g.sim.heroes[n].injury and g.draft.size()<3:g.draft.append(n)
			if g.draft:g.troops=mini(g.troops,mini(c.guard,g.draft_limit()))
		return
	if key.begins_with("队/"):
		g.leave_map()
		var uid=int(key.substr(2))
		if uid not in g.sim.armies or g.sim.armies[uid].side!=g.sim.player:return
		g.panel=""
		g.carts.selected=null
		g.selected=[uid]
		g.squad_page=int(g.sim.my_units().find(g.sim.armies[uid])/3)
		g.focus=g.location(g.sim.armies[g.selected[0]])
		g.follow=true
		return
	match key:
		"战局":g.panel="战局"
		"前线":
			var a=g.sim.armies.get(g.selected.front()) if g.selected else null
			var origin=a.p if a else g.sim.home()
			var targets=g.sim.cities.keys().filter(func(k):return g.sim.sight.seen(k) and g.sim.cities[k].side!=g.sim.player and not g.sim.at_peace(g.sim.player,g.sim.cities[k].side))
			targets.sort_custom(func(i,j):return g.sim.point(origin).distance_to(g.sim.point(i))<g.sim.point(origin).distance_to(g.sim.point(j)))
			for k in targets:
				if g.sim.path(origin,k):
					g.panel=""
					g.leave_map()
					g.focus=g.sim.point(k)
					g.smooth=g.focus
					g.follow=false
					g.zoom=55.
					g.sim.msg("前线 · "+g.sim.cities[k].title+"    右键城名下令")
					return
			g.sim.msg("没有可达目标，请先处理周围敌军")
		"成都":g.chengdu()
		"郡府":
			g.hud.ranks.action(g,"全国城池")
			g.hud.ranks.faction=g.sim.player
		"定位本城":
			g.panel=""
			g.turns.focus_at(g,c.p)
		"军务":g.turns.open_agenda(g)
		"自动定位":g.turns.auto_focus=not g.turns.auto_focus
		"结束回合":g.turns.start(g)
		"连行":g.turns.start(g,true)
		"快进":g.turns.fast=not g.turns.fast
		"本轮停":g.turns.until_day=g.sim.state.day+1
		"待命队":g.turns.next(g)
		"回看":g.turns.review(g)
		"告急":
			var targets=g.turns.threats(g.sim)
			if targets:g.turns.focus_at(g,targets[(targets.find(g.sim.nearest(g.focus))+1)%targets.size()])
		"关闭":g.panel=""
		"重开","帮助","军报","武将","设施","城池","编制":g.panel=key
		"重新出征":
			g.before_map={}
			g.era_pick=""
			g.sim.reset()
			g.selected=[0]
			g.panel="选国"
			g.hidden=false
			g.follow=false
			g.turns=g.Turns.new()
		"切图":
			if not g.before_map:g.toggle_map()
			g.hud.national=not g.hud.national
			g.hud.seals={}
			g.labels={}
		"全图":g.toggle_map()
		"本营":g.leave_map();g.panel="";g.focus=g.sim.point(g.sim.home());g.zoom=52;g.pitch=.84;g.yaw=0.0;g.follow=false
		"档案":g.archives.open(g)
		"保存":g.sim.msg("已保存当前战役" if g.save_campaign(g.sim.save_path) else "无法写入存档")
		"读取":
			if not g.restore_campaign(g.sim.save_path):g.sim.msg("没有可用存档")
		"驻扎","停止","入城":
			g.orders.station(g,key)
		"造船","启航":
			if key=="造船":g.sim.port_action(c,key,g.selected)
			else:g.orders.travel(g,g.sim.destinations(c.p)[g.berth],false,"启航",-1,c.p)
		"换港":g.berth=(g.berth+1)%g.sim.destinations(c.p).size()
		"任命":
			if g.panel=="城池" and not g.team_tab and not g.prison:
				g.sim.economy.govern(g.sim,c,g.chosen)
				g.hud.buttons.clear()
				g.hud.queue_redraw()
		"仅武将":g.troops=0;g.layout.saved=[]
		"减兵":g.troops=maxi(0,g.troops-100)
		"加兵":g.troops=mini(g.draft_limit(),mini(c.guard,g.troops+100))
		"全军":g.troops=mini(g.draft_limit(),c.guard)
		"兵种":g.unit_type=(g.unit_type+1)%g.kinds.size()
		"确认出征":
			var pick_mix=g.layout.saved if g.layout.saved and g.sim.corps.total(g.layout.saved)==g.troops else []
			var uid=g.sim.dispatch(c,g.draft,g.troops,g.kinds[g.unit_type],pick_mix)
			if uid>=0:
				g.leave_map()
				g.selected=[uid]
				g.squad_page=int(g.sim.my_units().find(g.sim.armies[uid])/3)
				g.focus=g.location(g.sim.armies[uid])
				g.panel=""
				g.follow=false
		"利用":
			g.orders.facility(g)
		_:
			if c:g.sim.manage(c,key)
