extends SceneTree
## Drive the actual unhandled input path at fixed points on the audio clock.
var game: Node
var clock: Node
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",description)

func mouse(at: Vector2,down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event,true)

func touch(index: int,down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.position = Vector2(752,356)
	event.index = index
	event.pressed = down
	root.push_input(event,true)

func click(at: Vector2) -> void:
	mouse(at,true)
	mouse(at,false)

func seek(beat: float) -> void:
	clock._set_time(clock.beats_to_seconds(beat))
	game._expire(clock.song_time_sec)

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.path = "user://controls-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	clock = root.get_node("Conductor")
	click(Vector2(640,637))
	expect(game.screen==game.Screen.SELECT,"mouse to collection")
	click(Vector2(876,271))
	var deadline: int = Time.get_ticks_msec()+5000
	while (game.wipe>0 or game.screen!=game.Screen.PLAY) and Time.get_ticks_msec()<deadline:
		await process_frame
	expect(game.current==3 and game.screen==game.Screen.PLAY,"fourth poster")
	clock.pause(true)
	seek(18)
	mouse(Vector2(749,334),true)
	expect(not game.judge.held.is_empty(),"mouse hold")
	seek(19.5)
	mouse(Vector2(875,403),false)
	expect(game.judge.count("perfect")==2,"mouse release")
	seek(26)
	touch(3,true)
	touch(4,false)
	expect(not game.judge.held.is_empty(),"different finger cannot release hold")
	seek(27.5)
	touch(3,false)
	expect(game.judge.count("perfect")==4,"touch release")
	click(Vector2(1085,53))
	expect(not game.prefs.assist and game.judge.strays==0,"assist consumes input")
	seek(34)
	touch(2,true)
	expect(not game.judge.held.is_empty(),"second hold acquired")
	game._pause(true)
	touch(2,false)
	game._pause(false)
	expect(game.judge.held.is_empty(),"paused release does not stick")
	game._pause(true)
	game._action("select")
	expect(game.screen==game.Screen.SELECT and game.prefs.records.is_empty(),"abandon leaves scores alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.prefs.path))
	print("Controls: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
