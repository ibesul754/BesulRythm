extends SceneTree
## Xbox input, TV geometry, Web preset and wrapper contract.
var checks: int = 0
var failures: int = 0
var game: Node
var clock: Node

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func button(code: JoyButton,pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = pressed
	root.push_input(event,true)

func tap(code: JoyButton) -> void:
	button(code,true)
	button(code,false)

func move(axis: JoyAxis,value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	root.push_input(event,true)

func validate_files() -> void:
	var bindings: Dictionary = {
		"ui_accept":[0],"ui_cancel":[1],"ui_left":[13,-1],"ui_right":[14,-1],
		"ui_up":[11,-2],"ui_down":[12,-2],"move_left":[13,-1],"move_right":[14,-1],
		"move_up":[11,-2],"move_down":[12,-2],"mode_prev":[9],"mode_next":[10],
		"pause":[6],"restart":[4],"hand_left":[2,9,-5],"hand_right":[0,10,-6],
		"dash":[0,10,-6],"vault_tap":[0],"vault_double":[2,10],"vault_hold":[-6],
		"toggle_assist":[3],"toggle_foley":[3]}
	for action: String in bindings:
		check(InputMap.has_action(action),"missing action "+action)
		var found: Array[int] = []
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				found.append(event.button_index)
			elif event is InputEventJoypadMotion:
				found.append(-1-event.axis)
		for required: int in bindings[action]:
			check(required in found,"binding %s %d"%[action,required])
	var xml: XMLParser = XMLParser.new()
	check(xml.open("res://xbox_uwp/Package.appxmanifest")==OK,"manifest readable")
	var stack: Array[String] = []
	var families: Array[String] = []
	var identity: bool = false
	var phone_identity: bool = false
	var result: Error = xml.read()
	while result==OK:
		if xml.get_node_type()==XMLParser.NODE_ELEMENT:
			var name: String = xml.get_node_name()
			if name=="Identity":
				identity = xml.get_named_attribute_value("ProcessorArchitecture")=="x64"
			if name=="mp:PhoneIdentity":
				phone_identity = xml.get_named_attribute_value("PhoneProductId").length()==36 and xml.get_named_attribute_value("PhonePublisherId").length()==36
			if name=="TargetDeviceFamily":
				families.append(xml.get_named_attribute_value("Name"))
			if not xml.is_empty():
				stack.append(name)
		elif xml.get_node_type()==XMLParser.NODE_ELEMENT_END:
			check(not stack.is_empty() and stack.pop_back()==xml.get_node_name(),"manifest element closes")
		result = xml.read()
	check(result==ERR_FILE_EOF and stack.is_empty() and identity,"well-formed x64 manifest")
	check(phone_identity,"UWP phone identity metadata for MSBuild APPX1673")
	check("Windows.Universal" in families and "Windows.Xbox" in families,"device families")
	var preset: ConfigFile = ConfigFile.new()
	check(preset.load("res://export_presets.cfg")==OK and preset.get_value("preset.0","platform")=="Web","Web preset")
	check(preset.get_value("preset.0.options","variant/thread_support")==false,"single threaded")
	check(preset.get_value("preset.0","export_path")=="xbox_uwp/www/index.html","packaged output")
	for tile: String in ["Square150x150Logo","Square44x44Logo","StoreLogo","SplashScreen"]:
		var image: Image = Image.load_from_file("res://xbox_uwp/Assets/"+tile+".png")
		check(image!=null and not image.is_empty(),tile)

func navigation() -> void:
	tap(JOY_BUTTON_DPAD_RIGHT)
	check(game.using_pad and game.selected==2,"right from play to settings")
	tap(JOY_BUTTON_A)
	check(game.screen==game.Screen.SETTINGS,"open settings")
	move(JOY_AXIS_LEFT_Y,.8)
	move(JOY_AXIS_LEFT_Y,.7)
	move(JOY_AXIS_LEFT_Y,0)
	check(game.selected==2,"one navigation edge per tilt")
	tap(JOY_BUTTON_A)
	check(game.prefs.effects==80,"edit volume")
	tap(JOY_BUTTON_B)
	tap(JOY_BUTTON_DPAD_LEFT)
	tap(JOY_BUTTON_A)
	check(game.screen==game.Screen.CALIBRATE,"left from play to calibration")
	clock.pause(true)
	clock._set_time(0.0)
	for i: int in game.stage.calibration_taps:
		clock._set_time((i+1)*.5+.04)
		tap(JOY_BUTTON_A)
	check(game.screen==game.Screen.SAVED and game.prefs.global_offset_ms==-40,"controller TV latency correction")
	tap(JOY_BUTTON_A)
	check(game.screen==game.Screen.TITLE,"return home")
	tap(JOY_BUTTON_A)
	check(game.screen==game.Screen.SELECT and game.selected==0,"confirm into collection")
	tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.tab==1 and game.visible_ids==[7,8],"RB category")
	tap(JOY_BUTTON_LEFT_SHOULDER)
	check(game.tab==0,"LB category")
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_DPAD_LEFT)
	check(game.selected==3,"grid focus")
	var tx: Transform2D = root.canvas_transform
	check(tx.origin.is_equal_approx(Vector2(64,36)) and (tx*Vector2(1280,720)).is_equal_approx(Vector2(1216,684)),"5 percent safe zone")
	tap(JOY_BUTTON_A)
	check(game.current==3 and game.wipe>0,"confirm card")
	game.wipe = 0
	game._play()
	tap(JOY_BUTTON_START)
	check(game.screen==game.Screen.PAUSE and not clock.is_playing,"pause")
	tap(JOY_BUTTON_B)
	check(game.screen==game.Screen.PLAY and clock.is_playing,"resume")
	var before: Judgment = game.judge
	tap(JOY_BUTTON_BACK)
	check(before!=game.judge,"View restarts")
	game._results()
	tap(JOY_BUTTON_B)
	check(game.screen==game.Screen.SELECT,"results to gallery")

