extends RefCounted
# Per-person textures, independent from the shared model IDs. Leave the classic
# 110 slots and their source sheets alone, including the original crop rules.
const INDEX="res://data/portraits5277.json"
const LIMIT=80
static var index:Dictionary={}
static var recent:Dictionary={}

static func lookup(person):
	if index.is_empty() and FileAccess.file_exists(INDEX):
		var raw=JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if raw is Dictionary:index=raw
	return index.get(person,{})

static func path_for(entry):
	return "res://game/gallery/ink5277_%03d.bin"%int(entry.slot)

static func texture(person):
	if recent.has(person):
		var hit=recent[person]
		recent.erase(person)
		recent[person]=hit
		return hit
	var entry=lookup(person)
	if entry.is_empty():return null
	var path=path_for(entry)
	if not FileAccess.file_exists(path):return null
	var img=Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
	img.generate_mipmaps()
	var tex=ImageTexture.create_from_image(img)
	if recent.size()>=LIMIT:recent.erase(recent.keys()[0])
	recent[person]=tex
	return tex
