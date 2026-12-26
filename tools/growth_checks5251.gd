extends SceneTree
var checks=0
var failures=0
func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",note)

func _initialize():run.call_deferred()
func run():
	var g=load("res://game/main.gd").new()
	root.add_child(g)
	g.tests=true
	g.set_process(false)
	var s=g.sim
	var ec=s.economy
	g.begin("shu","228")
	var args=OS.get_cmdline_user_args()
	if args:
		check(s.load_game(args[0]),"load M5.25.0 fixture")
		var old=s.cities[s.home()]
		check(old.level==3 and old.pop==65000 and old.wall<=75 and old.structures.size()==4,"existing 65k city and structures")
	g.begin("shu","228")
	var c=s.cities[s.home()]
	c.focus="发展"
	var n=c.p
	var save="user://growth5251_"+str(Time.get_ticks_usec())+".test"
	for i in 5:
		c.pop=[29999,49999,69999,99999,100000][i]
		s.war.update(c)
		check(c.level==i+1 and s.war.tier(c)==i,"tier")
		check(s.Works.slots(c)==i+2 and ec.team_limit(c)==i+1,"slots")
		check(s.Works.storage(c)==[24000,36000,42000,48000,60000][i],"capacity")
		check(s.war.days(c,[1000,0,0,0,0,0,0],1000)==i+1,"siege")
		check(ec.limits(c).wall==[40,60,75,90,100][i],"wall")
		var row=ec.ledger(s,c)
		check(ec.development_hint(c,row)==("约 1 回合升"+s.war.LABEL[i+1] if i<4 else "已达最高城级"),"hint")
		row.shortage=false
		row.unpaid=false
		var stock=c.guard
		ec.collect(s,c,row)
		check(c.level==mini(5,i+2) and c.guard==stock,"promotion")
	c.structures={"民居":3,"集市":2,"水利":3,"马厩":1,"粮仓":1,"城墙":2}
	c.project={kind="校场",tier=1,days=2,left=1}
	check(s.save_game(save) and s.load_game(save),"sixth project save")
	c=s.cities[n]
	c.erase("project")
	c.structures["校场"]=1
	check(s.save_game(save) and s.load_game(save),"six completed lots")
	c=s.cities[n]
	c.pop=49999
	s.war.update(c)
	check(s.Works.occupied(c)==6 and s.Works.level(c,"校场")==0 and s.Works.level(c,"民居")==2,"downgrade")
	check(s.save_game(save) and s.load_game(save),"saved suspended lots")
	c=s.cities[n]
	c.pop=100000
	s.war.update(c)
	check(s.Works.level(c,"校场")==1 and s.Works.level(c,"民居")==3,"reactivate")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	var l=ec.ledger(s,c)
	l.stage=1
	check(ec.outlook(s,c,l).growth==0,"siege pauses population")
	l.stage=0
	l.shortage=true
	check(ec.outlook(s,c,l).growth==0,"food shortage")
	l.shortage=false
	c.focus="征兵"
	check(ec.outlook(s,c,l).growth==0,"recruitment mode")
	c.focus="发展"
	c.pop=l.z.pop-1
	check(ec.outlook(s,c,l).growth==1,"last resident")
	c.pop=l.z.pop
	check(ec.outlook(s,c,l).growth==0,"cap")
	print("CHECKS ",checks-failures,"/",checks)
	for k in ["development","blockade","city","treasury","eras","menu"]:
		var probe=load("res://game/"+k+"_test.gd").new()
		print("RUN ",k)
		await probe.check(g)
	print("DONE")
	g.queue_free()
	await process_frame
	quit(1 if failures else 0)
