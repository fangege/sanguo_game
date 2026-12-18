extends RefCounted
# Runtime objects belong to this campaign. Save IDs, never scripts or live references.
const MODES=["原版","君主性格","随机","自定义"]
const LORDS={"魏":"balanced","蜀":"ally","吴":"guard","董卓":"rush","吕布":"rush","袁绍":"rush","孙坚":"rush","孙策":"rush","孟获":"rush","孙权":"guard","刘表":"guard","公孙渊":"guard","刘备":"ally","刘璋":"ally","马腾":"ride","公孙瓒":"ride"}
const OFFICERS={"曹操":"balanced","张辽":"rush","吕布":"rush","张飞":"rush","曹仁":"guard","黄忠":"guard","马超":"ride","赵云":"ride","郭嘉":"ally","诸葛亮":"ally"}
func level(s):
	var value=s.state.get("difficulty",1)
	return value if value is int and value>=0 and value<=3 else 1

var entries={}
var diplomats={}
var economists={}
var planners={}

func _init():
	register("v1","原版","v1")
	register("balanced","均衡","balanced")
	register("rush","强攻","rush")
	register("guard","防守","guard")
	register("ally","外交","ally")
	register("ride","骑兵","ride")

func register(id,title,style,planner=null,economist=null,diplomat=null,battle_style=""):
	if not id is String or not id.is_valid_identifier() or entries.has(id) or not title is String or not title.strip_edges():return false
	if style not in ["v1","balanced","rush","guard","ally","ride"]:return false
	if battle_style=="":battle_style=style
	if battle_style not in ["v1","balanced","rush","guard","ally","ride"]:return false
	if planner!=null and (not planner is Object or not planner.has_method("propose")):return false
	if economist==null:economist=preload("res://game/strategy/economic_ai.gd").new(style)
	if diplomat==null:diplomat=preload("res://game/strategy/diplomatic_ai.gd").new(style)
	if not economist is Object or not diplomat is Object:return false
	for method in ["margin","crisis","reinforce","recruit","budget","value"]:
		if not economist.has_method(method):return false
	for method in ["score","assess","relief"]:
		if not diplomat.has_method(method):return false
	entries[id]={title=title,style=style,battle_style=battle_style}
	if planner!=null:planners[id]=planner
	economists[id]=economist
	diplomats[id]=diplomat
	return true

func profile(s,side):
	var ids=s.state.get("ai_profiles",{})
	var id=ids.get(side,"v1") if ids is Dictionary else "v1"
	return id if id in entries else "v1"

func configure(s,mode,custom={},seed_value=0):
	var ids={}
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_value
	for side in s.cfg.starts:
		var id="v1"
		if mode==1:id=LORDS.get(s.side_name(side),"balanced")
		elif mode==2:id=["balanced","rush","guard","ally","ride"][dice.randi_range(0,4)]
		elif mode==3:id=custom.get(side,"v1")
		ids[side]=id if id in entries else "v1"
	s.state.ai_profiles=ids
	s.state.ai_mode=mode

func tactics(s,side,names):
	var id=profile(s,side)
	var style=entries[id].battle_style
	var officers={}
	if s.state.get("ai_mode",0)==1:
		for n in names:
			officers[n]=OFFICERS.get(n,style)
		if names:style=officers[names.front()]
	return {style=style,officers=officers}

func propose(s,side,r,budget,standard):
	var id=profile(s,side)
	if id in planners:return planners[id].propose(s,side,r,budget)
	var proposal=standard.propose(s,side,r,budget)
	var style=entries[id].style
	if style=="v1":return proposal
	var ranked=[]
	for c in proposal.choices:
		if c.target not in s.cities or c.origin not in s.cities:continue
		var target=s.cities[c.target]
		var relief=c.goal!=c.target
		var ratio=c.men/float(maxi(1,target.guard))
		match style:
			"balanced":
				c.score+=2. if relief else minf(1.5,ratio*.5)
			"guard":
				if not relief and ratio<1.4:continue
				c.score+=10. if relief else minf(ratio,3.)
			"rush":
				if not relief:c.score+=3.+s.economy.limits(target).coin*.003
			"ally":
				if relief:c.score+=14.
				elif not s.peace.fighting(s,side,target.side):c.score-=5.
			"ride":
				var mix=s.cities[c.origin].mix
				c.score+=minf(4.,(mix[4]+mix[5])/500.)+minf(ratio,3.)
		ranked.append(c)
	ranked.sort_custom(func(a,b):return a.score>b.score)
	return {choices=ranked,status=proposal.status}
