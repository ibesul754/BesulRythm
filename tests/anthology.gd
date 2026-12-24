extends SceneTree

var checks: int = 0
var failures: int = 0

func expect(ok: bool,message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var roster: Array[StageConfig] = []
	var paths: PackedStringArray = ProjectSettings.get_setting("parade/stages")
	expect(paths.size()==25,"complete roster")
	for i: int in paths.size():
		var raw: Dictionary = StageConfig.read_map(paths[i])
		expect(StageConfig.validate(raw)=="","valid "+paths[i])
		expect(raw.id==({9:"duel_iron",10:"duel_brass"}.get(i,"stage_%02d"%(i+1))),"unique stage id")
		expect(raw.bpm==[120,88,112,128,142,150,156,138,162,140,158,91.998496,134,154,142,156,168,115,112,112,100.1647,128,130,97,122][i],"intended tempo")
		for key: String in ["scene_path","theme_path","audio_path","menu_path"]:
			var file: String = raw.get(key,"res://assets/audio/music/menu.wav") if key=="menu_path" else raw[key]
			expect(ResourceLoader.exists(file),file)
		for file: String in raw.characters:
			expect(load(file) is CharacterConfig,file)
		for file: String in raw.sfx.values():
			expect(load(file) is AudioStreamWAV,file)
		var stage: StageConfig = StageConfig.open(paths[i])
		roster.append(stage)
		expect((stage.music is AudioStreamMP3 if stage.category>=3 else stage.music is AudioStreamWAV) and stage.music.get_length()>40,"full song")
		expect(stage.theme.resource_path==raw.theme_path and stage.scene.resource_path==raw.scene_path,"no fallback")
		expect(stage.music.resource_path==raw.audio_path,"correct song")
		for actor: CharacterConfig in stage.characters:
			var copy: CharacterConfig = actor.duplicate() as CharacterConfig
			copy.sprite_folder = "res://absent"
			for state: String in ["idle","anticipation","hit","miss","good","celebrate"]:
				copy.set(state,null)
				copy.load_sprites()
				expect(copy.pose(state)==null,"procedural "+actor.display_name+" "+state)
			copy.hit = GradientTexture1D.new()
			expect(copy.pose("hit")!=null and copy.pose("idle")==null,"pose override")
		var judge: Judgment = Judgment.new()
		judge.setup(stage.events,stage.bpm,stage.windows,stage.options.get("tempo_map",[]))
		var previous: float = -1
		for note: Dictionary in judge.notes:
			expect(previous<note.time and note.time+.135<stage.music.get_length(),"note order and tail")
			previous = note.time
			var result: Dictionary
			var e: Dictionary = note.event
			if stage.mode=="saber":
				if e.type=="twin":
					expect(judge.strike(note.time,0,Vector2.ZERO,false,"",false,e.left).is_empty(),"twin armed")
					result = judge.strike(note.time,1,Vector2.ZERO,false,"",false,e.right)
				else:
					result = judge.strike(note.time,e.get("hand",0),Vector2.ZERO,false,"",false,e.direction)
			elif stage.mode=="echo":
				result = judge.release(note.time) if e.type=="hold_end" else judge.tap(note.time)
			else:
				var target: Vector2 = Vector2.ZERO
				result = judge.release(note.time) if e.type=="hold_end" else judge.strike(note.time,int(e.type in ["right","counter"] or e.get("gesture")=="double"),target)
				if e.type in ["chord","clash"]:
					expect(result.is_empty(),"first chord hand")
					result = judge.strike(note.time,1,target)
			expect(result.grade=="perfect" and result.delta_ms==0,"exact chart hit")
		if stage.mode=="arena":
			for e: Dictionary in stage.events:
				expect(e.warn>0 and (e.beat+e.duration)*60.0/stage.bpm<stage.music.get_length(),"attack warning and tail")
				expect(is_finite(ArenaState.distance(e,.5,Vector2(640,360))),"finite collision")
			judge.arena_cleared = judge.arena_total
		expect(judge.accuracy()==100 and judge.best==judge.notes.size(),"complete "+stage.title)
	for stage: StageConfig in roster:
		var view: Node = stage.scene.instantiate()
		root.add_child(view)
		view.setup(stage,roster)
		var sample: Judgment = Judgment.new()
		sample.setup(stage.events,stage.bpm,stage.windows)
		view.bind(sample)
		for result: String in ["perfect","miss","good"]:
			view.animate(.1,.3,0,0,result,false,22,false,true)
			await process_frame
		view.queue_free()
	mechanics()
	records()
	print("Anthology: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)

func mechanics() -> void:
	var events: Array[Dictionary] = [{"type":"call","beat":0},{"type":"single","beat":1},
		{"type":"double","beat":2},{"type":"burst","beat":3,"spacing":.4},
		{"type":"hold_start","beat":5},{"type":"hold_end","beat":7}]
	var judge: Judgment = Judgment.new()
	judge.setup(events,120,Judgment.DEFAULT_WINDOWS)
	expect(judge.notes.size()==8,"group subdivisions")
	for i: int in 6:
		var error: float = [-45.,95.,-112.,19.,-77.,116.][i]
		var result: Dictionary = judge.tap([.5,1.,1.25,1.5,1.7,1.9][i]+error*.001)
		expect(result.grade==["perfect","good","early","perfect","good","late"][i],"tap tier")
		expect(absf(result.delta_ms-error)<.00001,"signed tap")
	expect(judge.release(2.4).is_empty(),"unpaired release ignored")
	expect(judge.tap(2.46).grade=="perfect" and not judge.held.is_empty(),"hold starts")
	expect(judge.tap(3.5).grade=="miss","cannot tap a release")
	var end: Dictionary = judge.release(3.582)
	expect(end.grade=="good" and absf(end.delta_ms-82)<.0001,"signed release")
	expect(judge.release(3.6).is_empty(),"no double release")
	for delay: float in [-136.,-135.,-95.,-45.,0.,45.,95.,135.,136.]:
		judge = Judgment.new()
		judge.setup([{"beat":1,"type":"hold_start"},{"beat":3,"type":"hold_end"}],120,Judgment.DEFAULT_WINDOWS)
		judge.tap(.5)
		end = judge.release(1.5+delay*.001)
		expect(end.grade==judge.grade(delay) and absf(end.delta_ms-delay)<.0001,"hold boundary")
		expect(judge.held.is_empty(),"release clears hold")
	judge = Judgment.new()
	judge.setup([{"beat":1,"type":"hold_start"},{"beat":3,"type":"hold_end"}],120,Judgment.DEFAULT_WINDOWS)
	judge.tap(.5)
	expect(judge.expire(1.636).size()==1 and judge.held.is_empty(),"timeout")
	judge.setup([{"type":"hold","beat":2,"duration":1.5}],120,Judgment.DEFAULT_WINDOWS)
	expect(judge.tap(1.0).grade=="perfect" and judge.release(1.75).grade=="perfect","compact hold")
	var map: Dictionary = StageConfig.read_map("res://beatmaps/stage_04.json")
	for bad: Array in [[{"type":"hold_end","beat":1}],[{"type":"hold_start","beat":2}],
			[{"type":"burst","beat":0,"spacing":0}],[{"type":"double","beat":0},{"type":"single","beat":.25}]]:
		map.events = bad
		expect(StageConfig.validate(map)!="","reject invalid sequence")

func records() -> void:
	var settings: Preferences = Preferences.new()
	settings.path = "user://test-%d.cfg"%Time.get_ticks_usec()
	settings.global_offset_ms = -21
	var round_one: Judgment = Judgment.new()
	round_one.setup([{"type":"single","beat":2}],120,Judgment.DEFAULT_WINDOWS)
	round_one.tap(1.0)
	settings.record("a",round_one)
	var worse: Judgment = Judgment.new()
	worse.setup([{"type":"single","beat":2}],120,Judgment.DEFAULT_WINDOWS)
	worse.tap(.929)
	settings.record("a",worse)
	settings.record("b",worse)
	var restored: Preferences = Preferences.new()
	restored.path = settings.path
	restored.restore()
	expect(restored.records.a.grade=="SUPERB!" and restored.records.a.score==100000,"never downgrade")
	expect(restored.records.b.grade=="OK" and restored.records.b.accuracy==75,"independent scores")
	expect(not restored.records.has("c") and restored.global_offset_ms==-21,"settings retained")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))
