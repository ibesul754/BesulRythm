class_name CharacterConfig
extends Resource

@export var display_name: String = "Momo"
@export var rig: String = "bunny"
@export var portrait: Texture2D
@export var idle: Texture2D
@export var anticipation: Texture2D
@export var hit: Texture2D
@export var good: Texture2D
@export var miss: Texture2D
@export var celebrate: Texture2D
@export var sprite_scale: Vector2 = Vector2.ONE
@export var anchor_offset: Vector2 = Vector2.ZERO
@export var tint: Color = Color.WHITE

func pose(state: String) -> Texture2D:
	match state:
		"anticipation": return anticipation
		"hit": return hit
		"good": return good
		"miss": return miss
		"celebrate": return celebrate
	return idle

# Optional loose art directory. Explicit Inspector slots take priority.
@export_dir var sprite_folder: String

func load_sprites() -> void:
	if sprite_folder.is_empty():
		return
	for key: String in ["idle","anticipation","hit","good","miss","celebrate"]:
		var path: String = sprite_folder.path_join(key+".png")
		if not pose(key) and ResourceLoader.exists(path):
			set(key, load(path) as Texture2D)
