class_name Preferences
extends RefCounted

const PATH: String = "user://settings.cfg"
var global_offset_ms: float = 0.0
var music: int = 80
var effects: int = 90
var offsets: Dictionary = {}
var muted: bool = false
var timing: bool = true
var input_lock: int = 0
var filter: int = 0
var records: Dictionary = {}
var path: String = PATH
var assist: bool = true
var heist_muted: bool = false

func restore() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) == OK:
		records = cfg.get_value("play","records",{})
		for retired: String in ["stage_10","stage_11"]:
			records.erase(retired)
		offsets = cfg.get_value("audio","stage_offsets",{})
		offsets.erase("stage_10")
		offsets.erase("stage_11")
		muted = cfg.get_value("audio","mute",false)
		timing = cfg.get_value("play","timing",true)
		input_lock = clampi(cfg.get_value("play","lock",0),0,3)
		filter = clampi(cfg.get_value("play","filter",0),0,3)
		global_offset_ms = float(cfg.get_value("audio","global_offset_ms",0.0))
		music = int(cfg.get_value("audio","music",80))
		effects = int(cfg.get_value("audio","effects",90))
		heist_muted = bool(cfg.get_value("audio","heist_muted",false))
		assist = bool(cfg.get_value("play","assist",true))

func save() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio","global_offset_ms",global_offset_ms)
	cfg.set_value("audio","music",music)
	cfg.set_value("audio","stage_offsets",offsets)
	cfg.set_value("audio","mute",muted)
	cfg.set_value("play","timing",timing)
	cfg.set_value("play","lock",input_lock)
	cfg.set_value("play","filter",filter)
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
	var old: Dictionary = records.get(id,{})
	var top: int = judge.haul if judge.fever_threshold>0 else roundi(score*1000)
	var cleared: bool = old.get("clear",old.get("accuracy",0)>=70)
	var best: bool = score>old.get("accuracy",-1)
	if judge.duel and cleared!=judge.stage_clear:
		best = judge.stage_clear
	records[id] = {"accuracy":score if best else old.accuracy,"grade":judge.rank() if best else old.grade,
		"score":maxi(top,old.get("score",0)),"haul":maxi(judge.haul,old.get("haul",0)),
		"combo":maxi(judge.best,old.get("combo",0)),"clear":judge.stage_clear or cleared}
	save()
