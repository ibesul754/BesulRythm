extends SceneTree
## Real-time integration test. Uses an isolated temporary save in user://.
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

func key(code: Key, down: bool = true, up: bool = true) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	if down:
		event.pressed = true
		root.push_input(event,true)
	if up:
		event.pressed = false
		root.push_input(event,true)

func move_cursor(point: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)

# Test driver sees the same upcoming geometry as the warning overlay.
# Pick a direction for the next fraction of a beat, and dash across blocked paths.
var steer_at: float = 0
func steer(b: float) -> void:
	if b<steer_at:
		return
	steer_at = b+.10
	var a: ArenaState = game.view.arena
	var attacks: Array[Dictionary] = []
	for e: Dictionary in a.chart.events:
		if e.type=="hazard" and b>=e.beat-e.warn and b<=e.beat+e.duration:
			attacks.append(e)
	var best: float = -INF
	var direction: Vector2 = Vector2.ZERO
	var use_dash: bool = false
	for dash: bool in [false,true]:
		if dash and (best>17 or b-a.dash_at<a.chart.options.cooldown or b<a.safe_until):
			break
		for i: int in 9:
			var axis: Vector2 = Vector2.ZERO if i==0 else Vector2.from_angle(i*PI/4)
			if dash and i==0:
				continue
			var margin: float = 100
			for j: int in range(1,21):
				var ahead: float = j*.055
				var speed: float = a.chart.options.speed
				var travel: float = speed*ahead
				if dash:
					if ahead<a.chart.options.dash_beats:
						continue
					travel += (1060-speed)*a.chart.options.dash_beats
				var point: Vector2 = a.hero+axis*travel*60/a.chart.bpm
				point = point.clamp(ArenaState.FIELD.position+Vector2.ONE*11,ArenaState.FIELD.end-Vector2.ONE*11)
				for e: Dictionary in attacks:
					var u: float = (b+ahead-e.beat)/e.duration
					if u>=0 and u<=1:
						margin = minf(margin,ArenaState.distance(e,u,point)+ahead*18)
			if margin>best:
				best = margin
				direction = axis
				use_dash = dash
	game.touch_axis = direction
	if use_dash:
		key(KEY_SPACE)

func run() -> void:
	clock = root.get_node("Conductor")
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.path = "user://playthrough-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	await process_frame
	key(KEY_SPACE)
	check(game.screen==game.Screen.SELECT,"Play opens stage select")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var index: int = int(args[0])-1 if not args.is_empty() else 0
	var category: int = game.roster[index].category
	key([KEY_1,KEY_2,KEY_3][category])
	for i: int in game.visible_ids.find(index):
		key(KEY_RIGHT)
	key(KEY_ENTER)
	await create_timer(.75).timeout
	check(game.screen==game.Screen.PLAY and game.current==index,"wipe enters selected stage")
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
	var limit: int = ceili(game.stage.music.get_length()*1000)+10000
	var arena: bool = game.stage.mode=="arena"
	var expected_events: int = clock._events.size()
	var sliding: bool = false
	while game.screen == game.Screen.PLAY and Time.get_ticks_msec()-start_ms < limit:
		await process_frame
		var now: float = clock.sample()
		if arena:
			steer(clock.song_beat)
		if sliding:
			if game.judge.slider.is_empty():
				key(KEY_Z,false,true)
				sliding = false
			else:
				var path: Dictionary = game.judge.slider.event
				move_cursor(ArcadeChart.curve(path,(clock.song_beat-path.beat)/path.duration))
		if cursor < notes.size() and now >= notes[cursor].time:
			var kind: String = notes[cursor].event.type
			if kind in ["circle","slider","twin"]:
				move_cursor(ArcadeChart.point(notes[cursor].event))
				sliding = kind=="slider"
				key(KEY_Z,true,not sliding)
				if kind=="twin":
					key(KEY_X)
			elif kind in ["left","right","chord"]:
				if kind!="right":
					key(KEY_Z,true,false)
				if kind!="left":
					key(KEY_X)
				if kind!="right":
					key(KEY_Z,false,true)
			elif kind=="hold_start":
				key(KEY_X,true,false)
			elif kind=="hold_end":
				key(KEY_X,false,true)
			else:
				key([KEY_SPACE,KEY_Z,KEY_ENTER,KEY_X][cursor%4])
			cursor += 1
	print("Real-time chart: ", cursor, " taps, ",game.judge.count("perfect")," perfect, ",
		beat_count," beats, ",scheduled," scheduled, ",due," due")
	check(game.screen == game.Screen.RESULTS,"natural completion")
	check(scheduled == expected_events and scheduled == due,"event dispatch")
	if arena:
		print("Shields left ",game.view.arena.hp," / ",game.stage.options.shield,", grazes ",game.judge.grazes)
		check(game.view.arena.hp>0 and game.judge.arena_cleared==game.judge.arena_total,"survived entire arena")
	else:
		check(game.judge.best == notes.size() and game.judge.rank()=="SUPERB!","input and combo")
	var beats: int = roundi(game.stage.music.get_length()*game.stage.bpm/60)
	check(abs(beat_count-beats)<=1,"no skipped or duplicate beats")
	check(game.prefs.records[game.stage.id].grade==game.judge.rank(),"best grade stored")
	game._action("cal")
	var target: int = 1
	while game.screen == game.Screen.CALIBRATE and Time.get_ticks_msec()-start_ms < limit+9000:
		await process_frame
		if clock.sample() >= target*.5+.04:
			key(KEY_Z)
			target += 1
	check(game.screen == game.Screen.SAVED,"calibration completed")
	check(absf(game.prefs.global_offset_ms+40)<20,"offset sign and loop phase")
	var loaded: Preferences = Preferences.new()
	loaded.path = game.prefs.path
	loaded.restore()
	check(loaded.global_offset_ms == game.prefs.global_offset_ms,"calibration persisted")
	print("Calibrated ",loaded.global_offset_ms," ms for +40 ms simulated delay")
	game._action("back")
	key(KEY_R)
	check(game.screen==game.Screen.PLAY,"retry")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(loaded.path))
	print("Playthrough failures: ",errors)
	quit(1 if errors else 0)
