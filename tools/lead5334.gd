extends SceneTree
var checks=0
var failures=0
var s
func check(ok,msg):
	checks+=1
	if not ok:
		failures+=1
		if failures<=15:print("FAIL ",msg)

func total(st,side):
	var mix=[0,0,0,0,0,0,0]
	for obj in st.cities.values()+st.armies.values()+st.convoys:
		if obj.side!=side:continue
		if obj.has("cargo"):mix=s.corps.add(mix,obj.troops)
		else:mix=s.corps.add(mix,obj.mix)
	return mix

func old_save(folder,year,suffix):
	var file=folder+"/"+year+suffix+".dat"
	var raw=FileAccess.open(file,FileAccess.READ).get_var(false)
	var side=raw.player
	var id=raw.next-1
	var a=raw.armies[id]
	var before=total(raw,side)
	var capacity=raw.heroes[a.names[0]].lead*50
	check(a.men>capacity,"fixture must be over limit")
	var ok=s.load_game(file)
	check(ok,"load "+file)
	if not ok:return
	check(s.armies[id].men==capacity and s.capacity(a.names)==capacity,"converted limit")
	check(before==total(s.state,side),"seven troop types preserved "+year+suffix)
	check(not s.heroes[a.names[0]].has("command"),"obsolete stat removed")
	for u in s.state.pending_debuts.values():check(not u.has("command"),"pending heroes also migrated")
	if suffix:
		check(s.state.convoys.any(func(t):return t.get("returning_reserves",false) and t.side==side),"full depots")
	else:check(not s.state.convoys,"room for all")
	var count=s.state.convoys.size()
	check(s.save_game("user://lead.dat") and s.load_game("user://lead.dat"),"second load")
	check(total(s.state,side)==before and count==s.state.convoys.size(),"no double conversion")
	print("MIGRATE ",year,suffix," ",a.names[0]," ",a.men," -> ",capacity," total=",s.corps.total(before)," convoys=",count)

func profiles():
	s.reset("shu")
	var all=s.growth.data.profiles.duplicate()
	all.merge(s.growth.extra_profiles,true)
	check(s.growth.data.fields==["war","lead","wit","politics","charm","max_energy"],"six fields")
	for n in all:
		var p=all[n]
		check(p.base.size()==6 and p.growth.size()==6,"profile "+n)
		var last=0
		for lv in range(1,31):
			var u={energy=100,level=lv,command=99999}
			s.growth.refresh(n,u)
			var cap=s.growth.troop_limit(u)
			check(cap==mini(10000,50*u.lead) and cap>=last and not u.has("command"),[n,lv,cap])
			last=cap
	print("PROFILES ",all.size()," x 30 levels")
	check(s.capacity(["关羽"])==4800 and s.capacity(["诸葛亮"])==4800,"same lead")
	check(s.capacity(["关羽","张飞","赵云"])==13900 and s.capacity([])==0,"additive")
	var n="关羽"
	var a=s.heroes[n]
	var force=s.power([n],3000,100)
	a.lead+=1
	check(s.capacity([n])==4850 and s.power([n],3000,100)>force,"live leadership")
	s.growth.refresh(n,a)
	s.growth.award(s,n,900)
	check(a.lead==111 and s.capacity([n])==5550,"rank and passive")
	check(s.growth.troop_limit({lead=215})==10000,"individual limit")
	print("LEGACY TEAM ",s.armies[0].names," ",s.capacity(s.armies[0].names))
	s.reset("shu")
	var home=s.cities[s.home()]
	var names=["庞统","刘备","法正"]
	home.guard=25000
	home.grain=90000
	s.corps.sync(home)
	var cap=s.capacity(names)
	check(s.dispatch(home,names,cap+1,"普通步兵")==-1,"reject cap+1")
	var id=s.dispatch(home,names,cap,"普通步兵")
	check(id>=0 and s.armies[id].men==cap,"allow cap")
	print("DISPATCH ",cap," pair=",s.capacity(["庞统","刘备"]))
	s.reset("wu")
	print("WU ",s.armies[0].names," ",s.capacity(s.armies[0].names))

func screens():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	var ctrl=load("res://game/controls_test.gd").new()
	for page in ["武将","全国武将","人物","征召武将","城池"]:
		g.panel=""
		if page=="城池":g.open_city(g.sim.home())
		elif page=="征召武将":g.action("招募")
		else:g.action(page)
		await ctrl.draw(g)
		check(g.panel==page and g.hud.buttons,"open "+page)
		if page=="武将" or page=="全国武将":
			var key="排序/book/统率" if page=="武将" else "榜序/lead"
			check(g.hud.buttons.any(func(b):return b[1]==key),"sort "+key)
			check(not g.hud.buttons.any(func(b):return "统军" in b[1] or b[1]=="榜序/command"),"no old sort")
			g.action(key)
			await ctrl.draw(g)
		if page=="人物":
			g.action("成长详情")
			await ctrl.draw(g)
			check(g.panel=="成长","growth details")
	g.panel=""
	g.mobile.enabled=true
	g.action("招募")
	await ctrl.draw(g)
	check(g.panel=="征召武将","touch recruitment")
	g.queue_free()
	await process_frame

func _initialize():go.call_deferred()
func go():
	s=load("res://game/strategy/campaign.gd").new()
	profiles()
	var folder=OS.get_cmdline_user_args()[0]
	for year in ["190","196","228"]:
		for side in s.eras.campaigns[year].starts:
			s.reset(side,year)
			for a in s.armies.values():check(a.men<=s.capacity(a.names) and a.men==s.corps.total(a.mix),"start "+year+side)
		for suffix in ["","-full"]:old_save(folder,year,suffix)
	await screens()
	print("LEAD checks=",checks," failed=",failures)
	quit(int(failures>0))
