extends SceneTree
# Run against the exported game with an isolated user data directory.
var g
var s
var fails=0
var checks=0
var post_battle_reserve=0
var path="user://siege5252_"+str(Time.get_ticks_usec())+".test"
func verify(ok,label):
	checks+=1
	if not ok:
		fails+=1
		print("FAIL ",label)
func _initialize():run.call_deferred()

func setup(n,guard,fog=false,id="cd"):
	g.begin("shu","228")
	s=g.sim
	s.scouting.clear()
	seed(618)
	s.rng.seed=618
	s.state.fog=fog
	var c=s.cities[s.by_id[id]]
	var src=s.cities[s.by_id.n8]
	var names=src.pool.slice(0,3)
	var route=s.path(src.p,c.p,src.side)
	var mix=s.corps.plan(s,src,null,names,n)
	mix=s.regent.difficulty.prepare_siege(s,src,names,mix)
	verify(not s.corps.issue(s,names,mix,src.mix) and s.corps.total(mix)==n,"valid attacker")
	var a=s.armies[s.spawn(route[-2],names,n,"wei","普通步兵",s.economy.provisions(n,mix))]
	src.mix=s.corps.add(src.mix,mix,-1)
	src.pool=src.pool.slice(3)
	src.gov=""
	src.guard-=n
	a.mix=mix
	a.objective=c.p
	a.origin=src.p
	a.path=[c.p]
	a.mode="进攻"+c.title
	a.departure=s.state.day
	c.guard=guard
	c.mix=s.corps.portion(s.corps.limits(c),guard)
	s.declare(a.side,a.p,true)
	s.sight.refresh(s)
	s.regent.move(s,a,.05)
	verify(is_same(s.war.current(s,c),a),"begin enemy siege")
	s.war.tick(s)
	verify(a.elapsed==0,"arrival")
	return [a,c,route[-3]]

func play():
	verify(s.event.get("kind")=="提示","battle prompt")
	g.action("六角战场")
	var b=g.rts.b
	verify(not b.spec.siege,"field scenario")
	for i in 2000:
		if b.winner>=0:break
		b.brain.step(b)
	verify(b.winner==1,"player defeat")
	var r=b.result()
	g.rts.command("完成")
	verify(s.event.get("kind")=="战报" and not s.event.win,"report complete")
	g.action("返回地图")
	verify(not s.event,"no second settlement on close")
	return s.corps.total(r.survivors[-2])

func relief(n,fog):
	var pair=setup(n,6500,fog)
	var a=pair[0]
	var c=pair[1]
	var uid=a.id
	var pos=a.p
	s.war.tick(s)
	var home=s.cities[s.by_id.n4]
	var name=home.pool.pop_back()
	var mix=s.corps.plan(s,home,null,[name],500)
	var team=s.armies[s.spawn(pair[2],[name],500,s.player,"普通步兵",3000)]
	team.mix=mix
	home.mix=s.corps.add(home.mix,mix,-1)
	home.guard-=500
	verify(s.travel([team.id],c.p) and team.mode=="解围" and team.target==uid,"relief order")
	s.play_step(.125,"player")
	var left=play()
	verify(uid in s.armies and a.men==left and a.p==pos and c.side==s.player and s.sight.army(s,a),"surviving besieger")
	print("RELIEF ",n," -> ",left," fog=",fog," ",a.mode," route=",a.path.size())
	if n>4000:
		verify(is_same(s.war.current(s,c),a) and a.elapsed==1,"hold siege")
		return
	verify(left<3250 and not s.war.current(s,c) and a.get("returning",false),"lift and leave")
	verify(a.path.size()>0 and s.enemy(a.p)==uid,"pursuit")
	if not a.path:return
	var dest=a.path.back()
	s.regent.move(s,a,.125)
	verify(a.id in s.armies and a.p==pos and a.pos!=s.point(pos),"walk rather than teleport")
	verify(s.save_game(path) and s.load_game(path),"save returning")
	a=s.armies[uid]
	verify(a.returning and a.objective==dest and a.men==left,"restore march")
	var moved=0
	for i in 3000:
		if uid not in s.armies or s.stationed(a) or s.event:break
		var prev=a.p
		if a.get("landed",-1)==s.state.day:s.state.day+=1
		s.regent.move(s,a,.125)
		if a.p!=prev:moved+=1
	verify(moved>0 and a.p==dest and (uid not in s.armies or s.stationed(a)),"return via path")
	print("ARRIVE ",moved," steps, ",a.p," / ",dest)

