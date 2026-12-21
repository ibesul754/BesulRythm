class_name Preferences
extends RefCounted

const PATH: String = "user://settings.cfg"
var global_offset_ms: float = 0.0
var music: int = 80
var effects: int = 90
var assist: bool = true

func restore() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) == OK:
		global_offset_ms = float(cfg.get_value("audio","global_offset_ms",0.0))
		music = int(cfg.get_value("audio","music",80))
		effects = int(cfg.get_value("audio","effects",90))
		assist = bool(cfg.get_value("play","assist",true))

func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio","global_offset_ms",global_offset_ms)
	cfg.set_value("audio","music",music)
	cfg.set_value("audio","effects",effects)
	cfg.set_value("play","assist",assist)
	if cfg.save(PATH) != OK:
		push_warning("Couldn't write settings")

static func correction(samples: Array[float]) -> float:
	var sorted: Array[float] = samples.duplicate()
	sorted.sort()
	var mid: int = sorted.size() >> 1
	return -0.5*(sorted[mid]+sorted[(sorted.size()-1) >> 1])
