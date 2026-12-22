class_name Preferences
extends RefCounted

const PATH: String = "user://settings.cfg"
var global_offset_ms: float = 0.0
var music: int = 80
var effects: int = 90
var records: Dictionary = {}
var path: String = PATH
var assist: bool = true
var heist_muted: bool = false

func restore() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) == OK:
		records = cfg.get_value("play","records",{})
		global_offset_ms = float(cfg.get_value("audio","global_offset_ms",0.0))
		music = int(cfg.get_value("audio","music",80))
		effects = int(cfg.get_value("audio","effects",90))
		heist_muted = bool(cfg.get_value("audio","heist_muted",false))
		assist = bool(cfg.get_value("play","assist",true))

func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio","global_offset_ms",global_offset_ms)
	cfg.set_value("audio","music",music)
	cfg.set_value("audio","heist_muted",heist_muted)
	cfg.set_value("audio","effects",effects)
	cfg.set_value("play","assist",assist)
	cfg.set_value("play","records",records)
	if cfg.save(path) != OK:
		push_warning("Couldn't write settings")

static func correction(samples: Array[float]) -> float:
	var sorted: Array[float] = samples.duplicate()
	sorted.sort()
	var mid: int = sorted.size() >> 1
	return -0.5*(sorted[mid]+sorted[(sorted.size()-1) >> 1])

func record(id: String, judge: Judgment) -> void:
	var score: float = judge.accuracy()
	if judge.fever_threshold>0:
		var old: Dictionary = records.get(id,{})
		if not old.has("haul") or score>old.accuracy or judge.haul>old.haul:
			var high: int = maxi(judge.haul,old.get("haul",0))
			var improved: bool = not old.has("haul") or score>old.accuracy
			records[id] = {"accuracy":score if improved else old.accuracy,
				"grade":judge.rank() if improved else old.grade,"haul":high,"score":high}
			save()
		return
	if not records.has(id) or score > records[id].accuracy:
		records[id] = {"accuracy":score,"grade":judge.rank(),"score":roundi(score*1000)}
		save()