func sortie(post,fog):
	var pair=setup(5000,500,fog)
	var a=pair[0]
	var c=pair[1]
	var uid=a.id
	if post:
		var team=s.armies[s.spawn(c.p,[c.pool.pop_back()],600,s.player,"普通步兵",2000)]
		team.station=c.p
		team.mix=[600,0,0,0,0,0,0]
	s.war.tick(s)
	g.open_city(c.p)
	g.action("守军出击")
	var left=play()
	verify(a.id in s.armies and a.men==left and c.wall==98 and c.guard==0 and c.side=="shu" and is_same(s.war.current(s,c),a),"sortie still besieged")
	print("SORTIE ",left," post=",post," fog=",fog," wall=",c.wall," phase=",a.get("wall_phase",false))
	if post:
		verify(not a.has("wall_phase") and s.muster.strength_at(s,c)==600,"posted defense")
		return
	verify(s.save_game(path) and s.load_game(path),"save siege")
	a=s.armies[uid]
	c=s.cities[c.p]
	verify(a.wall_phase and a.elapsed==1 and s.war.current(s,c)==a,"load siege")
	var ticks=1
	while c.side=="shu" and ticks<20:
		var w=c.wall
		s.war.launch(s,a)
		s.war.process_ready(s)
		verify(c.wall==w and not s.event and s.war.current(s,c)==a,"no free damage")
		ticks+=1
		s.war.tick(s)
		if c.wall>0 or ticks<5:verify(c.side=="shu" and not s.event,"unbreached wall")
		if s.event:break
	print("CAPTURE ",ticks," wall=",c.wall," guard=",c.guard," stationed=",s.stationed(a))
	verify(c.side=="wei" and c.wall==0 and ticks>=5 and s.event.get("kind")=="战报","breach")
	verify(s.armies.has(uid) and s.stationed(a) and a.men==left and s.muster.strength_at(s,c)==left,"identity and count")
	verify(c.guard==0 and a.names.all(func(n):return n not in c.pool),"no double counting")
	g.action("返回地图")
	verify(s.save_game(path) and s.load_game(path) and s.stationed(s.armies[uid]),"save occupied")

func extra():
	var pair=setup(5000,500,false,"zt")
	var a=pair[0]
	var c=pair[1]
	s.war.tick(s)
	var left=play_siege()
	verify(c.side=="wei" and a.id in s.armies and s.stationed(a) and left==a.men,"captured village")
	verify(a.men>s.economy.limits(c).guard and s.muster.strength_at(s,c)==a.men+post_battle_reserve and c.guard==post_battle_reserve,"no truncation")
	print("VILLAGE ",left," reserve ",post_battle_reserve," capacity=",s.economy.limits(c).guard)
	pair=setup(5000,500)
	a=pair[0]
	c=pair[1]
	a.grain=0
	s.war.tick(s)
	verify(not s.war.current(s,c) and a.id in s.armies and a.returning,"starved")
	var pos=a.pos
	s.regent.move(s,a,.125)
	verify(a.pos!=pos and a.id in s.armies,"starved army moves")
func play_siege():
	g.action("六角战场")
	var b=g.rts.b
	verify(b.spec.siege and b.spec.defending,"siege scenario")
	for i in 2000:
		if b.winner>=0:break
		b.brain.step(b)
	verify(b.winner==1,"siege defeat")
	var result=b.result()
	var left=s.corps.total(result.survivors[-2])
	g.rts.command("完成")
	# The village can independently receive captured troops after a rout.
	# Require both amounts to agree with the battle record before closing it.
	var capture=s.event.get("surrender",{})
	post_battle_reserve=capture.get("reserve",0)
	var total=0
	for mix in result.get("captured",{}).values():total+=s.corps.total(mix)
	verify(total==capture.get("total",0) and total==post_battle_reserve+capture.get("dismissed",0),"prisoner manifest")
	verify(post_battle_reserve==s.corps.total(capture.get("reserve_mix",s.corps.ZERO)),"reserve breakdown")
	g.action("返回地图")
	return left
func run():
	g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	for fog in [false,true]:
		relief(3250,fog)
		await process_frame
		relief(5000,fog)
		await process_frame
		sortie(false,fog)
		await process_frame
	sortie(true,false)
	await process_frame
	extra()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("CHECKS ",checks-fails,"/",checks)
	g.queue_free()
	await process_frame
	quit(1 if fails else 0)
