extends SceneTree
## Offline localization, nine source-file edits, speed and all slice input paths.
var game: Node
var clock: Node
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",text)

func translations() -> void:
	for file: String in ["project.godot","export_presets.cfg","xbox_uwp/Package.appxmanifest","scripts/ui/stage_select.gd","scripts/main.gd","locales/ar.json","CUSTOMIZING.md","XBOX_DEV_MODE.md"]:
		var content: String = FileAccess.get_file_as_string("res://"+file)
		check(not ("beat "+"parade") in content.to_lower() and not ("beat"+"parade") in content.to_lower(),file)
	check(ProjectSettings.get_setting("application/config/name")=="BesulRythm","exact case")
	game._action("settings")
	game._action("language")
	check(Words.arabic and Words.get_text("Settings")=="الإعدادات","instant language change")
	var server: TextServer = TextServerManager.get_primary_interface()
	check(server.has_feature(TextServer.FEATURE_SHAPING) and server.has_feature(TextServer.FEATURE_BIDI_LAYOUT),"Arabic shaping and bidi")
	for font: Font in [Words.display,Words.ui]:
		check(font.has_char("ض".unicode_at(0)) and font.get_font_weight()>=700,"Arabic bold "+font.get_font_name())
		var line: TextLine = TextLine.new()
		line.direction = TextServer.DIRECTION_RTL
		line.add_string("اللغة العربية",font,40)
		check(line.get_line_width()>105 and line.get_line_width()<390,"shaped label fits")
	check(Words.display.get_font_name().contains("Changa") and Words.ui.get_font_name().contains("Cairo"),"font pair")
	for word: String in ["PLAY","SETTINGS","CALIBRATE AUDIO","SABER SLASH!","BEAT BRAWL!","DODGE & PULSE","CALL & RESPONSE","ICONIC SOUNDTRACKS","FAVORITES","FULL","SHORT","NO FAIL","PITCH LOCK","BEAT TICK","RESUME","RETRY","PERFECT","MISS","DODGE","CLASH","SPEED","TURBO"]:
		check(Words.rtl(Words.get_text(word)),"translation "+word)
	for key: String in Words.entries:
		check(not Words.entries[key].strip_edges().is_empty(),"empty "+key)
	for item: StageConfig in game.roster:
		check(Words.rtl(Words.get_text(item.title)),"title "+item.title)
		for phase: Variant in item.options.get("phases",[]):
			if not phase is Dictionary or not phase.has("name"):
				continue
			check(Words.rtl(Words.get_text(phase.name)),"phase "+phase.name)
	game._action("language")
	check(not Words.arabic and Words.get_text("Play")=="Play","language restored")
	game._title()