func start(index: int) -> void:
	game.current = index
	game.stage = game.roster[index]
	game._play()
	clock.pause(true)
	clock._set_time(0.0)
	check(game.view.gamepad,"controller HUD "+str(index+1))

func seek(seconds: float) -> void:
	clock._set_time(seconds)
	game._expire(seconds)

func replay(index: int) -> void:
	start(index)
	var slams: int = 0
	for note: Dictionary in game.judge.notes:
		seek(note.time)
		var e: Dictionary = note.event
		match e.get("gesture",e.type):
			"hold_start":
				move(JOY_AXIS_TRIGGER_RIGHT,.37)
				check(game.judge.held.is_empty(),"trigger deadband")
				move(JOY_AXIS_TRIGGER_RIGHT,.8)
				move(JOY_AXIS_TRIGGER_RIGHT,.44)
				check(not game.judge.held.is_empty(),"trigger hysteresis")
			"hold_end": move(JOY_AXIS_TRIGGER_RIGHT,.1)
			"left","double": tap(JOY_BUTTON_X)
			"chord":
				match slams%3:
					0:
						game.bridge.read([0,0,0,.92,.92])
						game.bridge.read([0,0,0,0,0])
					1:
						button(JOY_BUTTON_LEFT_SHOULDER,true)
						tap(JOY_BUTTON_RIGHT_SHOULDER)
						button(JOY_BUTTON_LEFT_SHOULDER,false)
					2:
						button(JOY_BUTTON_X,true)
						tap(JOY_BUTTON_A)
						button(JOY_BUTTON_X,false)
				slams += 1
			_: tap(JOY_BUTTON_A)
	check(game.judge.count("perfect")==game.judge.notes.size() and game.judge.strays==0,"pad full combo stage "+str(index+1))

