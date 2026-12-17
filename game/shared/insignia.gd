extends RefCounted
# Preferences are local to the display and never enter a campaign or battle ticket.
const FILE="user://insignia.cfg"
const SWATCH=["2288ff","fa4739","ffc12b","18ca90","bd79ff","ff7caf","34dbea","e0e5eb","ff8724","85939f"]
const DEFAULT={"own":0,"enemy":1,"aid":2,"none":9,"wei":0,"shu":1,"wu":3}
static var picks=DEFAULT.duplicate()
static var independent=false
static var economy=false
static var revision=0

static func restore(path=FILE):
	var cfg=ConfigFile.new()
	cfg.load(path)
	var mode=cfg.get_value("display","independent",false)
	var quality=cfg.get_value("display","economy",false)
	independent=mode is bool and mode
	economy=quality is bool and quality
	for k in DEFAULT:
		var v=cfg.get_value("display",k,DEFAULT[k])
		picks[k]=v if v is int and v>=0 and v<SWATCH.size() else DEFAULT[k]
	revision+=1

static func save(path=FILE):
	var cfg=ConfigFile.new()
	for k in picks:cfg.set_value("display",k,picks[k])
	cfg.set_value("display","independent",independent)
	cfg.set_value("display","economy",economy)
	return cfg.save(path)

const EXTRA={"liao":"9756d8","nan":"e59b20","dong":"b83748","cao":"2669ce","shao":"db9436","shu_y":"884bc1","jian":"10916e","ce":"10916e","bei":"d85b24","biao":"28a9be","yan":"af518d","zhang":"af518d","zan":"747f95","ma":"827027","wang":"638732","li":"923849","tao":"6957b3","bu":"6957b3","lu":"638732"}
static func tint(k):
	if k in EXTRA:return Color(EXTRA[k])
	return Color(SWATCH[picks.get(k,9)])

static func color(side,player):
	if side not in EXTRA and side not in ["wei","wu","shu"]:return tint("none")
	if independent or player=="":return tint(side)
	return tint("own" if player==side else "enemy")

static func battle(factions,index):
	return tint("aid") if index==2 else color(factions[index],factions[0])
