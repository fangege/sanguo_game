extends RefCounted
const PREF="user://map_style.cfg"
const SOURCE="res://data/map_styles.json"
var themes=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
var battle_palette=themes.classic.duplicate(true)
var current="classic"
var atlas_cache={}
func folder(id):
	return OS.get_executable_path().get_base_dir().path_join("themes").path_join(id)
func valid_color(v):
	return v is String and v.length()==6 and v.is_valid_html_color()
func overrides(pack,custom):
	if not custom is Dictionary:return
	for k in custom:
		if not pack.has(k) or k in ["mode","title"]:continue
		var v=custom[k]
		if k in ["ambient","mist","block"]:
			if typeof(v) in [TYPE_FLOAT,TYPE_INT]:pack[k]=clampf(v,1.,8.) if k=="block" else clampf(v,.1,3.)
		elif pack[k] is Array:
			if v is Array and v.size()==2 and valid_color(v[0]) and valid_color(v[1]):pack[k]=v
		elif valid_color(v):pack[k]=v
func map_texture(pack):
	var id=int(pack.mode)
	if not atlas_cache.has(id):
		var tex=preload("res://art/realm.jpg")
		if id==0:atlas_cache[id]=tex
		else:
			var img=tex.get_image()
			if img.is_compressed() and img.decompress()!=OK:return tex
			img.clear_mipmaps()
			if id==1:img.adjust_bcs(1.04,1.24,.21)
			elif id==2:img.adjust_bcs(.96,1.5,.65)
			elif id==4:img.adjust_bcs(1.01,1.18,1.32)
			else:
				var size=img.get_size()
				img.resize(360,203,Image.INTERPOLATE_BILINEAR)
				img.adjust_bcs(1.,1.36,1.7)
				img.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
			atlas_cache[id]=ImageTexture.create_from_image(img)
	return atlas_cache[id]
var surface=ColorRect.new()
var effect=ShaderMaterial.new()
var classic_catalog={}
var classic_dir=""
signal notice(message)
signal changed(pack,atlas,models)
signal palette_changed(pack)
var tests=false
var suspended=false
func start(catalog,model_dir,testing):
	tests=testing
	if OS.has_feature("windows") and not OS.has_feature("editor"):
		for id in themes:
			var cfg_path=folder(id).path_join("theme.json")
			if FileAccess.file_exists(cfg_path):overrides(themes[id],JSON.parse_string(FileAccess.get_file_as_string(cfg_path)))
	classic_catalog=catalog.duplicate(true)
	classic_dir=model_dir
	effect.shader=preload("res://game/themes/map_finish.gdshader")
	surface.material=effect
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var cfg=ConfigFile.new()
	if not tests and cfg.load(PREF)==OK:
		current=cfg.get_value("map","theme","classic")
	if not themes.has(current):current="classic"
	apply(current,false)

func cycle():
	var ids=themes.keys()
	apply(ids[(ids.find(current)+1)%ids.size()])

func apply(id,remember=true):
	if suspended or not themes.has(id):return
	current=id
	var pack=themes[id]
	var models={catalog={} if id=="hero" else classic_catalog.duplicate(true),base=classic_dir,override_dir=""}
	if OS.has_feature("windows") and not OS.has_feature("editor"):
		var dir=folder(id)
		if FileAccess.file_exists(dir.path_join("models.json")):
			if id!="hero":models.catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/models.json"))
			models.override_dir=dir
	effect.set_shader_parameter("style_id",int(pack.mode))
	effect.set_shader_parameter("block_size",float(pack.block))
	surface.visible=pack.mode!=0
	changed.emit(pack.duplicate(true),map_texture(pack),models)
	if remember:
		notice.emit("主地图 · "+pack.title+"    F10 切换")
		if not tests:
			var cfg=ConfigFile.new()
			cfg.set_value("map","theme",id)
			if cfg.save(PREF)!=OK:notice.emit("主题已切换，偏好未能写入")

func suspend(in_battle):
	suspended=in_battle
	surface.visible=not in_battle and themes[current].mode!=0
	palette_changed.emit((battle_palette if in_battle else themes[current]).duplicate(true))
