extends SceneTree
const Board=preload("res://game/hex/board.gd")
var driver=preload("res://game/controls_test.gd").new()
var checks=0
var failures=0
var g
var s
var c
var a
var aid

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func _initialize():
	run.call_deferred()

func setup():
	g.begin("cao","190")
	s=g.sim
	s.rng.seed=5165
	c=s.cities[s.home()]
	for t in s.armies.values():
		t.p=c.p
		t.pos=s.point(c.p)
		t.station=c.p
		s.stop(t)
	for n in ["许褚","董卓","华雄","吕布","张飞","郭嘉","关羽","赵云","荀彧","张辽","周瑜","贾诩","马超","孙坚"]:
		s.officer(n)
	for n in ["荀彧","张辽","周瑜","贾诩","马超","孙坚","张飞","郭嘉","关羽","赵云"]:c.pool.append(n)
	s.heroes["赵云"].injury=2
	s.heroes["孙坚"].status="被俘"
	s.heroes["荀彧"].status="流亡"
	s.heroes["周瑜"].status="阵亡"
	s.heroes["郭嘉"].wit=110
	for n in ["关羽","张飞"]:
		s.heroes[n].war=110
		s.heroes[n].lead=100
	var near=s.links[c.p].filter(func(p):return s.legal(p) and not p in s.cities and not s.edge(c.p,p) in s.crossings)
	a=s.armies[s.spawn(near[0],["董卓","华雄","吕布"],8000,"dong","普通步兵",100000)]
	aid=s.armies[s.spawn(near[1],["许褚"],900,"cao","普通步兵",2000)]
	check(s.regent.offer(s,a,c.p),"offered")
	s.muster.scan(s,s.event)
	for r in s.event.aids:r.on=not r.town and r.key==aid.id

func hit(k):
	await driver.draw(g)
	var rows=g.hud.buttons.filter(func(b):return b[1]==k)
	check(rows.size()==1,"button "+k)
	if not rows:return
	var rect=rows[0][0]
	check(Rect2(0,0,1440,810).encloses(rect),"bounds "+k)
	check(g.hud.buttons.all(func(b):return b[1]==k or not b[0].intersects(rect)),"overlap "+k)
	driver.click(g,rect.get_center())

func panel():
	setup()
	var e=s.event
	var before=e.left.duplicate()
	var stock=[c.pool.duplicate(),c.guard,s.armies[0].names.duplicate(),s.armies[1].men]
	var sources=s.muster.choices(s,c)
	check(sources.size()==9 and "陈宫" not in sources and "许褚" not in sources,"eligible sources")
	check(["周瑜","赵云","孙坚","荀彧"].all(func(n):return not n in sources),"health")
	check(before==["曹操","夏侯惇","夏侯渊","陈宫"],"current roster retained")
	check(not s.muster.choose(s,["曹操","曹操","张飞"]),"duplicates")
	check(not s.muster.choose(s,["曹操","陈宫","张飞"]),"locked governor")
	check(not s.muster.choose(s,["曹操","许褚","张飞"]),"outside aid")
	check(not s.muster.choose(s,["曹操","张飞"]),"partial lineup")
	var force=e.force_left
	await hit("守城选将")
	await hit("推荐守将")
	check(e.defense_picker.slots==["关羽","张飞","郭嘉"] and e.left==before,"staged recommendation")
	driver.key(g,KEY_ESCAPE)
	check(not e.has("defense_picker") and e.left==before and e.force_left==force,"cancel")
	await hit("推荐守将")
	check(e.left==["关羽","张飞","郭嘉","陈宫"] and e.force_left!=force and e.rank==3,"one click and new forecast")
	await hit("守城选将")
	await hit("守位/1")
	await hit("选将下一页")
	await hit("替将/夏侯渊")
	check(e.defense_picker.slots==["关羽","夏侯渊","郭嘉"],"replace on second page")
	await hit("确认选将")
	var chosen=["关羽","夏侯渊","郭嘉","陈宫"]
	check(e.left==chosen and not e.has("defense_picker"),"commit")
	check(stock==[c.pool,c.guard,s.armies[0].names,s.armies[1].men],"no transfer")
	var post=s.muster.defense(s,c)
	var line=s.economy.line(s,post)
	check(post.roster==chosen and e.force_left==line.power and e.plan==line.plan,"strategic calculation")
	check(e.aids.any(func(r):return r.on and r.key==aid.id),"aid preserved")
	for n in ["郭嘉","夏侯惇"]:
		s.heroes[n].loadout[1]=s.armory.create(s.state,"木甲",0)
	var spec=s.encounter.build(s)
	var b=Board.new(spec)
	check(spec.groups[0].names==chosen and b.army.total(0)==10867,"roster and headcount")
	check(b.units[21].title=="陈宫" and b.units[16].title=="夏侯渊" and b.units[17].plans.size()==2,"hex officers")
	check(not s.muster.can_choose(s) and not s.muster.choose(s,before.slice(0,3)),"locked during battle")
	b.lose(1,"撤围")
	check(s.encounter.accept(s,b.result(),"hex"),"accepted")
	check(s.event.left==chosen and "曹操" in s.event.left_bench and "郭嘉" not in s.event.left_bench,"report")
	check(s.heroes["郭嘉"].loadout[1].left==2 and s.heroes["夏侯惇"].loadout[1].left==3,"wear only on active officer")
	check(not s.muster.can_choose(s) and s.muster.defense(s,c).roster==before,"single battle only")