func cuts() -> void:
	var count: int = 0
	for i: int in game.roster.size():
		var item: StageConfig = game.roster[i]
		var length: float = item.music.get_length()
		check(length<=90 or item.options.has("short_start_sec"),item.title+" long track")
		if not item.options.has("short_start_sec"):
			continue
		count += 1
		var start: float = item.options.short_start_sec
		var end: float = item.options.short_end_sec
		check(end<=length and end-start>=60 and end-start<=80 and start>=0,item.title+" cut length")
		var full: int = item.events.size()
		var segment: Array[Dictionary] = item.segment(true)
		check(segment.size()>25 and segment.size()<full and item.segment(false).size()==full,item.title+" non-destructive edit")
		var grid: BeatGrid = BeatGrid.new(item.bpm,item.options.get("tempo_map",[]))
		var pairs: int = 0
		var doubles: int = 0
		for note: Dictionary in segment:
			var t: float = grid.seconds(note.beat)
			check(absf(grid.beats(t)-note.beat)<.00001,"invertible timing")
			var actual: float = t-item.offset_ms*.001
			check(actual>=start and actual<end-1.99,item.title+" source coordinates")
			pairs += int(note.type in ["hold_start","arc"])-int(note.type in ["hold_end","arc_end"])
			check(pairs in [0,1],"no orphaned release")
			if note.get("gesture")=="double":
				doubles += 1 if note.part==0 else -1
		check(pairs==0 and doubles==0,item.title+" complete pairs")
		game.current = i
		game.stage = item
		game.prefs.short_cut = true
		game._play()
		clock.pause(true)
		check(clock.cut_start==start and clock.cut_end==end and clock.player.stream==item.music,"same source")
		check(absf(clock.song_time_sec-item.offset_ms*.001-start)<.18,item.title+" start phase")
		check(clock._events.size()==segment.size() and game.clip,"schedule")
		var active: Judgment = game.judge
		for note: Dictionary in active.notes:
			var event: Dictionary = note.event
			var when: float = note.time
			if event.type=="hold_end":
				active.release(when)
			elif event.type in ["twin","chord","clash"]:
				hit(active,when,0,event.get("left",""))
				hit(active,when,1,event.get("right",""))
			else:
				var hand: int = event.get("hand",int(event.type=="counter" or event.get("gesture")=="double"))
				hit(active,when,hand,event.get("direction",""))
		check(active.count("perfect")==active.notes.size(),item.title+" all cut inputs")
		if active.duel:
			check(active.duel.won,item.title+" cut is winnable")
		clock._set_time(end-1+clock.stage_offset_sec)
		clock.is_playing = true
		clock._process(0)
		clock.pause(true)
		check(absf(db_to_linear(clock.player.volume_db)-clock.level*.5)<.01,"fade midpoint")
		clock._set_time(end+clock.stage_offset_sec+.01)
		game.ranked = false
		clock.is_playing = true
		clock._process(0)
		check(game.screen==game.Screen.RESULTS and game.judge.stage_clear,item.title+" ends at cut")
	check(count==9,"all nine edits")
	game.prefs.short_cut = false

func judge_at(event: Dictionary,rate: float=1.0) -> Judgment:
	var obj: Judgment = Judgment.new()
	obj.setup([event],120,Judgment.DEFAULT_WINDOWS)
	obj.rate = rate
	return obj

func hit(obj: Judgment,time: float,hand: int,dir: String) -> Dictionary:
	return obj.strike(time,hand,Vector2.ZERO,false,"",false,dir)

func grading() -> void:
	var bad: Dictionary = game.roster[21].options.duplicate(true)
	bad.erase("style")
	check(not ArcadeChart.validate(bad).is_empty(),"no missing style")
	var tap: Dictionary = {"type":"slice","hand":0,"lane":1,"direction":"up","beat":2}
	var wall: Dictionary = {"type":"wall","direction":"right","beat":2}
	var twin: Dictionary = {"type":"twin","left":"down","right":"up","beat":2}
	check(hit(judge_at(tap),1,1,"up").grade=="miss","wrong hand")
	check(hit(judge_at(tap),1,0,"left").grade=="miss","wrong direction")
	check(hit(judge_at(wall),1,0,"right").grade=="perfect","wall clearance")
	check(hit(judge_at(wall),1,1,"left").grade=="miss","wall collision")
	check(not ArcadeChart.valid_event({"type":"wall","direction":"down","beat":2},"saber"),"invalid wall")
	var arc: Dictionary = {"type":"arc","direction":"up","end_direction":"left","hand":0,"beat":2,"duration":1.5,"lane":1}
	var obj: Judgment = judge_at(arc)
	check(hit(obj,1,0,"up").grade=="perfect" and hit(obj,1.75,0,"left").grade=="perfect","arc end")
	clock.pitch_fix = true
	for rate: float in game.SPEEDS:
		clock._set_speed(rate)
		check(absf(clock.shifter.pitch_scale*clock.player.pitch_scale-1)<.00001,"compensation")
		check(AudioServer.is_bus_effect_enabled(clock.pitch_bus,0)==(rate!=1),"unity bypass")
		var early: Dictionary = hit(judge_at(tap,rate),1-.065*rate,0,"up")
		check(early.grade=="good" and absf(early.delta_ms+65)<.00001,"real ms at "+str(rate))
		obj = judge_at(twin,rate)
		check(hit(obj,1,1,"up").is_empty() and hit(obj,1+.04*rate,0,"down").grade=="perfect","40 ms inclusive")
		obj = judge_at(twin,rate)
		hit(obj,1,0,"down")
		check(hit(obj,1+.041*rate,1,"up").grade=="half","41 ms cutoff")
		for item: StageConfig in game.roster:
			var grid: BeatGrid = BeatGrid.new(item.bpm,item.options.get("tempo_map",[]))
			for b: float in [0.0,16.0,45.0,64.5,315.5]:
				var wall_time: float = grid.seconds(b)/rate
				check(absf(grid.beats(wall_time*rate)-b)<.00001,"scaled inverse "+item.title)
	clock._set_speed(1)

