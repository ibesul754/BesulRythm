class_name StageConfig
extends RefCounted

var mode: String = "echo"
var options: Dictionary = {}
var category: int = 0
var id: String
var title: String
var scene: PackedScene
var mood: String
var hint: String
var bpm: float
var menu_bpm: float
var beats_per_bar: int
var offset_ms: float
var events: Array[Dictionary] = []
var windows: Array[float] = Judgment.DEFAULT_WINDOWS.duplicate()
var theme: ThemeConfig
var characters: Array[CharacterConfig] = []
# Keep the roster light. Only the selected song needs a decoded stream.
var music: AudioStream:
	get:
		if not music:
			music = asset(options.audio_path) as AudioStream
			if not music or music.get_length()<=0:
				music = silence(minf(600,(events.back().beat+4.0)*60.0/bpm))
		return music
var menu: AudioStream
var sounds: Dictionary = {}
var lookahead_ms: float = 85.0
var calibration_bpm: float = 120.0
var calibration_taps: int = 10
var prompt_lead_beats: float = 0.65
var count_in: int = 0

static func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func validate(data: Variant) -> String:
	if not data is Dictionary:
		return "Expected a JSON object"
	for key: String in ["id", "title", "audio_path", "theme_path"]:
		if not data.get(key) is String or data[key].is_empty():
			return "Expected nonempty string for " + key
	for key: String in ["bpm", "beats_per_bar", "offset_ms"]:
		if not number(data.get(key)):
			return "Expected numeric " + key
	if data.bpm < 1 or data.bpm > 1000 or data.beats_per_bar < 1 or data.beats_per_bar != floorf(data.beats_per_bar):
		return "Invalid tempo or meter"
	if not data.get("sfx") is Dictionary or not data.get("events") is Array:
		return "Expected sfx dictionary and events array"
	var limits: Variant = data.get("windows_ms", Judgment.DEFAULT_WINDOWS)
	if not limits is Array or limits.size() != 3:
		return "Expected three windows_ms"
	var previous: float = 0.0
	for value: Variant in limits:
		if not number(value) or value <= previous:
			return "Windows must be positive and increasing"
		previous = value
	if data.has("short_start_sec") or data.has("short_end_sec"):
		if not number(data.get("short_start_sec")) or not number(data.get("short_end_sec")) or data.short_start_sec<0:
			return "Invalid cut bounds"
		var length: float = data.short_end_sec-data.short_start_sec
		if length<60 or length>80:
			return "Use a 60 to 80 second cut"
	if data.get("mode","echo") != "echo":
		return ArcadeChart.validate(data)
	var last: float = -1.0
	var hits: int = 0
	var count: int = 0
	var intro: bool = true
	var holding: bool = false
	var last_input: float = -1.0
	for event: Variant in data.events:
		if not event is Dictionary or not number(event.get("beat")) or event.beat < 0 or event.beat < last:
			return "Expected nonnegative events sorted by beat"
		if event.get("type") not in ["cue","call","hit","count","single","double","burst","hold","hold_start","hold_end"]:
			return "Unknown event type"
		for key: String in ["window_scale", "pitch"]:
			if not number(event.get(key, 1.0)) or event.get(key, 1.0) <= 0:
				return "Invalid " + key
		if event.has("big") and not event.big is bool:
			return "Expected boolean big"
		if event.type == "count":
			if not intro or event.beat != count:
				return "Count-in must use consecutive beats starting at zero"
			count += 1
		else:
			intro = false
		if event.has("sound") and event.sound not in ["cue","charge","release"]:
			return "Unknown call sound"
		if event.type not in ["cue","call","count"]:
			if event.beat <= last_input or event.beat < count:
				return "Overlapping input"
			if holding != (event.type == "hold_end"):
				return "Unpaired hold"
			holding = event.type == "hold_start"
			var steps: Variant = event.get("count",3) if event.type=="burst" else (2 if event.type=="double" else 1)
			var spacing: Variant = event.get("spacing",.5)
			if not number(steps) or steps<1 or steps>32 or steps!=floorf(steps) or not number(spacing) or spacing<=0:
				return "Invalid subdivision"
			last_input = event.beat + (steps-1)*spacing
			if event.type=="hold":
				if not number(event.get("duration")) or event.duration<=0:
					return "Hold needs a positive duration"
				last_input = event.beat + event.duration
			hits += 1
		last = event.beat
	if holding:
		return "Missing hold_end"
	for key: String in ["menu_bpm", "lookahead_ms", "prompt_lead_beats", "calibration_bpm", "calibration_taps"]:
		if not number(data.get(key, 1)) or data.get(key, 1) <= 0:
			return "Invalid " + key
	return "" if hits > 0 else "No hits found"