func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for theme in g.styles.themes:
		g.hud.menu.art.select(g.hud,theme)
		await panel()
		print("tested ",theme)
	setup()
	var choices=s.muster.choices(s,c)
	check(s.muster.choose(s,s.muster.recommend(s,choices)),"automatic setup")
	check(s.resolve() and s.event.left==["关羽","张飞","郭嘉","陈宫"],"auto report")
	setup()
	s.event.sortie=true
	check(not s.muster.can_choose(s),"sortie")
	s.event.sortie=false
	s.event.protect=false
	check(not s.muster.can_choose(s),"attacker")
	s.event={}
	s.heroes[c.gov].injury=1
	c.pool=[c.gov]
	for t in s.muster.teams(s,c):t.erase("station")
	check(s.regent.offer(s,a,c.p) and s.event.left.is_empty(),"no eligible officer")
	await hit("守城选将")
	await driver.draw(g)
	check(g.hud.buttons.all(func(r):return r[1]!="推荐守将"),"empty recommendation disabled")
	driver.key(g,KEY_ENTER)
	check(not s.event.has("defense_picker") and not s.event.left,"empty confirmed")
	setup()
	s.event={}
	s.player="dong"
	var ai=s.muster.defense(s,c)
	check(ai.roster==["关羽","张飞","郭嘉","陈宫"],"AI recommendation across teams")
	var pool=s.muster.choices(s,c)
	for n in pool:
		s.heroes[n].wit=60
	s.heroes["关羽"].wit=69
	s.heroes["郭嘉"].war=15
	check("郭嘉" not in s.muster.recommend(s,pool),"three combat officers without adviser")
	s.heroes["郭嘉"].wit=70
	check("郭嘉" in s.muster.recommend(s,pool),"adviser threshold")
	s.player="cao"
	for t in s.muster.teams(s,c):t.erase("station")
	s.armies.erase(aid.id)
	c.pool=[c.gov,"张辽","马超","张飞","郭嘉","关羽"]
	check(s.regent.offer(s,a,c.p),"guard only")
	check(s.muster.choose(s,["马超","张辽","郭嘉"]),"choose no posted team")
	var spec=s.encounter.build(s)
	check(spec.odds.has("lines") and spec.odds.lines.all(func(w):return w.names==["马超","张辽","郭嘉","陈宫"]),"automatic waves")
	print("Pick checks=",checks," failures=",failures)
	quit(1 if failures else 0)
