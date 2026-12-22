extends SceneTree
# godot --headless --main-pack build/SanGuo-M5.13.1.exe -s <absolute path to this file>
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
	g.begin("dong","190")
	g.panel="选国"
	g.romance_choice=50
	check(g.battles.open(g,"hex",1),"六角演武")
	var ui=g.rts
	ui.command("计策一")
	var b=ui.b
	var u=b.units[15]
	var p=b.units[8].p
	var v=b.units[18]
	var a=b.arts
	check(u.plans==["火攻","东风"] and b.units[16].plans==["雷击","瘟疫"],"计策一配招")
	check(ui.samples[5].names[0]==["徐庶","贾诩","诸葛亮"],"计策二配招")
	ui.select(15)
	ui.command("将技")
	check(u.skill=="火攻" and p in ui.area,"选择 Q")
	var start=u.p
	click(ui,b.at(3,3),MOUSE_BUTTON_RIGHT)
	check(not u.done and not u.used and u.p==start,"误点不移动不消耗")
	ui.command("将技")
	check(not u.skill and not u.used,"取消不消耗")
	ui.command("将技")
	u.wit=100
	v.wit=99
	b.units[19].wit=78
	b.units[20].wit=94
	check(a.counter(b,u)==v and a.chance(u,v)==28.5,"全军最高智力一次判定")
	v.done=true
	v.used["离间"]=true
	check(a.counter(b,u)==v,"已行动和用完主动计策仍识破")
	v.hp=0
	check(a.counter(b,u).title=="郭嘉","首位退场自动接替")
	v.hp=100
	b.units[20].wit=79
	v.wit=79
	check(a.counter(b,u)==null,"智力不足 80 不触发")
	v.wit=80
	check(a.chance(u,a.counter(b,u))==5.,"识破下限")
	u.wit=30
	v.wit=100
	check(a.chance(u,v)==80.,"识破上限")
	u.wit=100
	var full=a.forecast(b,u,p)
	var half=a.forecast(b,u,p,true)
	var panel=ui.display_state(u,p,true)
	check("30.0%" in panel.label and "识破后" in panel.risk,"预览显示识破者及效果")
	check(full.rows.size()==3 and full.tiles.size()==7 and full.loss==405,"智力 100，火攻中心 30% 邻格 15%")
	var state=a.rng.state
	for i in 50:b.preview(u,p)
	check(a.rng.state==state and not u.used,"反复预览不抽取随机数")
	var after=force_roll(a,true,30.)
	var counts=b.army.count.duplicate()
	click(ui,p,MOUSE_BUTTON_RIGHT)
	check(a.rng.state==after and a.last.blocked and a.last.loss==half.loss,"一次施法仅抽一次，全部目标一同减半")
	for row in half.rows:check(counts[row.id]-b.army.count[row.id]==row.amount,"受击与半效预测一致 %d"%row.id)
	check(u.done and u.used=={"火攻":true} and not ui.ready(),"被识破仍消耗且锁定动作")
	ui.advance(.6,Vector2.ZERO)
	ui.command("战场换肤")
	ui.advance(3.,Vector2.ZERO)
	check(ui.ready() and ui.themes.current=="ink" and u.used.size()==1,"换肤不重算")
	b.finish()
	b.finish()
	check(a.fires[p].left==1 and b.army.count[8]<counts[8]-135,"火焰回合结算")
	ui.select(15)
	ui.command("将技")
	check(u.skill=="" and u.used.has("火攻"),"跨轮快捷键不能重复")
	u.skill="火攻"
	check(not b.attack(u,p) and not u.done,"结算层拒绝重复")
	ui.command("次计")
	var mp=b.units[1].mp
	var seed_before=a.rng.state
	check(b.attack(u,u.p) and a.wind[0]==2 and b.units[1].mp==mp+2,"第二计独立，东风即时生效")
	check(a.rng.state==seed_before and u.used.size()==2,"辅助计策不被识破")
	b.finish()
	b.finish()
	check(a.wind[0]==1 and a.fires.is_empty() and b.units[1].mp==mp+2,"东风第二轮，火势消失")
	b.finish()
	b.finish()
	check(a.wind[0]==0 and b.units[1].mp==mp,"东风到期")
	ui.command("计策一")
	check(ui.b.units[15].used.is_empty() and not ui.b.arts.last,"新战斗恢复")
	var sample=ui.samples[4]
	for name in a.RANGE:
		for blocked in [false,true]:
			var f=ui.Board.new(sample)
			var who=f.units[15]
			who.plans=[name]
			who.wit=100
			who.skill=name
			var dest=f.units[1].p if name=="救治" else who.p if name=="东风" else p
			var odds=f.arts.chance(who,f.arts.counter(f,who))
			force_roll(f.arts,blocked,odds)
			var expected=f.arts.forecast(f,who,dest,blocked and odds>0.)
			var old=f.army.count.duplicate()
			check(f.attack(who,dest) and f.arts.last.blocked==(blocked and odds>0.),name+" 判定 "+str(blocked))
			var loss=0
			for i in 14:loss+=old[i]-f.army.count[i]
			check(loss==expected.loss and who.used.has(name) and who.done,name+" 战损与次数")
			match name:
				"雷击":check(f.units[18].hp==(85 if blocked else 70),"雷击同格武将")
				"离间":check(f.aura(f.units[8])==0 and f.command_bonus(f.units[8])==0,"离间切断激励")
				"救治":check(f.army.count[1]==720 and f.units[16].hp==79,"救治恢复战损与武将")
				"水淹":check(loss==(226 if blocked else 450),"临水强化")
			f.finish()
			if name=="水淹":check(f.units[8].mp==(1 if blocked else 0),"减速一轮")
			if name=="迷阵":check(f.units[8].mp==0,"迷阵减速")
			f.finish()
			who.skill=name
			check(not f.attack(who,dest),name+" 不可跨轮重放")
	var f=ui.Board.new(sample)
	var one=f.units[15]
	var two=f.units[16]
	two.plans=["火攻","水淹"]
	one.skill="火攻"
	two.skill="火攻"
	check(f.attack(one,p) and f.attack(two,p),"同名计策不同军师独立")
	f.begin()
	two.skill="水淹"
	check(f.attack(two,p) and not f.arts.fires.has(p),"水淹灭火")
	f=ui.Board.new(sample)
	one=f.units[15]
	one.skill="火攻"
	f.land[p]="浅河"
	check(not f.attack(one,p) and not one.used,"浅水禁火")
	f.land[p]="树林"
	check(f.arts.forecast(f,one,p).burn[p]>f.arts.power(f,one),"林地增强")
	f.forts[p]=80
	check(not f.attack(one,p),"城防未破不可施放")
	f=ui.Board.new(sample)
	one=f.units[16]
	one.skill="雷击"
	f.units[18].hp=1
	var morale=f.morale(1)
	var spirit=f.units[18].spirit
	check(f.attack(one,p) and not f.units.has(18) and f.morale(1)==morale-spirit,"雷击败退移除士气")
	f=ui.Board.new(sample)
	var medic=f.units[17]
	medic.skill="救治"
	f.units[1].effects["瘟疫"]={left=2,rate=.1}
	check(f.attack(medic,f.units[1].p) and f.units[1].effects.is_empty(),"救治解疫")
	f=ui.Board.new(sample)
	f.units[8].effects["瘟疫"]={left=3,rate=.1}
	force_roll(f.arts,true,30.)
	f.arts.tick(f,1)
	check(f.army.count[8]==810 and (f.units[7].effects or f.units[9].effects),"瘟疫按当前兵力结算并传邻军")
	f.arts.tick(f,1)
	f.arts.tick(f,1)
	check(f.units[8].effects.is_empty() and f.army.count[8]==656,"瘟疫三轮结束")
	for drill in [4,5]:
		f=ui.Board.new(ui.samples[drill])
		var seen={}
		var ai_casts=0
		var unique=true
		for i in 2400:
			if f.winner>=0:break
			f.trace=[]
			f.brain.step(f)
			if not f.trace or f.trace_actor not in f.units:continue
			var who=f.units[f.trace_actor]
			if who.skill not in f.arts.RANGE or not who.done:continue
			var key=str(who.id)+who.skill
			if key in seen:unique=false
			seen[key]=true
			ai_casts+=1
		check(ai_casts>0 and unique and f.winner>=0,"托管有施法、无重复、可结算 %d"%drill)
	ui.command("计策二")
	ui.select(15)
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_W
	g._input(key)
	check(ui.b.units[15].skill=="迷阵","W 走游戏输入通道")
	key.keycode=KEY_ESCAPE
	g._input(key)
	check(not ui.b.units[15].skill and not ui.b.units[15].used,"Esc 取消不扣次数")
	key.keycode=KEY_Q
	g._input(key)
	check(ui.b.units[15].skill=="水淹","Q 走游戏输入通道")
	ui.command("退出")
	g.begin("shu")
	var s=g.sim
	var city=s.cities[s.by_id[s.cfg.starts.wei.capital]]
	var who=city.pool.slice(0,1)
	city.pool.erase(who[0])
	var foe=s.spawn(city.p,who,160,"wei","普通步兵",200)
	s.contact(s.armies[0],city.p,foe)
	s.event.aids=[]
	check(g.battles.open(g,"hex") and not g.rts.trial,"正式战役进入六角战场")
	var live=g.rts.b
	var snapshot=live.spec.duplicate(true)
	for i in 2200:
		if live.winner>=0:break
		live.brain.step(live)
	check(live.winner>=0 and live.spec==snapshot,"托管结束且请求未被计策消耗改写")
	g.close_field(live.result())
	check(g.rts==null and not s.encounter.pending,"战役结果获接受")
	print("TACTICS checks=",checks," failures=",failures)
	g.free()
	quit(1 if failures else 0)

func force_roll(arts,blocked,odds):
	if odds==0:return arts.rng.state
	var sim=RandomNumberGenerator.new()
	for i in 10000:
		sim.seed=i
		if (sim.randf()*100.<odds)==blocked:
			arts.rng.seed=i
			return sim.state
	return -1
