extends SceneTree

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func run() -> void:
	test_timing()
	test_windows()
	test_map()
	test_art()
	test_loop()
	print("%d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func test_timing() -> void:
	var clock: Node = root.get_node("Conductor")
	for bpm: float in [60., 120., 127.5, 213.25]:
		clock.bpm = bpm
		expect(is_equal_approx(clock.seconds_to_beats(60),bpm),"BPM")
		for beat: float in [-1.25,0.,.5,1.,43.125,1024.75]:
			var seconds: float = clock.beats_to_seconds(beat)
			expect(absf(seconds/60.0*bpm-beat) < 1.0e-9,"seconds")
			expect(absf(clock.seconds_to_beats(seconds)-beat)<1.0e-9,"round trip")
	clock.bpm = 120
	clock._set_time(-.125)
	expect(clock.beat_phase==.75,"negative offset phase")
	clock._set_time(4.25)
	expect(clock.current_bar==2 and clock.beat_phase==.5,"bar and phase")
	expect(Preferences.correction([500.,38.,40.,42.]) == -41.0,"median correction ignores outlier")

func test_windows() -> void:
	var j: Judgment = Judgment.new()
	for sign_value: float in [-1.,1.]:
		for limit: float in [0.,44.999,45.]:
			expect(j.grade(sign_value*limit)=="perfect","inclusive perfect")
		for limit: float in [45.001,95.]:
			expect(j.grade(sign_value*limit)=="good","inclusive good")
		for limit: float in [95.001,135.]:
			expect(j.grade(sign_value*limit)==("early" if sign_value<0 else "late"),"borderline sign")
		expect(j.grade(sign_value*135.001)=="miss","miss")
	expect(j.grade(90,2)=="perfect","window_scale")
	j.setup([{"type":"hit","beat":2},{"type":"hit","beat":3},{"type":"hit","beat":4}],120,Judgment.DEFAULT_WINDOWS)
	var early: Dictionary = j.tap(.968)
	var late: Dictionary = j.tap(1.595)
	expect(early.grade=="perfect" and absf(early.delta_ms+32)<.00001,"negative error")
	expect(late.grade=="good" and absf(late.delta_ms-95)<.00001,"positive error")
	expect(j.expire(2.135).is_empty(),"inclusive tail")
	expect(j.expire(2.1351).size()==1 and j.count("miss")==1,"expired note")
	expect(j.best==2 and j.combo==0 and j.history.size()==3,"combo breaks")
	expect(j.tap(2.2).stray and j.history.size()==3,"cannot hit twice")
	j = Judgment.new()
	j.setup([{"type":"hit","beat":1},{"type":"hit","beat":1.5}],120,Judgment.DEFAULT_WINDOWS)
	expect(j.tap(.630).grade=="early","nearest note wins overlapping windows")
	for percent: int in [69,70,89,90,100]:
		j.points = percent*.02
		expect(j.rank()==("SUPERB!" if percent>=90 else ("OK" if percent>=70 else "Try Again")),"rank threshold")

func test_map() -> void:
	var path: String = "res://beatmaps/stage_01.json"
	var raw: Dictionary = StageConfig.read_map(path)
	expect(StageConfig.validate(raw)=="","shipped chart")
	var stage: StageConfig = StageConfig.open(path)
	expect(stage.music.get_length()==52.0 and stage.events.size()==118,"song and events")
	expect(stage.count_in==4 and stage.events.back().beat==98,"count and finale")
	expect(stage.windows==Judgment.DEFAULT_WINDOWS,"window defaults")
	for name: String in stage.sounds:
		var wav: AudioStreamWAV = stage.sounds[name] as AudioStreamWAV
		expect(wav!=null and wav.format==AudioStreamWAV.FORMAT_16_BITS,"PCM "+name)
	for change: Dictionary in [{"bpm":0},{"beats_per_bar":1.2},{"id":null},{"sfx":[]},
			{"offset_ms":"bad"},{"windows_ms":[50,20,10]},{"events":[]},
			{"events":[{"beat":1,"type":"hit","window_scale":0}]},
			{"events":[{"beat":1,"type":"hit"},{"beat":0,"type":"cue"}]},
			{"events":[{"beat":1,"type":"oops"}]}]:
		var broken: Dictionary = raw.duplicate(true)
		broken.merge(change,true)
		expect(StageConfig.validate(broken)!="","invalid chart "+str(change))
	expect(StageConfig.validate(StageConfig.read_map("res://missing.json"))!="","missing map")

func test_art() -> void:
	var actor: CharacterConfig = CharacterConfig.new()
	actor.sprite_folder = "res://assets/sprites/absent"
	actor.load_sprites()
	expect(actor.idle == null,"missing folder requires no PNG")
	for state: String in ["idle","anticipation","hit","good","miss","celebrate"]:
		expect(actor.pose(state)==null,"procedural fallback "+state)
	var copy: CharacterConfig = actor.duplicate() as CharacterConfig
	copy.idle = GradientTexture1D.new()
	expect(copy.pose("idle")!=null and copy.pose("miss")==null,"pose-specific replacement")

func test_loop() -> void:
	var clock: Node = root.get_node("Conductor")
	var announced: Array[float] = []
	var audible: Array[float] = []
	clock.event_triggered.connect(func(event: Dictionary) -> void: announced.append(event.beat))
	clock.event_due.connect(func(event: Dictionary) -> void: audible.append(event.beat))
	var events: Array[Dictionary] = [{"type":"cue","beat":0.0}]
	clock.start(StageConfig.silence(1.0),120,4,true,events)
	clock._dispatch(2.1,1.95)
	expect(announced == [0.,2.] and audible == [0.],"lookahead across loop seam")
	clock._dispatch(2.2,2.05)
	expect(audible == [0.,2.] and events[0].beat == 0,"loop delivery without chart mutation")
	clock.stop()
