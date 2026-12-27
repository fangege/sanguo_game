extends SceneTree
# Headless integration test. Isolate XDG_DATA_HOME when running outside the editor.
var g
var tests
var checks=0
var failed=0
func _initialize():go.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label)
func press(key):
	await tests.draw(g)
	for row in g.hud.buttons:
		if row[1]==key:
			tests.click(g,row[0].get_center())
			return
	check(false,"missing "+key)
func go():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	g.begin("wei","228")
	tests=load("res://game/controls_test.gd").new()
	var s=g.sim
	var f=s.freight
	var h=s.home()
	var dp=-1
	for d in s.cities.values():
		if d.title=="宛城":h=d.p
		if d.title=="北海":dp=d.p
	var a=s.cities[h]
	var b=s.cities[dp]
	for c in [a,b]:
		c.pop=60000
		c.guard=0
		c.grain=0
		c.material=[0,0,0]
	a.material=[500,1500,1500]
	a.guard=2000
	a.grain=15000
	s.economy.funds[s.player]=20000
	var batch=[100,500,500,500,1000]
	var before=f.assets(a)
	var id=f.dispatch(s,s.player,h,dp,batch)
	var t=f.find(s,id)
	if not t:
		print("FAIL dispatch ",s.note)
		quit(1)
		return
	check(not f.destroy(s,id),"safe origin")
	f.advance(s)
	check(t.p!=h and t.node<f.SEA,"road")
	var stock=f.assets(a)
	check(not f.unload(s,t) and f.assets(b)==f.EMPTY and f.find(s,id)==t,"no remote unload")
	f.advance(s)
	check(t.node>=f.SEA,"afloat")
	var pos=t.node
	var paid=t.paid
	g.panel=""
	g.action("运队/"+str(id))
	await press("运召回")
	check(f.find(s,id)==t and t.status=="返程" and t.node==pos and t.dest==h and t.path.size()>0,"recall orders")
	check(f.assets(a)==stock and f.incoming(s,h)==batch and f.incoming(s,dp)==f.EMPTY,"reserved but not returned")
	check(not f.unload(s,t) and f.assets(a)==stock,"offshore recall cannot credit")
	var forecast=f.estimate(t.node,t.path,batch)
	print("RETURN from ",pos," days ",forecast.days," cost ",forecast.cost)
	check(forecast.days>0,"positive duration")
	g.action("关闭")
	check(s.save_game("user://return5261.sav") and s.load_game("user://return5261.sav"),"reload")
	a=s.cities[h]
	b=s.cities[dp]
	t=f.find(s,id)
	check(t and t.node==pos and t.dest==h and t.paid==paid,"persist return")
	for i in forecast.days:
		f.advance(s)
		if i<forecast.days-1:check(f.assets(a)==stock and f.find(s,id)==t,"not yet home")
	check(t.node==h and not f.find(s,id) and f.assets(a)==before and f.assets(b)==f.EMPTY,"whole delivery at home")
	check(t.paid==paid+forecast.cost,"return charged")
	check(not f.unload(s,t) and f.assets(a)==before,"no replay at home")
	for at_sea in [false,true]:
		id=f.dispatch(s,s.player,h,dp,batch)
		t=f.find(s,id)
		f.advance(s)
		if at_sea:f.advance(s)
		check((t.node>=f.SEA)==at_sea,"location")
		var team=f.dispatch(s,s.player,h,dp,[0,0,0,0,1000])
		check(team>id,"independent team")
		var balances=[f.assets(a),f.assets(b),a.pop,b.pop,s.economy.funds[s.player]]
		g.panel=""
		g.action("运队/"+str(id))
		g.action("运确认销毁")
		check(f.find(s,id)==t,"no unprompted destroy")
		await press("运销毁")
		check(g.freight_panel.mode=="销毁确认" and f.find(s,id)==t,"confirmation first")
		await press("运保留")
		check(g.freight_panel.mode=="详情" and f.find(s,id)==t,"cancel")
		await press("运销毁")
		tests.key(g,KEY_ESCAPE)
		check(g.freight_panel.mode=="详情" and f.find(s,id)==t,"escape")
		await press("运销毁")
		await press("运确认销毁")
		await tests.draw(g)
		check(not f.find(s,id) and not g.world.freight_view.fleet.has(id),"convoy and model gone")
		check(f.find(s,team) and f.incoming(s,dp)==[0,0,0,0,1000],"only selected convoy gone")
		check([f.assets(a),f.assets(b),a.pop,b.pop,s.economy.funds[s.player]]==balances,"no refunds to stock, population or money")
		check(not f.destroy(s,id) and not f.redirect(s,id,h),"cannot revive")
		check(f.redirect(s,team,h) and not f.find(s,team),"other convoy can unload")
		f.advance(s)
		check(s.economy.funds[s.player]==balances[4],"no more fees")
		g.action("关闭")
	id=f.dispatch(s,s.player,h,dp,batch)
	t=f.find(s,id)
	f.advance(s)
	b.side="wu"
	a.side="wu"
	f.advance(s)
	check(t.status=="终点失守" and not f.redirect(s,id,h),"blocked and origin lost")
	check(f.destroy(s,id) and f.assets(b)==f.EMPTY and not s.state.convoys,"enemy receives nothing")
	check(s.save_game("user://lost5261.sav") and s.load_game("user://lost5261.sav") and not f.find(s,id),"destruction persists")
	print("RETURN checks=",checks," failed=",failed)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
