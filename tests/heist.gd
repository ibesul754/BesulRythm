extends SceneTree
## Replay the chart using the actual screen controls. The clock is sampled
## independently of rendering, including when two fingers arrive in one frame.
var game: Node
var clock: Node
var checks: int = 0
var errors: int = 0
var chart: Dictionary

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",message)

func validate() -> void:
	chart = StageConfig.read_map("res://beatmaps/stage_12_custom.json")
	check(StageConfig.validate(chart)=="","valid chart")
	var counts: Dictionary = {"tap":0,"hold":0,"double":0,"chord":0}
	var end: float = -1
	for e: Dictionary in chart.events:
		counts[e.type] += 1
		check(e.beat-end>=.5,"minimum eighth rest between actions")
		end = e.beat+e.get("duration",e.get("spacing",0))
		check(is_equal_approx(roundf(e.beat*4),e.beat*4) and is_equal_approx(roundf(end*4),end*4),"sixteenth grid")
	check(counts=={"tap":160,"hold":9,"double":20,"chord":14},"gesture inventory")
	check(absf(end*60/chart.bpm-chart.offset_ms*.001-104.40895)<.0001,"last slam")
	for bad: Array in [[{"type":"double","beat":0,"spacing":0}],
			[{"type":"hold","beat":1,"duration":0}],
			[{"type":"hold","beat":1,"duration":2},{"type":"tap","beat":3}],
			[{"type":"double","beat":2},{"type":"chord","beat":2.5}],
			[{"type":"left","beat":2}]]:
		var copy: Dictionary = chart.duplicate()
		copy.events = bad
		check(StageConfig.validate(copy)!="","reject invalid heist chart")
	for kind: String in ["tap","hold_tick","release","double","chord","miss"]:
		var sample: AudioStreamWAV = load(chart.sfx[kind]) as AudioStreamWAV
		check(sample.format==AudioStreamWAV.FORMAT_16_BITS and sample.get_length()<=.15,kind+" short PCM")
		var data: PackedByteArray = sample.data
		var peak: int = 0
		for i: int in range(0,data.size(),2):
			peak = maxi(peak,absi(data.decode_s16(i)))
		check(peak>0 and peak*db_to_linear(chart.sfx_db)<.24*32768,kind+" peak ceiling")

func start() -> void:
	game.current = 11
	game.stage = game.roster[11]
	game._play()
	clock.pause(true)

func at(seconds: float) -> void:
	clock._set_time(seconds)
	game._expire(seconds)

