extends SceneTree
# Run with both embedded packs and a shared, isolated XDG_DATA_HOME.
var fails=0
func check(ok,label):
	if not ok:
		fails+=1
		print("FAIL ",label)
func _initialize():
	var action=OS.get_cmdline_user_args()[0]
	var s=load("res://game/strategy/campaign.gd").new()
	for player in [false,true]:
		var path="user://anding5275-"+str(player)+".save"
		var side="ma" if player else "yan"
		var foe="yan" if player else "ma"
		s.reset("ma","190")
		var p=s.idx([28,13])
		var bank=s.idx([28,15])
		if action=="load":
			if not s.load_game(path):
				check(false,"read earlier build")
				continue
			var c=s.cities[p]
			var a=s.armies[s.state.next-1]
			check(not s.war.current(s,c) and not c.has("siege_food") and not c.has("besieger") and not a.has("block"),"release incomplete siege")
			check(c.wall==40 and c.grain==8000 and a.men==1800,"wall, food and army preserved")
			check(a.get("returning",false) if not player else a.mode=="返航","withdraw")
			s.war.process_ready(s)
			check(not s.event and not a.has("block"),"no pending attack")
			print("LOAD player=",player," ",a.mode," grain=",c.grain," wall=",c.wall)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			continue
		var c=s.cities[p]
		c.side=foe
		c.wall=40
		c.guard=500
		s.corps.sync(c)
		c.grain=8000
		if action=="old":s.state.fords[bank].side=side
		else:check(bank not in s.state.fords,"public bank")
		var name=s.cities[s.by_id[s.cfg.starts[side].capital]].pool.pop_back()
		var a=s.armies[s.spawn(bank,[name],1800,side,"普通步兵",90000)]
		a.mix=[1800,0,0,0,0,0,0]
		check(s.corps.total(s.corps.allocate(s,a.names,a.mix,a.men))==1800,"within command capacity")
		if player:
			check(s.command(a,p),"order")
		else:
			a.objective=p
			a.path=s.path(bank,p,side,a.mix)
		for i in 80:
			if player:s.play_step(.125,"player")
			else:s.regent.move(s,a,.125)
			if s.event.get("kind")=="宣战":
				check(not a.has("block"),"no siege before confirmation")
				s.answer_conflict(action!="decline")
				if action=="decline":break
			if a.has("block"):break
		if action=="decline" and player:
			check(not s.event and not a.has("block") and not c.has("besieger") and c.grain==8000,"decline war")
			continue
		check(a.has("block"),"siege")
		print("ARRIVE player=",player," tile=",a.p," port=",a.port," land=",a.p in s.links[p]," wall=",c.wall)
		if action=="old":
			check(a.p==bank and s.save_game(path),"reproduce and save")
		else:
			check(a.p==s.idx([27,13]) and a.port<0 and a.pos==s.point(a.p),"on north shore")
		s.war.tick(s)
		check(a.get("elapsed",-1)==0 and c.wall==40,"arrival")
		s.war.tick(s)
		check(c.wall==38 and (not player or a.elapsed==1),"first full turn")
		print("AFTER player=",player," wall=",c.wall," prompt=",s.event.get("kind",""))
	print("ANDING ",action," failed=",fails)
	quit(1 if fails else 0)
