extends SceneTree
## Real-time integration test. Use an empty XDG_DATA_HOME to isolate saved preferences.
var game: Node
var clock: Node
var beat_count: int = 0
var scheduled: int = 0
var due: int = 0
var errors: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, description: String) -> void:
	if not value:
		printerr("FAIL ",description)
		errors += 1

func key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func run() -> void:
	clock = root.get_node("Conductor")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	key(KEY_SPACE)
	await create_timer(.3).timeout
	key(KEY_ESCAPE)
	var frozen: float = clock.song_time_sec
	await create_timer(.15).timeout
	check(not clock.is_playing and clock.song_time_sec == frozen,"pause freezes audio time")
	key(KEY_ESCAPE)
	await create_timer(.2).timeout
	check(clock.song_time_sec > frozen and clock.is_playing,"resume")
	key(KEY_R)
	check(clock.song_time_sec < .1,"instant restart")
	clock.event_triggered.connect(func(_event: Dictionary) -> void: scheduled += 1)
	clock.event_due.connect(func(_event: Dictionary) -> void: due += 1)
	clock.beat_hit.connect(func(_beat: int) -> void: beat_count += 1)
	var notes: Array[Dictionary] = game.judge.notes
	var cursor: int = 0
	var start_ms: int = Time.get_ticks_msec()
	while game.screen == game.Screen.PLAY and Time.get_ticks_msec()-start_ms < 60000:
		await process_frame
		if cursor < notes.size() and clock.sample() >= notes[cursor].time:
			key([KEY_SPACE,KEY_Z,KEY_ENTER,KEY_X][cursor%4])
			cursor += 1
	print("Real-time chart: ", cursor, " taps, ",game.judge.count("perfect")," perfect, ",
		beat_count," beats, ",scheduled," scheduled, ",due," due")
	check(game.screen == game.Screen.RESULTS,"natural completion")
	check(scheduled == game.stage.events.size() and scheduled == due,"event dispatch")
	check(game.judge.best == notes.size() and game.judge.rank()=="SUPERB!","input and combo")
	check(beat_count >= 103 and beat_count <= 105,"no skipped or duplicate beats")
	game._action("cal")
	var target: int = 1
	while game.screen == game.Screen.CALIBRATE and Time.get_ticks_msec()-start_ms < 69000:
		await process_frame
		if clock.sample() >= target*.5+.04:
			key(KEY_Z)
			target += 1
	check(game.screen == game.Screen.SAVED,"calibration completed")
	check(absf(game.prefs.global_offset_ms+40)<20,"offset sign and loop phase")
	var loaded: Preferences = Preferences.new()
	loaded.restore()
	check(loaded.global_offset_ms == game.prefs.global_offset_ms,"calibration persisted")
	print("Calibrated ",loaded.global_offset_ms," ms for +40 ms simulated delay")
	game._action("back")
	key(KEY_R)
	check(game.screen==game.Screen.PLAY,"retry")
	print("Playthrough failures: ",errors)
	quit(1 if errors else 0)
