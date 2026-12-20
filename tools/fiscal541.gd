extends SceneTree

func _initialize():
	call_deferred("run")

func receipts(e,values,food=false):
	var rows={}
	for i in values.size():
		rows[i]={raw=values[i],net=values[i],loss=0}
	e.deduct(rows,rows.keys(),"raw","net","loss",200 if food else 100)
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
	var sample={}
	for i in 4:sample[i]={coin=(i+1)*100,crop=(4-i)*100,gold=0,food=0}
	e.deduct(sample,sample.keys(),"coin","gold","coin_loss",100)
	e.deduct(sample,sample.keys(),"crop","food","crop_loss",200)
	assert(sample[0].coin_loss==10 and sample[0].crop_loss==0)
	assert(sample[3].coin_loss==0 and sample[3].crop_loss==5)
	var values=[]
	for i in 40:values.append(500)
	assert(receipts(e,values)==12200)
	for delta in [[1,1],[100,30],[300,90],[500,150],[1000,650],[2000,1650]]:
		assert(receipts(e,values+[delta[0]])==12200+delta[1])
	var rng=RandomNumberGenerator.new()
	rng.seed=541
	var cases=0
	for food in [false,true]:
		for mode in 5:
			values=[]
			for n in 61:
				var before=receipts(e,values,food)
				for add in [1,5,100,500,2000,10000]:
					assert(receipts(e,values+[add],food)>before)
					cases+=1
				values.append([0,1,500,10000-n*20,rng.randi_range(0,5000)][mode])
			if mode==2:assert(receipts(e,values,food)==(22650 if food else 14800))
	print("positive marginal checks ",cases)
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
			assert("贪污" in g.hud.hint and box.size.y>=67 and box.end.x<=1440 and box.position.x>=0)
	print("PASS fiscal541")
	quit()
