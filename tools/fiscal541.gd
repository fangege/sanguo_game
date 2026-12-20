extends SceneTree

func _initialize():
	call_deferred("run")

func receipts(e,values,food=false):
	var rows={}
	for i in values.size():
		rows[i]={raw=values[i],net=values[i],loss=0}
	e.deduct(rows,rows.keys(),"raw","net","loss",e.FOOD_BANDS if food else e.GOLD_BANDS)
	var result=0
	for row in rows.values():
		assert(row.raw==row.net and row.loss>=0)
		result+=row.net
	return result

func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.set_process(false)
	g.begin("wei","228")
	var s=g.sim
	var e=s.economy
	for pair in [[0,0],[2000,0],[2010,1],[5000,300],[6000,500],[10000,1300],[20000,4800],[30000,9800],[40000,16300]]:
		for food in [false,true]:
			var amount=pair[0]*(2 if food else 1)
			var expected=amount-pair[1]
			assert(receipts(e,[amount],food)==expected)
			var part=int(amount/7)
			assert(receipts(e,[0,part,part,part*2,amount-part*4],food)==expected)
			assert(receipts(e,[part*2,amount-part*4,part,part,0],food)==expected)
	assert(receipts(e,[4019],true)==4019 and receipts(e,[4020],true)==4019)
	for bands in [e.GOLD_BANDS,e.FOOD_BANDS]:
		var last=0
		for n in 100001:
			var current=n-e.progressive_loss(n,bands)
			assert(current>=last and current<=last+1)
			last=current
	var values=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=541
	var cases=0
	for food in [false,true]:
		for mode in 5:
			values=[]
			for n in 61:
				var before=receipts(e,values,food)
				for add in [1,5,100,500,2000,10000]:
					var after=receipts(e,values+[add],food)
					assert(after>=before and (add==1 or after>before))
					cases+=1
				values.append([0,1,500,10000-n*20,rng.randi_range(0,5000)][mode])

	print("marginal checks ",cases)
	for year in ["190","196","228"]:
		g.begin("wei" if year=="228" else "cao",year)
		s=g.sim
		e=s.economy
		var books=e.accounts(s)
		var funds=e.funds.duplicate()
		var grain=e.grain.duplicate()
		for side in s.cfg.starts:
			var b=s.recruits.balance(s,side)
			var gold=0
			var food=0
			var coin=[]
			var crop=[]
			var exempt=[0,0]
			for c in s.cities.values():
				if c.side!=side:continue
				var row=books[c.p]
				var raw=e.raw_ledger(s,c)
				assert(row.gold==raw.gold-row.coin_loss and row.food==raw.food-row.crop_loss)
				if c.type=="city":
					coin.append(raw.coin)
					crop.append(raw.crop)
				else:
					assert(row.coin_loss==0 and row.crop_loss==0)
					exempt[0]+=raw.coin
					exempt[1]+=raw.crop
				gold+=row.gold
				food+=row.food
			assert(gold==b.net and b.gross==receipts(e,coin)+exempt[0] and b.crop==receipts(e,crop,true)+exempt[1])
			if side==s.player:
				g.hud.menu.flow(s)
				assert(g.hud.menu.net==[gold,food])
				print(year," ",g.hud.menu.fiscal)
			funds[side]=maxi(0,funds[side]+gold)
			grain[side]=maxi(0,grain[side]+food)
		e.close_books(s)
		assert(e.funds==funds and e.grain==grain)
	for style in ["classic","hero"]:
		g.styles.apply(style,false)
		g.before_map=false
		g.panel=""
		for x in [610,759]:
			g.mouse=Vector2(x,34)
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			var box=g.hud.hint_box
			print(style," ",x," ",box," ",g.hud.hint)
			assert("贪污" in g.hud.hint and "新增部分" in g.hud.hint and box.size.y>=67 and box.end.x<=1440 and box.position.x>=0)
	print("PASS fiscal541")
	quit()
