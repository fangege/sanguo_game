extends RefCounted

# Player preference only. Never put a renderer ID in an encounter or campaign.
const PREF="user://hex_theme.cfg"
const DEFAULT="jade"
const PACKS={
	"jade":{"title":"青绿沙盘","path":"res://game/hex/themes/jade.gd"},
	"ink":{"title":"千里江山","path":"res://game/hex/themes/ink.gd"},
	"hero":{"title":"英雄纪元","path":"res://game/hex/themes/hero.gd"}
}
var current=DEFAULT
var path=PREF
var saved=true

func _init(file=PREF):
	path=file
	if path.is_empty():return
	var cfg=ConfigFile.new()
	if cfg.load(path)==OK:
		var id=cfg.get_value("battle","theme",DEFAULT)
		if id is String and id in PACKS:current=id

func choose(id):
	current=id if id in PACKS else DEFAULT
	if path.is_empty():return
	var cfg=ConfigFile.new()
	cfg.set_value("battle","theme",current)
	saved=cfg.save(path)==OK

func cycle():
	var keys=PACKS.keys()
	choose(keys[(keys.find(current)+1)%keys.size()])

func create():
	if current in PACKS and ResourceLoader.exists(PACKS[current].path):
		var script=load(PACKS[current].path)
		if script is Script and script.can_instantiate():return script.new()
	current=DEFAULT
	return preload("res://game/hex/themes/jade.gd").new()

func preview():
	var painted=current=="ink"
	var sheet=preload("res://game/hex/themes/jade.gd").artwork("scroll" if painted else "brocade")
	if not sheet:return []
	var rect=Rect2(Vector2.ZERO,sheet.get_size())
	if not painted:
		rect.size.y*=.25
		rect.size.x=rect.size.y*3.
	return [sheet,rect]