func arena(index: int) -> void:
	start(index)
	move(JOY_AXIS_LEFT_X,.64)
	check(game._axis().x>.4 and game._axis().x<.7,"proportional motion")
	move(JOY_AXIS_LEFT_X,0)
	button(JOY_BUTTON_DPAD_UP,true)
	button(JOY_BUTTON_DPAD_RIGHT,true)
	check(game._axis().is_equal_approx(Vector2(1,-1).normalized()),"diagonal d-pad")
	seek(.1)
	tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.view.arena.dash_at==clock.song_beat,"dash")
	button(JOY_BUTTON_DPAD_UP,false)
	button(JOY_BUTTON_DPAD_RIGHT,false)
	start(index)
	var arena_state: ArenaState = game.view.arena
	var origin: Vector2 = arena_state.hero
	# Simulate native host packets received between two presentation frames.
	game.bridge.read([0,1,0,0,0])
	seek(.08)
	game.bridge.read([0,0,0,0,0])
	check(arena_state.hero.x>origin.x+20,"stick motion between frames")
	game.bridge.read([64+4,0,0,0,0])
	check(arena_state.dash_vector==Vector2.UP,"same-frame D-pad and A dash")
	seek(.19)
	game.bridge.read([0,0,0,0,0])
	check(arena_state.hero.y<origin.y-80,"dash changes position")
	seek(1.25)
	game.bridge.read([256,0,0,0,.9])
	check(arena_state.dash_vector==Vector2.LEFT,"same-frame D-pad and RT dash")
	game.bridge.read([0,0,0,0,0])
	tap(JOY_BUTTON_Y)
	check(game.view.show_fps,"Y enables performance readout")
	var ready: float = arena_state.dash_at+game.stage.options.cooldown
	var bps: float = game.stage.bpm/60.0
	arena_state.request_dash(ready-.12*bps,Vector2.DOWN)
	check(arena_state.queued_direction==Vector2.ZERO,"early dash rejected")
	arena_state.request_dash(ready-.06*bps,Vector2.DOWN)
	check(arena_state.queued_direction==Vector2.DOWN,"buffer captures intended direction")
	arena_state.advance(ready+.03,Vector2.LEFT)
	check(arena_state.dash_vector==Vector2.DOWN and is_equal_approx(arena_state.dash_at,ready),"buffer fires on cooldown boundary")
	check(arena_state.queued_direction==Vector2.ZERO,"dash consumed once")
	game.bridge.read([64,.6,0,0,.9])
	game.bridge.read([-1,0,0,0,0])
	check(game.screen==game.Screen.PAUSE and not clock.is_playing,"host interruption pauses arena")
	check(game.pad.down.is_empty() and game.pad.axis()==Vector2.ZERO,"disconnect clears controls")
	game.bridge.read([4,0,0,0,0])
	check(game.screen==game.Screen.PAUSE,"reconnection press cannot unpause")
	game.bridge.read([0,0,0,0,0])
	game.bridge.read([1,0,0,0,0])
	game.bridge.read([0,0,0,0,0])
	check(game.screen==game.Screen.PLAY and clock.is_playing,"neutral then Start resumes")

func flow(index: int) -> void:
	start(index)
	var pad: ParadePad = game.pad
	var p: Vector2 = game.pointer_pos
	move(JOY_AXIS_LEFT_X,-1)
	check(pad.aim(p,.016,game.judge,0,2).x<p.x,"cursor follows stick")
	move(JOY_AXIS_LEFT_X,0)
	var elapsed: float = 0
	for note: Dictionary in game.judge.notes:
		var e: Dictionary = note.event
		p = ArcadeChart.point(e)
		# Move using only analog events at 60 Hz, including the widest jumps.
		while elapsed<note.time:
			var dt: float = minf(1.0/60,note.time-elapsed)
			elapsed += dt
			var direction: Vector2 = (p-game.pointer_pos).limit_length(65)/65
			move(JOY_AXIS_LEFT_X,direction.x)
			move(JOY_AXIS_LEFT_Y,direction.y)
			game.pointer_pos = pad.aim(game.pointer_pos,dt,game.judge,clock.seconds_to_beats(elapsed),game.stage.options.approach)
		move(JOY_AXIS_LEFT_X,0)
		move(JOY_AXIS_LEFT_Y,0)
		seek(note.time)
		check(game.pointer_pos.distance_to(p)<game.judge.radius,"reach seal at beat "+str(e.beat))
		if e.type=="slider":
			button(JOY_BUTTON_A,true)
			for step: int in range(1,21):
				clock._set_time(clock.beats_to_seconds(e.beat+e.duration*step/20.0))
				game.pointer_pos = pad.aim(game.pointer_pos,.016,game.judge,clock.song_beat,2)
				game._trace(true)
			elapsed = clock.song_time_sec
			button(JOY_BUTTON_A,false)
		elif e.type=="twin":
			tap(JOY_BUTTON_X)
			tap(JOY_BUTTON_A)
		else:
			tap(JOY_BUTTON_LEFT_SHOULDER)
	check(game.judge.count("perfect")==game.judge.notes.size(),"seal and rail stage "+str(index+1))

func run() -> void:
	validate_files()
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.path = "user://pad-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	clock = root.get_node("Conductor")
	navigation()
	for index: int in 7:
		replay(index)
	arena(7)
	arena(8)
	flow(9)
	flow(10)
	replay(11)
	var muted: bool = game.prefs.heist_muted
	game.bridge.read([32,0,0,0,0])
	game.bridge.read([0,0,0,0,0])
	check(game.prefs.heist_muted!=muted,"host Y toggle")
	var finger: InputEventScreenTouch = InputEventScreenTouch.new()
	finger.position = root.canvas_transform*HeistControls.CENTERS[0]
	finger.pressed = true
	root.push_input(finger,true)
	check(not game.using_pad and game.view.pads.owners.has(100000),"touch resumes with safe-zone transform")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.prefs.path))
	print("Xbox: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
