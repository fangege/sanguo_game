extends SceneTree
# Python supplies matched seed pairs. Run against an exported pack, not user saves.

var template
var rules
var s
var stats={}
const MIX=[300,900,600,800,500,300,100]
func army(n):
	var counts=[]
	var remain=n
	for base in MIX:
		var m=roundi(base*n/3500.)
		counts.append(m)
		remain-=m
	counts[1]+=remain
	return counts
func people(key):
	if key=="无将":return []
	return Array(key.split("+"))
func trial(values):
	var row=Array(values.split(","))
	var name=row[0]
	var opponent=row[1]
	var men=int(row[2])
	var other=int(row[3])
	var terrain=int(row[4])
	var key=int(row[5])
	var side=int(row[6])
	var romance=int(row[7])
	var mode=row[8]
	var req=template.duplicate(true)
	req.ground=terrain
	req.ground_seed=key
	req.waterway=false
	req.hex_romance=romance
	req.difficulty=1
	req.names=[people(name),people(opponent)]
	req.defending=bool(side)
	for i in 2:
		req.groups[i].names=req.names[i]
		req.groups[i].power=1.
		req.groups[i].mix=army(men if i==0 else other)
		for title in req.names[i]:
			if title not in stats:
				s.officer(title)
				stats[title]=s.encounter.officer(s,title,true)
			req.heroes[title]=stats[title]
	var b=rules.new(req)
	b.arts.rng.seed=key*1000+terrain
	if mode=="noarts":
		for unit in b.units.values():
			if unit.k==7 and unit.s==0:unit.plans=[]
	var steps=0
	while b.winner<0 and steps<1450:
		b.brain.step(b)
		steps+=1
	return values+",%d,%d,%d,%d"%[b.winner,b.turn,b.army.total(0),b.army.total(1)]

func _initialize():
	s=load("res://game/strategy/campaign.gd").new()
	rules=load("res://game/hex/board.gd")
	template=s.encounter.build(s,1)
	var prefix=OS.get_cmdline_user_args()[0]
	var f=FileAccess.open(prefix+".out",FileAccess.WRITE)
	var t=Time.get_ticks_msec()
	var i=0
	for line in FileAccess.get_file_as_string(prefix+".in").strip_edges().split("\n"):
		f.store_line(trial(line))
		i+=1
		if i%10==0:f.flush()
	f.close()
	print(i," games in ",Time.get_ticks_msec()-t," ms")
	quit()
