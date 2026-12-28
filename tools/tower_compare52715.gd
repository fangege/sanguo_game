extends SceneTree
# Run each pairing on the exact game pack. No changes to Brain or Board.
func _initialize():
	var args=OS.get_cmdline_user_args()
	var s=load("res://game/strategy/campaign.gd").new()
	var Board=load("res://game/hex/board.gd")
	s.reset("wei","228")
	var invalid=0
	var wall_points=[0,40,60,75,90,100]
	var shard=int(args[0])
	var count=int(args[1])
	for replica in range(int(args[2]),int(args[3])):
		for level in [3,4,5]:
			for ground in 4:
				for mode in [3,4]:
					var case_id=replica*24+(level-3)*8+ground*2+mode-3
					for difficulty in 3:
						if args[4]=="same" and difficulty==1:continue
						var defense=difficulty if args[4]=="same" else 1
						for tower in 4:
							var ticket=case_id*12+difficulty*4+tower
							if (case_id*7+difficulty*3+tower)%count!=shard:continue
							var trial_seed=52714000+case_id
							seed(trial_seed)
							var spec=s.encounter.build(s,mode)
							if replica>=2:
								var lineup=[["关羽","黄忠","庞统"],["孙策","太史慈","周瑜"]] if replica==2 else [["魏延","赵云","姜维"],["张辽","徐晃","司马懿"]]
								spec.names=lineup
								spec.heroes={}
								for side in 2:
									spec.groups[side].names=lineup[side]
									spec.groups[side].power=1.44
									for n in lineup[side]:
										assert(s.heroes.has(n))
										spec.heroes[n]=s.encounter.officer(s,n,true)
							spec.practice=false
							spec.ticket=ticket+1
							spec.city_level=level
							spec.wall=wall_points[level]
							spec.gate_hp=550.+9.*spec.wall
							spec.ground=ground
							spec.ground_seed=371+47*replica+level*13
							spec.tower_level=tower
							spec.difficulty=difficulty
							var b=Board.new(spec)
							# Stratagems has its own randomized RNG. Pair rolls across all builds.
							b.arts.rng.seed=trial_seed
							var shots=0
							var last=0
							var damage=0
							var att=b.army.attacker
							var ok=b.army.total(att)==3500 and b.army.total(1-att)==3500 and b.tower_ready()==(tower>0)
							var first_breach=0
							for step in 2000:
								if b.winner>=0:break
								b.spec.difficulty=difficulty if b.phase==att else defense
								b.brain.step(b)
								if first_breach==0 and b.breached():first_breach=b.turn
								if b.volley.get("turn",0)>last:
									if not b.tower_ready() or b.phase==att:ok=false
									last=b.volley.turn
									shots+=1
									damage+=b.volley.hit
							if b.winner<0 or shots>b.turn or not s.encounter.checked_result(spec,b.result(),"hex"):ok=false
							if not ok:invalid+=1
							print("ROW ",case_id," ",level," ",ground," ",mode," ",spec.ground_seed," ",trial_seed," ",difficulty," ",defense," ",tower," ",int(b.winner==att)," ",b.turn," ",shots," ",damage," ",int(tower>0 and not b.tower_ready())," ",first_breach," ",int(ok))
	print("END ",shard," ",invalid)
	quit(1 if invalid else 0)
