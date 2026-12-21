extends RefCounted
const Profile=preload("res://game/shared/profile.gd")
const SOURCE="res://data/map_styles.json"
const RENDERERS={
	"scroll":preload("res://game/themes/scroll/renderer.gd"),
	"jade":preload("res://game/themes/jade/renderer.gd"),
	"standard":preload("res://game/themes/standard_renderer.gd"),
	"hero":preload("res://game/themes/hero_renderer.gd")
}
var entries={}
func _init():
	var source=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	for id in source:
		if Profile.lite and id!=Profile.WEB_THEME:continue
		var pack=source[id].duplicate(true)
		if not pack.has("renderer"):pack.renderer="standard"
		if pack.renderer in RENDERERS:entries[id]=pack

static func renderer(pack):
	return RENDERERS.get(pack.get("renderer","standard"),RENDERERS.standard).new()

# Register a palette inheriting a trusted renderer. Resource paths stay inside themes/.
func register(id,parent,title,patch):
	if not id is String or not id.is_valid_identifier() or id in entries or id=="follow":return false
	if parent not in entries or not title is String or title.strip_edges().is_empty():return false
	var pack=entries[parent].duplicate(true)
	overrides(pack,patch)
	pack.title=title
	entries[id]=pack
	return true

func valid_color(v):
	return v is String and v.length()==6 and v.is_valid_html_color()
func overrides(pack,custom):
	if not custom is Dictionary:return
	for k in custom:
		if not pack.has(k) or k in ["mode","title","renderer"]:continue
		var v=custom[k]
		if k in ["ambient","mist","block"]:
			if typeof(v) in [TYPE_FLOAT,TYPE_INT]:pack[k]=clampf(v,1.,8.) if k=="block" else clampf(v,.1,3.)
		elif pack[k] is Array:
			if v is Array and v.size()==2 and valid_color(v[0]) and valid_color(v[1]):pack[k]=v
		elif valid_color(v):pack[k]=v