func finger(index: int,pad: int,pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = HeistControls.CENTERS[pad] if pad>=0 else Vector2(529,360)
	event.pressed = pressed
	root.push_input(event,true)

func mouse(at_point: Vector2,pressed: bool,button: MouseButton=MOUSE_BUTTON_LEFT) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at_point
	event.button_index = button
	event.pressed = pressed
	root.push_input(event,true)

func key(code: Key,pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	root.push_input(event,true)

func autoplay(touch: bool) -> void:
	start()
	var run_judge: Judgment = game.judge
	check(run_judge.notes.size()==232,"one judgment for each strike and sustain endpoint")
	var index: int = 0
	for note: Dictionary in run_judge.notes:
		at(note.time)
		var kind: String = note.event.get("gesture",note.event.type)
		var pad: int = 1 if kind.begins_with("hold") else (2 if kind=="double" else 0)
		if touch:
			if kind!="hold_end":
				finger(3,pad,true)
			if kind=="hold_start":
				check(game.holder==100003,"capture finger")
				finger(6,pad,false)
				check(not run_judge.held.is_empty(),"other release ignored")
			elif kind=="chord":
				check(not run_judge.pending.is_empty(),"first hand arms")
				at(note.time+.04)
				finger(5,2,true)
				finger(5,2,false)
			if kind!="hold_start":
				finger(3,-1,false)
		else:
			var center: Vector2 = HeistControls.CENTERS[pad]
			if kind!="hold_end":
				mouse(center,true)
			if kind=="chord":
				mouse(center,true,MOUSE_BUTTON_RIGHT)
				mouse(center,false,MOUSE_BUTTON_RIGHT)
			if kind!="hold_start":
				mouse(center,false)
		index += 1
		check(run_judge.history.size()==index and run_judge.combo==index,"button hit "+str(index))
		check(run_judge.fever==(index>=12),"fever threshold")
		if kind=="double" and note.event.part==0:
			check(not run_judge.notes[index].done,"second chevron still requires a press")
	check(run_judge.strays==0 and run_judge.accuracy()==100,"perfect button run")
	check(run_judge.haul==45300,"eleven base hits and 221 doubled hits")
	check(game.view.pads.owners.is_empty(),"no stuck controls")
	game._results()
	var settings: Preferences = Preferences.new()
	settings.path = game.prefs.path
	settings.restore()
	check(settings.records.stage_12.score==45300 and settings.records.stage_12.accuracy==100,"independent high score and accuracy")

func edge_cases() -> void:
	start()
	for i: int in 3:
		var center: Vector2 = HeistControls.CENTERS[i]
		for delta: Vector2 in [Vector2.ZERO,Vector2(75,32),Vector2(-80,-25)]:
			check(game.view.pads.pad_at(center+delta)==i,"touch area")
	check(game.view.pads.pad_at(Vector2(670,411))==-1,"lane cannot trigger buttons")
	var notes: Array[Dictionary] = game.judge.notes
	at(notes[0].time)
	var slot: int = clock._slot
	mouse(Vector2(1088,53),true)
	mouse(Vector2(1088,53),false)
	check(game.prefs.heist_muted,"HUD toggles off")
	key(KEY_SPACE,true)
	key(KEY_SPACE,false)
	check(clock._slot==slot and game.judge.count("perfect")==1,"mute leaves input intact")
	key(KEY_M,true)
	key(KEY_M,false)
	at(notes[1].time)
	key(KEY_LEFT,true)
	key(KEY_LEFT,false)
	check(clock._slot!=slot,"unmute")
	check(is_equal_approx(clock._sounds[slot].volume_db,clock.effects_gain-7.0),"trim applied")
	var first_hold: Dictionary = {}
	for n: Dictionary in notes:
		if n.event.type=="hold_start":
			first_hold = n
			break
	at(first_hold.time)
	key(KEY_SPACE,true)
	check(not game.judge.held.is_empty(),"space holds")
	at(first_hold.release.time-.065)
	key(KEY_SPACE,false)
	check(game.feedback=="good" and absf(game.judge.history.back().delta_ms+65)<.00001,"signed release")
	start()
	at(first_hold.time)
	finger(2,1,true)
	at(first_hold.time+.21)
	game._pause(true)
	finger(2,-1,false)
	game._pause(false)
	clock.pause(true)
	check(game.judge.held.is_empty() and game.feedback=="miss","paused early release clears latch")
	start()
	at(notes[0].time)
	finger(3,2,true)
	finger(3,2,false)
	check(game.feedback=="miss","wrong pad is a miss")
	start()
	for i: int in 13:
		at(notes[i].time)
		key(KEY_Z,true)
		key(KEY_Z,false)
	check(game.judge.fever,"clean chain")
	at(notes[13].time+.14)
	check(not game.judge.fever and game.judge.clean_chain==0,"miss breaks fever")
	start()
	for n: Dictionary in notes:
		if n.event.type=="chord":
			at(n.time)
			key(KEY_RIGHT,true)
			at(n.time+.027)
			key(KEY_LEFT,true)
			key(KEY_LEFT,false)
			key(KEY_RIGHT,false)
			check(game.feedback=="perfect","two arrow slam")
			break

func run() -> void:
	validate()
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.path = "user://heist-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	clock = root.get_node("Conductor")
	autoplay(true)
	autoplay(false)
	edge_cases()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.prefs.path))
	print("Heist: %d checks, %d failures"%[checks,errors])
	quit(1 if errors else 0)