static func read_map(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return parser.data

static func asset(path: Variant) -> Resource:
	if path is String and path.begins_with("res://") and ResourceLoader.exists(path):
		# Avoid a loader error when an optional external texture has been deleted.
		for dep: String in ResourceLoader.get_dependencies(path):
			var file: String = dep.get_slice("::", dep.get_slice_count("::") - 1)
			if file.begins_with("res://") and not ResourceLoader.exists(file):
				push_warning("Missing dependency %s in %s, using fallback" % [file, path])
				return null
		return load(path)
	push_warning("Unavailable asset %s, using fallback" % str(path))
	return null

static func open(path: String) -> StageConfig:
	var data: Variant = read_map(path)
	var problem: String = validate(data)
	if problem != "":
		push_warning(path + " — " + problem + ". Using bundled chart.")
		data = read_map("res://beatmaps/stage_01.json")
		if validate(data) != "":
			data = {"id":"practice", "title":"Mochi Mambo!", "bpm":120, "beats_per_bar":4,
				"audio_path":"res://assets/audio/music/stage_01.wav", "offset_ms":0, "sfx":{},
				"theme_path":"res://resources/themes/default_theme.tres","events":[]}
			for beat: int in range(4, 100, 4):
				data.events.append({"type":"cue","beat":beat})
				data.events.append({"type":"hit","beat":beat+2})
	var stage: StageConfig = StageConfig.new()
	stage.id = data.id
	stage.options = data
	stage.mode = data.get("mode","echo")
	stage.category = 4 if stage.mode=="saber" else 3 if stage.mode=="vault" or data.get("iconic",false) else (1 if stage.mode=="arena" else (2 if stage.mode=="brawl" else 0))
	stage.title = data.title
	stage.mood = str(data.get("mood","Festive"))
	stage.hint = str(data.get("hint","Repeat the rhythm"))
	stage.scene = asset(data.get("scene_path","res://scenes/stages/stage_01.tscn")) as PackedScene
	if not stage.scene:
		stage.scene = load("res://scenes/stages/stage_01.tscn") as PackedScene
	stage.bpm = data.bpm
	stage.menu_bpm = data.get("menu_bpm", stage.bpm)
	stage.offset_ms = data.offset_ms
	stage.beats_per_bar = int(data.beats_per_bar)
	stage.events.assign(data.events)
	stage.events = Judgment.expand(stage.events)
	for e: Dictionary in stage.events:
		if e.type == "count":
			stage.count_in += 1
	if data.has("windows_ms"):
		stage.windows.assign(data.windows_ms)
	stage.prompt_lead_beats = data.get("prompt_lead_beats", 0.65)
	stage.lookahead_ms = data.get("lookahead_ms", 85.0)
	stage.calibration_bpm = data.get("calibration_bpm", 120.0)
	stage.calibration_taps = clampi(int(data.get("calibration_taps", 10)), 8, 12)
	stage.theme = asset(data.theme_path) as ThemeConfig
	if not stage.theme:
		stage.theme = ThemeConfig.new()
	var paths: Variant = data.get("characters")
	for i: int in 2:
		var who: String = ["Kinako","Momo"][i]
		var file: Variant = paths[i] if paths is Array and paths.size() > i else "res://resources/characters/" + who + ".tres"
		var config: CharacterConfig = asset(file) as CharacterConfig
		if not config:
			config = CharacterConfig.new()
			config.display_name = who
		config = config.duplicate() as CharacterConfig
		config.load_sprites()
		stage.characters.append(config)
	for key: String in ["cue","perfect","good","early","late","miss","metronome","cheer","charge","release"]:
		if key in ["charge","release"] and not data.sfx.has(key):
			stage.sounds[key] = stage.sounds.cue
			continue
		var default_file: String = "res://assets/audio/sfx/" + key + ".wav"
		var audio: AudioStream = asset(data.sfx.get(key, default_file)) as AudioStream
		if not audio and ResourceLoader.exists(default_file):
			audio = load(default_file) as AudioStream
		if audio is AudioStreamWAV:
			# Godot may auto-compress newly dropped files. Decode the original PCM
			# for lookahead and resizing when running from the source project.
			if audio.format != AudioStreamWAV.FORMAT_16_BITS and FileAccess.file_exists(audio.resource_path):
				audio = AudioStreamWAV.load_from_file(audio.resource_path)
			if audio:
				audio.loop_mode = AudioStreamWAV.LOOP_DISABLED
		stage.sounds[key] = audio
	for key: String in data.sfx:
		if not stage.sounds.has(key):
			stage.sounds[key] = asset(data.sfx[key]) as AudioStream
	for key: String in ["left","right","chord","parry","counter","clash","feint","zap","dash","graze","tap","double","hold_tick"]:
		if not stage.sounds.get(key):
			stage.sounds[key] = stage.sounds.perfect
	stage.menu = asset(data.get("menu_path","res://assets/audio/music/menu.wav")) as AudioStream
	if not stage.menu or stage.menu.get_length() <= 0:
		stage.menu = stage.music
	return stage

func release_song() -> void:
	music = null

static func silence(seconds: float) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.mix_rate = 8000
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var buffer: PackedByteArray = PackedByteArray()
	buffer.resize(2 * ceili(seconds * wav.mix_rate))
	wav.data = buffer
	return wav

func difficulty() -> String:
	return options.get("difficulty","BOSS" if options.get("boss",false) else ("HARD" if mode!="echo" or bpm>=140 else "NORMAL"))

func segment(short_cut: bool) -> Array[Dictionary]:
	if not short_cut or not options.has("short_start_sec"):
		return events
	var sliced: Array[Dictionary] = []
	var grid: BeatGrid = BeatGrid.new(bpm,options.get("tempo_map",[]))
	var low: float = grid.beats(options.short_start_sec+offset_ms*.001+1.35)
	var high: float = grid.beats(options.short_end_sec+offset_ms*.001-2.0)
	var in_hold: bool = false
	var phase: Dictionary = {}
	for e: Dictionary in events:
		if e.type=="phase_change" and e.beat<low:
			phase = e.duplicate()
		if e.beat<low or e.beat>high:
			continue
		if (e.type=="arc" and e.beat+e.duration>high) or (e.type=="arc_end" and e.beat-e.duration<low):
			continue
		if e.type=="hold_start":
			in_hold = true
		if e.type=="hold_end":
			if not in_hold:
				continue
			in_hold = false
		if e.get("gesture","")=="double":
			var other: float = e.beat+(.5 if e.part==0 else -.5)
			if other<low or other>high:
				continue
		sliced.append(e)
	if in_hold:
		while not sliced.is_empty() and sliced.pop_back().type!="hold_start":
			pass
	if mode=="brawl" and not phase.is_empty():
		phase.beat = low-.95*bpm/60
		sliced.push_front(phase)
	return sliced
