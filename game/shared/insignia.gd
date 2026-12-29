extends RefCounted
# Preferences are local to the display and never enter a campaign or battle ticket.
const FILE="user://insignia.cfg"
const SWATCH=["2288ff","fa4739","ffc12b","18ca90","bd79ff","ff7caf","34dbea","e0e5eb","ff8724","85939f"]
const DEFAULT={"own":0,"enemy":1,"aid":2,"none":9,"wei":0,"shu":1,"wu":3}
static var picks=DEFAULT.duplicate()
static var independent=true
static var fixed_red=false
static var economy=false
static var revision=0

static func restore(path=FILE):
	var cfg=ConfigFile.new()
	cfg.load(path)
	var mode=cfg.get_value("display","independent",true)
	var quality=cfg.get_value("display","economy",false)
	independent=mode if mode is bool else true
	fixed_red=cfg.get_value("display","fixed_red",false)==true
	economy=quality is bool and quality
	for k in DEFAULT:
		var v=cfg.get_value("display",k,DEFAULT[k])
		picks[k]=v if v is int and v>=0 and v<SWATCH.size() else DEFAULT[k]
	revision+=1

static func save(path=FILE):
	var cfg=ConfigFile.new()
	for k in picks:cfg.set_value("display",k,picks[k])
	cfg.set_value("display","independent",independent)
	cfg.set_value("display","fixed_red",fixed_red)
	cfg.set_value("display","economy",economy)
	return cfg.save(path)

# Lords who never coexist share a slot. Retain the same colors across 190 and 196.
const BANNERS=["fc3033","1976ff","ffd318","8f4cff","04a75b","00e5ee","ff8420","f447bb","f5f5ff","8c4726","25304b","a0ef20"]
const EXTRA={"dong":0,"li":0,"cao":1,"shao":2,"shu_y":3,"jian":4,"ce":4,"biao":5,
	"bei":6,"yan":7,"zhang":7,"zan":8,"ma":9,"tao":10,"bu":10,"wang":11,"lu":11,
	"liao":3,"nan":2}
const LATE=["wei","shu","wu","liao","nan"]
static func tint(k):
	if k in EXTRA and k not in LATE:return Color(BANNERS[EXTRA[k]])
	if k not in LATE:return Color(SWATCH[picks.get(k,9)])
	# Honor saved Wei/Shu/Wu choices without letting two cities share a color.
	var used=[]
	for side in LATE:
		var col=Color(BANNERS[EXTRA[side]]) if side in EXTRA else Color(SWATCH[picks[side]])
		if col in used:
			for hex in BANNERS:
				col=Color(hex)
				if col not in used:break
		if side==k:return col
		used.append(col)
	return Color(SWATCH[9])

static func preset(split):
	independent=split
	fixed_red=not split
	revision+=1

static func color(side,player):
	if side not in EXTRA and side not in ["wei","wu","shu"]:return tint("none")
	if independent or player=="":return tint(side)
	if fixed_red:return Color(SWATCH[0 if side==player else 1])
	return tint("own" if player==side else "enemy")

static func battle(factions,index):
	return tint("aid") if index==2 else color(factions[index],factions[0])
