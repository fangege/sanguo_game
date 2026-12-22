extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.12.5.exe -s <absolute path to this file>
var checks=0
var failures=0

func _initialize():
	call_deferred("run")

func check(value,label):
	checks+=1
	if not value:
		failures+=1
		push_error(label)
	else:print("PASS ",label)

func click(ui,p,key):
	var e=InputEventMouseButton.new()
	e.button_index=key
	e.pressed=true
	e.position=ui.point(p)
	ui.input(e,[])

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.tests=true
	g.battles.themes.path=""
	g.battles.themes.choose("jade")
	var s=g.sim
	check(g.romance_choice==0,"新游戏默认原版")
	g.action("演绎程度")
	check(g.romance_choice==0,"选时代前不受隐藏命令影响")
	g.era_pick="190"
	for n in [25,50,75,100,0,25,50]:
		g.action("演绎程度")
		check(g.romance_choice==n,"选势力切换到 %d"%n)
	check(g.difficulty==1 and not g.fog_choice,"难度与迷雾独立")
	check(g.battles.open(g,"hex",1),"F3 演武")
	var ui=g.rts
	check(ui.b.romance==50 and ui.samples.all(func(v):return v.hex_romance==50),"四个演武沿用设置")
	ui.command("援军")
	ui.command("战场换肤")
	check(ui.b.romance==50 and ui.themes.current=="ink","切场景和换肤不重置")
	var sample=ui.samples[0].duplicate(true)
	var base=ui.Board.new(sample)
	var a=base.at(4,4)
	var z=base.at(5,4)
	var prev=[]
	var troop_hit=-1
	var spirit=base.morale(0)
	for degree in [0,25,50,75,100]:
		var spec=sample.duplicate(true)
		spec.hex_romance=degree
		var b=ui.Board.new(spec)
		var u=b.units[15]
		var v=b.units[18]
		var t=b.units[8]
		var own=b.units[1]
		u.p=a
		v.p=z
		t.p=b.at(6,4)
		u.title="吕布"
		u.war=100
		v.war=70
		var strike=b.duel_damage(u,v)
		var reverse=b.duel_damage(v,u)
		var defence=b.duel_defense(u)-b.duel_defense(v)
		var hit=b.officer_hit(t,u)
		var weak_hit=b.officer_hit(t,v)
		var versus=b.damage(u,t)
		u.war=70
		var lesser=b.damage(u,t)
		u.war=100
		var ordinary=b.damage(own,t)
		var duel=b.preview(u,z)
		var melee=duel[1]-b.officer_hit(v,u)
		v.p=b.at(9,4)
		t.p=z
		check(b.preview(u,z)[0]=="攻击" and b.preview(u,z)[1]>0,"武将近战可打普通士兵 %d"%degree)
		t.p=b.at(6,4)
		check(b.preview(u,t.p)==["攻击",versus,0],"武将普通射箭与预览相同 %d"%degree)
		v.p=z
		check(duel==["伤将",b.officer_hit(u,v),0] and u.hp==100 and v.hp==100,"近战预览、生命 %d"%degree)
		u.skill="雷击"
		check(b.preview(u,z)==["伤将",30,0],"计策不随演绎放大 %d"%degree)
		u.skill=""
		if degree==0:
			troop_hit=ordinary
			check(hit==20 and weak_hit==20 and strike==72 and reverse==51,"零档保留原始伤害")
		check(troop_hit==ordinary and spirit==b.morale(0) and u.war==100,"士兵互攻、士气和武力不变 %d"%degree)
		t.p=z
		b.bind_at(v)
		u.skill="斩将"
		var charge=b.preview(u,z)
		u.skill="射将"
		var arrow=b.preview(u,z)
		check(arrow==["射将",maxi(1,floori(charge[1]*.65)),0] and charge[2]>0 and charge[1]<strike,"护卫反击和射将折算 %d"%degree)
		print("LEVEL ",degree," vs soldiers ",versus," / ",lesser," melee gap ",melee," incoming ",hit," / ",weak_hit," duel ",strike," / ",reverse," DEF gap ",defence," guarded ",charge," shot ",arrow)
		var metrics=[strike-reverse,defence,versus,-hit,weak_hit-hit,charge[1],versus-lesser,melee]
		if prev:
			for j in metrics.size():check(metrics[j]>prev[j],"档位 %d 递增项 %d"%[degree,j])
		prev=metrics
		var hp=v.hp
		check(b.attack(u,z) and hp-v.hp==arrow[1] and u.hp==100 and u.p==a,"射将结算与预览一致 %d"%degree)
		var back=ui.Board.new(spec)
		var first=back.units[15]
		first.war=100
		first.p=a
		var victim=back.units[8]
		victim.p=z
		var before=back.army.count[8]
		var loss=back.preview(first,z)[1]
		check(back.attack(first,z) and back.army.count[8]==before-loss,"普攻击兵预览与实际相同 %d"%degree)
		back.finish()
		var soldier=back.units[8]
		var hero=back.units[15]
		soldier.p=z
		hero.p=a
		hero.war=100
		check(back.preview(soldier,a)==["伤将",hit,0] and back.attack(soldier,a) and hero.hp==100-hit,"反方士兵普攻结算 %d"%degree)
		var ai=ui.Board.new(spec)
		for i in 2000:
			if ai.winner>=0:break
			ai.brain.step(ai)
		check(ai.winner>=0 and ai.result().mode=="hex","托管可结算 %d"%degree)
	sample.erase("hex_romance")
	check(ui.Board.new(sample).romance==0,"旧战斗请求")
	for invalid in [-25,150,"100",null]:
		sample.hex_romance=invalid
		check(ui.Board.new(sample).romance==0,"非法档位回退 "+str(invalid))
	ui.command("退出")
	g.begin("shu")
	var path="user://romance-"+str(Time.get_ticks_usec())+".save"
	s.save_path=path
	check(s.state.hex_romance==50 and g.save_campaign(path),"写入战役档")
	g.romance_choice=100
	g.archives.refresh(s)
	check(g.archives.slots[0].romance==50,"档案标明原有档位")
	check(g.restore_campaign(path) and s.state.hex_romance==50,"读档不使用新选择")
	s.state.erase("hex_romance")
	check(g.save_campaign(path) and g.restore_campaign(path) and s.state.get("hex_romance",0)==0,"旧档兼容")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for degree in [0,75]:
		g.begin("shu")
		if degree:s.state.hex_romance=degree
		else:s.state.erase("hex_romance")
		var city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
		var who=city.pool.slice(0,1)
		city.pool.erase(who[0])
		var id=s.spawn(city.p,who,160,"wei","普通步兵",200)
		s.contact(s.armies[0],city.p,id)
		s.event.aids=[]
		check(g.battles.open(g,"hex") and g.rts.b.romance==degree,"正式接战读取存档设置 %d"%degree)
		g.rts.b.end(0,"测试")
		g.close_field(g.rts.b.result())
		check(g.rts==null,"接战返回战役 %d"%degree)
	print("ROMANCE checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)
