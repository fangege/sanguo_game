extends SceneTree
# Write the old fixture on 5.37.9 first, using the same isolated user directory.
const FEES=[[40,40,50,80,150,200],[36,36,45,72,135,180],[32,32,40,64,120,160]]
const ALL=[0,100,100,100,100,100,100]
const FILE="user://schools-5379.save"
var checks=0
var failures=0
var s
var c
var d
var g
var ui
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func setup():
	c=s.cities[s.home()]
	c.structures={"校场":1,"马厩":2,"器械坊":3}
	c.guard=2500
	c.mix=[2500,0,0,0,0,0,0]
	c.material=[750,1000,2000]
	c.grain=12000
	s.economy.funds[s.player]=50000
func grades():
	check(s.Works.ceiling(c)==3,"capital")
	for i in [1,2,3]:
		for j in [1,2,3]:
			for m in [1,2,3]:
				c.structures={"校场":i,"马厩":j,"器械坊":m}
				var levels=[0,i,i,i,j,j,m]
				var gold=0
				for k in range(1,7):
					var cost=FEES[levels[k]-1][k-1]
					gold+=cost
					check(d.per_hundred(c,k)==cost,"local rate")
					for cash in [0,1,cost-1,cost,cost+1]:
						s.economy.funds[s.player]=cash
						var plan=s.corps.ZERO.duplicate()
						var n=d.maximum(s,c,plan,k)
						check(n==floori(cash*100./cost),"cash ceiling")
						plan[k]=n
						if n:check(not d.quote(s,c,plan).reason,"affordable")
						plan[k]+=1
						check(d.quote(s,c,plan).reason=="国库金钱不足","one above")
				s.economy.funds[s.player]=gold
				var q=d.quote(s,c,ALL)
				check(not q.reason and q.gold==gold and q.saved==560-gold and q.materials==[200,250,470],"mixed")
				var partial=ALL.duplicate()
				partial[5]=0
				check(d.maximum(s,c,partial,5)==100,"shared budget")
	setup()
	var w=s.Works
	check(w.order(s,c,s.player,"马厩"),"order")
	check(d.per_hundred(c,5)==135,"under construction")
	for day in c.project.days:w.tick(s)
	check(d.per_hundred(c,5)==120,"completion")
	var prev=c.pop
	c.pop=40000
	check(d.per_hundred(c,5)==135,"temporary downgrade")
	c.pop=29000
	check(d.per_hundred(c,5)==150 and d.discount(c,6)==0 and not d.maximum(s,c,s.corps.ZERO,6),"inactive")
	c.pop=prev
	check(d.per_hundred(c,5)==120,"restored")
	s.economy.funds[s.player]=120
	var heavy=[0,0,0,0,0,100,0]
	check(not d.quote(s,c,heavy).reason,"quote")
	c.structures["马厩"]=2
	check(d.convert(s,c,heavy).reason=="国库金钱不足" and c.mix[5]==0 and c.material==[750,1000,2000] and s.economy.funds[s.player]==120,"recheck")
	c.structures["马厩"]=3
	check(not d.convert(s,c,heavy).reason and s.economy.funds[s.player]==0 and c.material==[650,880,2000],"debit")
	check(not d.convert(s,c,heavy,true).reason and s.economy.funds[s.player]==0 and c.material==[700,940,2000],"refund")
	var other=s.cities[s.by_id[s.cfg.starts.shu.capital]]
	other.structures={"马厩":3}
	other.mix=[500,0,0,0,0,0,0]
	other.guard=500
	other.material=[500,500,500]
	s.economy.funds[other.side]=1120
	check(d.train(s,other,5,200,1000)==100 and s.economy.funds[other.side]==1000 and other.material==[400,380,500],"AI respects reserve")
func click(key):
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	var buttons=g.hud.buttons.filter(func(b):return b[1]==key)
	check(buttons.size()==1,key)
	if not buttons:return
	var p=buttons[0][0].get_center()
	if g.mobile.enabled:
		if g.mobile.detail:p=p*g.mobile.scale+g.mobile.offset
		g.mobile.tap(g,p,false)
	else:ui.click(g,p)
	await process_frame
func screens():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	s=g.sim
	ui=load("res://game/controls_test.gd").new()
	for style in [["hero","follow"],["classic","follow"],["classic","hero"],["hero","classic"]]:
		g.styles.apply(style[0],false)
		g.hud.menu.art.select(g.hud,style[1])
		if style[1]=="classic":g.hud.menu.art.icons=null
		for mobile in [false,true]:
			g.mobile.enabled=mobile
			setup()
			c.structures["马厩"]=3
			s.economy.funds[s.player]=120
			g.open_city(c.p)
			if not mobile:
				await click("城市建设")
				for k in d.SCHOOLS:await click("建筑/"+k)
				await click("关闭")
			await click("预备兵")
			await click("最多/5")
			check(g.layout.pending[5]==100 and s.economy.funds[s.player]==120,"max preview")
			await click("确认转兵")
			check(c.mix[5]==100 and s.economy.funds[s.player]==0,"paid")
			await click("返回")
			g.action("关闭")
	g.queue_free()
	await process_frame
func run():
	s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228",true,false)
	d=s.corps.Drill
	if OS.get_cmdline_user_args().has("write"):
		setup()
		check(s.save_game(FILE),"old fixture")
	else:
		check(s.load_game(FILE),"old save")
		c=s.cities[s.home()]
		check(d.quote(s,c,ALL).gold==497 and s.economy.funds[s.player]==50000,"old save price")
		grades()
		await screens()
	print("DISCOUNT checks=",checks," failed=",failures)
	quit(int(failures>0))
