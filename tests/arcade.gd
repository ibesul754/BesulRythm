extends SceneTree
## Timing edges, spatial boundaries and the actual touch path use the same game objects.
var checks: int = 0
var failures: int = 0
var game: Node
var clock: Node
var judge: Judgment = Judgment.new()
var paths: PackedStringArray = ProjectSettings.get_setting("parade/stages")

func _initialize() -> void:
	run.call_deferred()

func expect(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",description)

func setup(e: Dictionary) -> void:
	judge.setup([e],120,Judgment.DEFAULT_WINDOWS)

func chords() -> void:
	var event: Dictionary = {"type":"chord","beat":2.0}
	for times: Array in [[0,40,"perfect"],[-80,-40,"good"],[0,41,"half"],[55,95,"good"],[62,96,"half"]]:
		setup(event)
		expect(judge.strike(1+.001*times[0],0,Vector2.ZERO).is_empty(),"left waits")
		var hit: Dictionary = judge.strike(1+.001*times[1],1,Vector2.ZERO)
		expect(hit.grade==times[2],"spread and timing tier")
		expect(judge.history.size()==1,"one result per chord")
		if times[0]==-80:
			expect(absf(hit.delta_ms+80)<.00001,"signed worst hand")
	setup(event)
	judge.strike(1,1,Vector2.ZERO)
	judge.strike(1.01,1,Vector2.ZERO)
	expect(judge.expire(1.04).is_empty(),"exact boundary stays open")
	expect(judge.expire(1.041)[0].grade=="half","one hand counts once")
	judge.strike(1.05,0,Vector2.ZERO)
	expect(judge.strays==0 and judge.accuracy()==50,"no stray from late partner")
	setup(event)
	expect(judge.expire(1.136)[0].grade=="miss","absent chord")
	setup({"type":"right","beat":2})
	expect(judge.strike(1,0,Vector2.ZERO).grade=="miss","wrong side")

func flow() -> void:
	var circle: Dictionary = {"type":"circle","x":.25,"y":.5,"beat":2}
	var start: Vector2 = ArcadeChart.point(circle)
	setup(circle)
	expect(judge.strike(1,0,start+Vector2(51,0)).grade=="miss","outside radius")
	expect(judge.strike(1,0,start+Vector2(50,0)).grade=="perfect","inclusive seal")
	var twin: Dictionary = {"type":"twin","x":.25,"y":.5,"x2":.75,"y2":.5,"beat":2}
	setup(twin)
	judge.strike(1,101,start,true)
	expect(judge.strike(1.02,102,start,true).is_empty(),"touch must cover both")
	expect(judge.strike(1.03,102,ArcadeChart.point(twin,true),true).grade=="perfect","distinct touches")
	var slide: Dictionary = {"type":"slider","path":[[.25,.5],[.75,.5]],"duration":2,"beat":2}
	setup(slide)
	expect(ArcadeChart.curve(slide,.5)==ArcadeChart.FIELD.get_center(),"linear midpoint")
	judge.strike(1,0,start)
	expect(judge.trace(1.08,Vector2.ZERO,120,true).is_empty(),"short tracking gap")
	expect(judge.trace(1.09,Vector2.ZERO,120,true).grade=="miss","broken tracking")
	setup(slide)
	judge.strike(1,0,start)
	expect(judge.trace(1.5,ArcadeChart.curve(slide,.5),120,false).grade=="miss","early release")
	setup(slide)
	judge.strike(.965,0,start)
	var end: Dictionary = {}
	for i: int in range(1,101):
		end = judge.trace(1+i*.01,ArcadeChart.curve(slide,i*.01),120,true)
	expect(end.grade=="perfect" and absf(end.delta_ms+35)<.00001,"trace preserves head timing")
	var chart: Dictionary = StageConfig.read_map(paths[10])
	for invalid: Dictionary in [{"type":"circle","beat":0,"x":1.1,"y":0},{"type":"slider","beat":0,"duration":2,"path":[[0,1]]},{"type":"twin","beat":0,"x":0,"y":0}]:
		chart.events = [invalid]
		expect(StageConfig.validate(chart)!="","reject invalid flow event")
	chart.events = [slide,{"type":"circle","beat":3,"x":0,"y":0}]
	expect(StageConfig.validate(chart)!="","overlap rejected")

func arena() -> void:
	var source: Dictionary = StageConfig.read_map(paths[7])
	var first: Dictionary = source.events[0]
	for key: String in ["width","warn","angle","shape"]:
		var bad: Dictionary = source.duplicate(true)
		bad.events[0].erase(key)
		expect(StageConfig.validate(bad)!="","invalid laser "+key)
	var stage: StageConfig = StageConfig.open(paths[7])
	var field: ArenaState = ArenaState.new()
	judge.setup(stage.events,stage.bpm,stage.windows)
	field.setup(stage,judge)
	field.advance(first.beat-.01,Vector2.ZERO)
	expect(field.hp==6,"telegraph safe")
	field.advance(8.5,Vector2.ZERO)
	expect(field.hp==5 and judge.damage==1,"damage has i-frames")
	field = ArenaState.new()
	field.setup(stage,judge)
	field.hero.x += 33
	field.advance(8.7,Vector2.ZERO)
	expect(field.hp==6 and judge.grazes==1,"once per attack")
	field = ArenaState.new()
	field.setup(stage,judge)
	field.advance(7.99,Vector2.ZERO)
	expect(field.dash(7.99,Vector2.RIGHT),"dash")
	field.advance(8.21,Vector2.ZERO)
	expect(field.hp==6 and field.hero.x>710 and field.trail.size()>0,"cross laser safely")
	expect(not field.dash(8.21,Vector2.LEFT) and field.dash(10,Vector2.LEFT),"beat cooldown")
	var wall: Dictionary = {"shape":"wall","side":"left","opening":.35,"gap":.5,"width":40}
	expect(ArenaState.distance(wall,.5,ArenaState.FIELD.get_center())>70,"wall opening")
	expect(ArenaState.distance(wall,.5,Vector2(640,122))==0,"wall solid")
	var saw: Dictionary = {"shape":"saw","x":.5,"y":.5,"angle":0,"turn":180,"width":22}
	expect(ArenaState.distance(saw,.5,Vector2(640,215))<0,"saw rotates")
	var burst: Dictionary = {"shape":"burst","x":0,"y":0,"rays":8,"width":22}
	expect(ArenaState.distance(burst,.1,ArenaState.FIELD.position+Vector2(130,0))<0,"corner burst")

func touch(index: int,p: Vector2,down: bool) -> void:
	var input: InputEventScreenTouch = InputEventScreenTouch.new()
	input.index = index
	input.pressed = down
	input.position = p
	root.push_input(input,true)

func launch(index: int) -> void:
	game.current = index
	game.stage = game.roster[index]
	game._play()
	clock.pause(true)

func integration() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.prefs.path = "user://arcade-%d.cfg"%OS.get_process_id()
	root.add_child(game)
	clock = root.get_node("Conductor")
	for i: int in paths.size():
		setup({"type":"left","beat":2})
		judge.strike(1,0,Vector2.ZERO)
		game.prefs.record(game.roster[i].id,judge)
	var prefs: Preferences = Preferences.new()
	prefs.path = game.prefs.path
	prefs.restore()
	expect(prefs.records.size()==12,"twelve persistent grades")
	for stage: StageConfig in game.roster:
		expect(prefs.records[stage.id].score==100000,"best "+stage.title)
	for i: int in [6,10,11]:
		launch(i)
		for note: Dictionary in game.judge.notes:
			var e: Dictionary = note.event
			if e.type not in ["chord","twin"]:
				continue
			clock._set_time(note.time)
			var a: Vector2 = ArcadeChart.point(e) if i==10 else (HeistControls.CENTERS[0] if i==11 else Vector2(300,315))
			var b: Vector2 = ArcadeChart.point(e,true) if i==10 else (HeistControls.CENTERS[2] if i==11 else Vector2(815,315))
			touch(3,a,true)
			clock._set_time(note.time+.037)
			touch(8,b,true)
			touch(3,a,false)
			touch(8,b,false)
			expect(game.judge.count("perfect")==1 and game.judge.strays==0,"touch chord "+str(i+1))
			break
	launch(7)
	touch(2,Vector2(300,350),true)
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = 2
	drag.position = Vector2(356,293)
	root.push_input(drag,true)
	touch(5,Vector2(918,300),true)
	expect(game.view.arena.dash_vector.y<-.6,"drag and dash")
	touch(2,drag.position,false)
	expect(game.touch_axis==Vector2.ZERO,"touch release")
	launch(11)
	expect(clock.player.stream is AudioStreamMP3 and absf(clock.player.stream.get_length()-109.546667)<.001,"gapless MP3 duration")
	expect(is_equal_approx(clock.stage_offset_sec,-.38551),"MP3 downbeat")
	expect(game.judge.notes.size()==232,"complete custom map")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.prefs.path))

func run() -> void:
	chords()
	flow()
	arena()
	integration()
	print("Arcade: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
