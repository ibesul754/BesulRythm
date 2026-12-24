class_name Words
extends RefCounted

static var arabic: bool = false
static var touch: bool = false
static var display: Font
static var ui: Font
static var entries: Dictionary
static var titles: Dictionary = {}
static var cache: Dictionary = {}
static var rtl_pattern: RegEx = RegEx.new()

static func init_fonts() -> void:
	if ui:
		return
	rtl_pattern.compile("[ء-ي]")
	entries = JSON.parse_string(FileAccess.get_file_as_string("res://locales/ar.json"))
	for key: String in ["display","ui"]:
		var path: String = "res://assets/fonts/arabic_"+key+".ttf"
		if ResourceLoader.exists(path):
			if key=="display":
				display = load(path)
			else:
				ui = load(path)
	if not ui and not display:
		var fallback: SystemFont = SystemFont.new()
		fallback.font_names = ["Noto Kufi Arabic","Noto Sans Arabic","Cairo","Tahoma"]
		fallback.font_weight = 800
		ui = fallback
	if not display:
		display = ui
	if not ui:
		ui = display
	for path: String in ProjectSettings.get_setting("parade/stages"):
		titles[StageConfig.read_map(path).title.to_upper()] = true

static func get_text(value: String) -> String:
	if not arabic or value.is_empty():
		return value
	if cache.has(value):
		return cache[value]
	var text: String = _convert(value)
	if cache.size()<1500:
		cache[value] = text
	return text

static func _convert(value: String) -> String:
	var upper: String = value.strip_edges().to_upper()
	var compact: String = " ".join(upper.split(" ",false))
	if entries.has(compact):
		return entries[compact]
	if "•" in value:
		var phrases: PackedStringArray = value.split("•")
		for i: int in phrases.size():
			phrases[i] = get_text(phrases[i].strip_edges())
		return "    •    ".join(phrases)
	if "  " in value:
		var parts: PackedStringArray = value.split("  ")
		for i: int in parts.size():
			parts[i] = get_text(parts[i])
		return "  ".join(parts)
	if upper.begins_with("COPY "):
		return "قلّد كيناكو!"
	var chunks: PackedStringArray = value.split(" ")
	for i: int in chunks.size():
		if entries.has(chunks[i].to_upper()):
			chunks[i] = entries[chunks[i].to_upper()]
	return " ".join(chunks)

static func rtl(text: String) -> bool:
	return ui!=null and rtl_pattern.search(text)!=null

static func face(text: String,size: int,font: Font) -> Font:
	if not ui:
		return font
	if text=="BesulRythm":
		return display
	if rtl(text) or (arabic and text.is_valid_int()):
		return display if size>=32 or titles.has(text) else ui
	return font
