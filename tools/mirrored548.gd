extends SceneTree
const RTS=preload("res://game/battle/skirmish.gd")
func _initialize():
	var s=load("res://game/strategy/campaign.gd").new()
	s.reset("wei","228")
	for n in [3500,5600,7000]:
		for k in [5,4,1,6]:
			var r=s.encounter.build(s,4)
			if "troops" in OS.get_cmdline_user_args():
				for g in r.groups:g.names=[]
				r.groups[0].mix=RTS.Protocol.portion(r.groups[0].mix,1750)
			var mix=[0,0,0,0,0,0,0]
			mix[k]=n
			if k==6:mix=[0,3,3,2,0,1,1].map(func(v):return v*n/10)
			r.groups[1].mix=mix
			for g in r.groups:g.power=1.
			seed(548)
			var rt=RTS.new()
			rt.setup(r)
			rt.command(rt.own(),"guard")
			if "bots" in OS.get_cmdline_user_args() or "troops" in OS.get_cmdline_user_args():
				# Use the allied AI path, keeping player main-army slots for settlement.
				for u in rt.units:
					if u.side==0:
						u.allied=true
						u.mode="guard"
						u.goal=u.p
						if u.role==1:
							u.p.x=rt.barrier-(4.+u.id%3)
							u.goal=u.p
			for i in 7201:
				if rt.result:break
				rt.step(1./30.)
			assert(rt.result)
			print("ATT ",n," ",k," ",rt.breached," ",not rt.result.win," ",rt.result.seconds," ",rt.result.kill)
	print("PASS mirrored548")
	quit()