func inputs() -> void:
	for i: int in 8:
		var name: String = SaberInput.action(i)
		check(InputMap.has_action(name) and InputMap.action_get_events(name).size()==2,name)
	game.current = 21
	game.stage = game.roster[21]
	game._play()
	clock.pause(true)
	var twin: Dictionary = {"type":"twin","left":"down","right":"up","beat":2}
	clock._set_time(1)
	for packet: Array in [[128+32,0,0,0,0,0,0],[0,0,1,0,0,0,-1],[0,0,0,1,1,0,0]]:
		game.judge = judge_at(twin)
		game.bridge.read(packet)
		game.bridge.read([0,0,0,0,0,0,0])
		check(game.judge.best==1 and game.judge.strays==0,"bridge "+str(packet))
	game.judge = judge_at(twin)
	for hand: int in 2:
		var touch: InputEventScreenTouch = InputEventScreenTouch.new()
		touch.index = hand
		touch.position = Vector2(350+540*hand,355)
		touch.pressed = true
		root.push_input(touch,true)
		var swipe: InputEventScreenDrag = InputEventScreenDrag.new()
		swipe.index = hand
		swipe.position = touch.position+Vector2(0,70-140*hand)
		root.push_input(swipe,true)
	check(game.judge.best==1,"two-zone swipe")
	game._pause(true)
	game._pause(false)
	check(game.resume_count==3 and not clock.is_playing and game.saber.fingers.is_empty(),"resume lead-in")
	game._play()
	check(game.resume_count==0 and game.judge.history.is_empty(),"clean restart")

func persistence() -> void:
	var pref: Preferences = game.prefs
	game._select()
	game._change_tab(4)
	game._action("favorite")
	game._filter(4)
	check(game.visible_ids.size()==1,"favorites filter")
	var item: StageConfig = game.roster[game.visible_ids[0]]
	var obj: Judgment = judge_at({"type":"slice","hand":1,"direction":"down","lane":3,"beat":2})
	hit(obj,1,1,"down")
	obj.stage_clear = true
	pref.record(pref.key(item),obj,.85)
	check(pref.records.is_empty(),"practice")
	pref.record(pref.key(item),obj,1.25)
	pref.short_cut = true
	pref.relaxed = true
	pref.record(pref.key(item),obj)
	check(pref.records.size()==1,"no fail unranked")
	pref.relaxed = false
	pref.record(pref.key(item),obj)
	pref.tick = true
	pref.language = "ar"
	pref.preserve_pitch = false
	pref.save()
	var read: Preferences = Preferences.new()
	read.path = pref.path
	read.restore()
	check(read.records.size()==2 and read.records[item.id].turbo==1.25 and read.records[read.key(item)].turbo==0,"distinct scores")
	check(read.tick and read.language=="ar" and not read.preserve_pitch and read.short_cut and read.filter==4 and item.id in read.favorites,"saved preferences")

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.path = "user://update5-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	clock = root.get_node("Conductor")
	translations()
	cuts()
	grading()
	inputs()
	persistence()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.prefs.path))
	print("Update 5: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
