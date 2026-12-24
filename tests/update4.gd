extends SceneTree

var checks: int = 0
var failed: int = 0

func check(ok: bool,description: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	var cfg_path: String = "user://u4-%s.cfg"%OS.get_process_id()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("play","records",{"stage_10":{"accuracy":97},"stage_11":{},"stage_12":{"accuracy":95,"grade":"SUPERB!"}})
	cfg.save(cfg_path)
	game.prefs.path = cfg_path
	root.add_child(game)
	var clock: Node = root.get_node("Conductor")
	check(game.prefs.records.keys()==["stage_12"],"retired scores migrated")
	var earlier: Judgment = Judgment.new()
	earlier.notes.append({})
	earlier.points = .8
	earlier.stage_clear = true
	game.prefs.record("stage_12",earlier)
	check(game.prefs.records.stage_12.accuracy==95 and game.prefs.records.stage_12.clear,"retain better legacy scores")
	var totals: Array[int] = [0,0,0,0,0]
	var paths: PackedStringArray = ProjectSettings.get_setting("parade/stages")
	var files: PackedStringArray = DirAccess.get_files_at("res://beatmaps")
	var ids: Dictionary = {}
	var used: Dictionary = {"res://resources/themes/parade.tres":true,"res://scripts/stages/stage_view.gd":true}
	for file: String in files:
		if file.ends_with(".json"):
			check("res://beatmaps/"+file in paths,"orphan map "+file)
	for item: StageConfig in game.roster:
		check(not ids.has(item.id),"unique save id")
		ids[item.id] = true
		used[item.scene.resource_path] = true
		used[item.theme.resource_path] = true
		for path: String in item.options.characters:
			used[path] = true
		var instance: Node = item.scene.instantiate()
		var script: Script = instance.get_script()
		used[script.resource_path] = true
		instance.free()
		check(item.mode in ["echo","drums","arena","vault","brawl","saber"],"active mechanics only")
		totals[item.category] += 1
		if item.category>=3:
			print(item.title," ",item.music.get_length()," seconds")
			check(item.music is AudioStreamMP3,"real soundtrack")
			item.release_song()
	for folder: String in ["scenes/stages","resources/themes","resources/characters","scripts/stages"]:
		var prefix: String = "res://"+folder+"/"
		for file: String in DirAccess.get_files_at(prefix):
			if file.get_extension() in ["gd","tscn","tres"]:
				check(used.has(prefix+file),"retired or unreachable stage asset "+file)
	check(totals==[9,5,2,5,4],"category sizes")
	var manager: InputModeManager = InputModeManager.new()
	check(manager.observe(1,100),"initial pad")
	check(manager.observe(2,700),"ignore fast switching")
	check(not manager.observe(3,1400),"switch after debounce")
	manager.lock = 1
	check(manager.observe(2,5000),"pad lock")
	var pad: ParadePad = ParadePad.new()
	pad.stick = Vector2(.25,0)
	check(pad.axis()==Vector2.ZERO,"stick drift")
	game._select()
	game._change_tab(2)
	game._filter(3)
	check(game.visible_ids==[10],"boss filter")
	game._change_tab(3)
	check(game.visible_ids.is_empty(),"empty category handles filter")
	game._action("random")
	check(game.visible_ids.size()==5,"recover from empty filter")
	game._filter(2)
	game.current = 9
	game.stage = game.roster[9]
	game._play()
	game._pause(true)
	game._tune("offset",0,1)
	game._tune("volume",0,.38)
	game._tune("silence",1)
	game._tune("timing",1)
	game._tune("speed",4)
	check(clock.rate==.75 and not game.ranked and absf(clock.stage_offset_sec-.15)<.0001,"practice and stage offset")
	game._tune("speed",1)
	check(clock.rate==.85 and clock.player.pitch_scale>.84,"second practice speed")
	var saved: Preferences = Preferences.new()
	saved.path = cfg_path
	saved.restore()
	check(saved.offsets.duel_iron==150 and saved.effects==38 and saved.muted and not saved.timing and saved.filter==2,"persist controls")
	game._tune("speed",1)
	check(not game.ranked,"cannot switch back to rank a slowed run")
	game._results()
	check(not game.prefs.records.has("duel_iron"),"practice leaves scores untouched")
	for idx: int in [9,10,18]:
		game.current = idx
		game.stage = game.roster[idx]
		game._play()
		clock.pause(true)
		var judge: Judgment = game.judge
		var duel: DuelState = judge.duel
		var shield: int = duel.hearts
		duel.cue({"type":"phase_change","beat":32,"phase":2})
		duel.cue({"type":"feint","beat":33})
		check(duel.phase==2 and duel.hearts==shield,"feint and phase")
		var first: Dictionary = judge.notes[0]
		check(judge.strike(first.time,1).grade=="miss" and duel.hearts==shield-1,"wrong hand hurts")
		game._play()
		clock.pause(true)
		check(game.judge.duel.hearts==shield and game.judge.history.is_empty() and game.view.pads.owners.is_empty(),"clean restart")
		judge = game.judge
		for n: Dictionary in judge.notes:
			var event: Dictionary = n.event
			var previous: int = judge.duel.hp
			var entry: Dictionary = judge.release(n.time) if event.type=="hold_end" else judge.strike(n.time,int(event.type=="counter" or event.get("gesture")=="double"))
			if event.type=="clash":
				check(entry.is_empty(),"await second button")
				entry = judge.strike(n.time+.04,1)
			check(entry.grade=="perfect" and judge.duel.hp<=previous,"perfect attack")
		check(judge.duel.won and judge.duel.hp==0 and judge.duel.hearts==shield,"duel KO")
		game._results()
		check(game.prefs.records[game.stage.id].clear and game.prefs.records[game.stage.id].combo==judge.best,"clear saved")
	for idx: int in [9,10,17,18,19,20]:
		game.current = idx
		game.stage = game.roster[idx]
		game._play()
		clock.pause(true)
		for n: Dictionary in game.judge.notes:
			clock._set_time(n.time)
			game._expire(n.time)
			var kind: String = n.event.get("gesture",n.event.type)
			var button: int = 1 if kind.begins_with("hold") else (2 if kind in ["double","counter"] else 0)
			if kind!="hold_end":
				finger(3,button,true)
			if kind in ["clash","chord"]:
				finger(4,2,true)
				finger(4,2,false)
			if kind!="hold_start":
				finger(3,button,false)
			check(n.done and game.judge.history.back().grade=="perfect","touch %d %s on beat %f"%[idx+1,kind,n.event.beat])
		check(game.view.pads.owners.is_empty(),"all fingers released")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))
	print("Update 4: %d checks, %d failures"%[checks,failed])
	quit(1 if failed else 0)

func finger(id: int,pad: int,down: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = HeistControls.CENTERS[pad]
	touch.index = id
	touch.pressed = down
	root.push_input(touch,true)
