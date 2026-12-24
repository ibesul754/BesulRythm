extends PaperMenu

enum Screen { TITLE, SELECT, PLAY, PAUSE, RESULTS, CALIBRATE, SAVED, SETTINGS }

@onready var world: Node2D = $Stage
@onready var lobby: StageSelect = $Lobby
var pad: ParadePad = ParadePad.new()
var bridge: XboxBridge = XboxBridge.new()
const SPEEDS: Array[float] = [.75,.85,1.0,1.15,1.25,1.5]
const FILTERS: Array[String] = ["ALL","NORMAL","HARD","BOSS","FAVORITES"]
var saber: SaberInput = SaberInput.new(_slice)
var resumed_at: int = 0
var resume_step: float = 0
var resume_count: int = 0
var clip: bool = false
var mark_rate: float = 1
var preview_index: int = -1
var preview_wait: float = 0
var preview_item: StageConfig
var focused: int = 0
var hints: int = 0
var chosen_rate: int = 2
var input_mode: InputModeManager = InputModeManager.new()
var speed_index: int = 2
var ranked: bool = true
var timing_error: float = INF
var slide_control: String = ""
var canvas_fill: ColorRect = ColorRect.new()
var using_pad: bool = false
var tab: int = 0
var visible_ids: Array[int] = []
var move_touch: int = -1
var last_zap: float = -INF
var touch_origin: Vector2
var touch_axis: Vector2
var view: StageView
var roster: Array[StageConfig] = []
var home: ThemeConfig
var current: int = 0
var wipe: float = 0.0
var holder: int = -1
var pending_release: bool = false
var next_kind: String = ""
var stage: StageConfig
var prefs: Preferences = Preferences.new()
var judge: Judgment
var screen: Screen = Screen.TITLE
var return_screen: Screen = Screen.TITLE
var samples: Array[float] = []
var last_click: int = -1
var feedback: String = ""
var feedback_time: float = -INF
var loud: bool = false
var caller_time: float = -INF
var intro: float = 0.0
var controls: String = "Space  /  Z  /  Tap"
var next_hit: float = INF
var next_cue: float = INF
var latch_at: float = INF

func _ready() -> void:
	Input.use_accumulated_input = false
	init_canvas()
	if not canvas:
		canvas_fill.z_index = -100
		canvas_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas_fill.position = Vector2(-2300,-1600)
		canvas_fill.size = Vector2(5900,4200)
		add_child(canvas_fill)
	else:
		canvas_fill.free()
	bridge.interrupted.connect(_pad_interrupted)
	bridge.attach(_pad_input)
	if bridge.active or OS.has_feature("xbox_web"):
		_set_pad(true)
	for file: String in ProjectSettings.get_setting("parade/stages"):
		roster.append(StageConfig.open(file))
	stage = roster[0]
	home = StageConfig.asset(ProjectSettings.get_setting("parade/theme")) as ThemeConfig
	if not home:
		home = ThemeConfig.new()
	prefs.restore()
	Words.init_fonts()
	Words.arabic = prefs.language=="ar"
	input_mode.lock = prefs.input_lock
	input_mode.active = input_mode.lock if input_mode.lock else (1 if using_pad else 2)
	_set_pad(input_mode.active==1)
	Words.touch = input_mode.active==3 or (input_mode.lock==0 and OS.has_feature("mobile"))
	get_viewport().size_changed.connect(_enable_tv)
	_enable_tv()
	lobby.palette(home)
	lobby.roster = roster
	lobby.prefs = prefs
	lobby.choices = buttons
	Conductor.event_triggered.connect(_schedule)
	Conductor.event_due.connect(_due)
	Conductor.song_finished.connect(_results)
	_title()

func _volume() -> void:
	Conductor.player.volume_db = linear_to_db(maxf(.00001,prefs.music*.01))
	Conductor.effects_gain = linear_to_db(maxf(.00001,0.0 if prefs.muted else prefs.effects*.01))
	Conductor.refresh_volume()

func _menu_music() -> void:
	resume_count = 0
	Conductor.beat_tick = false
	Conductor.pitch_fix = false
	_volume()
	Conductor.global_offset_sec = prefs.global_offset_ms*.001
	Conductor.start(roster[0].menu,roster[0].menu_bpm,4,true)
	_reset_art()

func _reset_art() -> void:
	holder = -1
	pending_release = false
	next_kind = ""
	loud = false
	feedback = ""
	feedback_time = -INF
	caller_time = -INF
	next_cue = INF
	next_hit = INF

func _title() -> void:
	_clear_preview()
	screen = Screen.TITLE
	palette(home)
	_menu_music()
	_layout()

func _select() -> void:
	_clear_preview()
	if screen not in [Screen.TITLE,Screen.SELECT]:
		_menu_music()
	screen = Screen.SELECT
	palette(home)
	_layout()
	selected = maxi(0,visible_ids.find(current))
	focused = selected
	_bar()
	keyboard = true

func _launch(index: int) -> void:
	current = index
	speed_index = chosen_rate
	stage = roster[index]
	_clear_preview()
	_sound(stage,"perfect")
	wipe = .001

func _play() -> void:
	screen = Screen.PLAY
	resume_count = 0
	saber.reset()
	clip = prefs.short_cut and stage.options.has("short_start_sec")
	ranked = speed_index>=2 and not prefs.relaxed
	mark_rate = SPEEDS[speed_index]
	Conductor.beat_tick = prefs.tick
	Conductor.pitch_fix = prefs.preserve_pitch
	timing_error = INF
	slide_control = ""
	for item: StageConfig in roster:
		if item!=stage:
			item.release_song()
	palette(stage.theme)
	if view:
		view.free()
	view = stage.scene.instantiate() as StageView
	world.add_child(view)
	view.setup(stage,roster)
	view.gamepad = using_pad
	Conductor.lookahead_sec = stage.lookahead_ms*.001
	judge = Judgment.new()
	var active_events: Array[Dictionary] = stage.segment(clip)
	judge.setup(active_events,stage.bpm,stage.windows,stage.options.get("tempo_map",[]),true)
	judge.rate = mark_rate
	judge.sync_ms = stage.options.get("sync_ms",40.0)
	latch_at = INF
	last_zap = -INF
	move_touch = -1
	touch_axis = Vector2.ZERO
	view.bind(judge)
	if judge.duel:
		judge.duel.relaxed = prefs.relaxed
		if clip:
			var total: int = 0
			for entry: Dictionary in judge.notes:
				total += 9 if entry.event.type=="clash" else (1 if entry.event.type=="parry" else (2 if entry.event.type.begins_with("hold") else 3))
			judge.duel.maximum = total
			judge.duel.hp = total
	if view.arena:
		view.arena.relaxed = prefs.relaxed
	_volume()
	Conductor.global_offset_sec = prefs.global_offset_ms*.001
	var schedule: Array[Dictionary] = active_events
	if stage.mode=="arena":
		schedule = stage.events.duplicate()
		var warnings: Dictionary = {}
		for attack: Dictionary in stage.events:
			if attack.type=="hazard":
				var when: float = maxf(0,attack.beat-attack.warn)
				if not warnings.has(when):
					warnings[when] = true
					schedule.append({"type":"charge","beat":when})
		schedule.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.beat<b.beat)
	Conductor.start(stage.music,stage.bpm,stage.beats_per_bar,false,schedule,_offset(),SPEEDS[speed_index],
			stage.options.short_start_sec if clip else 0.0, stage.options.short_end_sec if clip else 0.0,
			stage.options.get("tempo_map",[]))
	_reset_art()
	_layout()

func _pause(paused: bool) -> void:
	if slide_control!="":
		prefs.save()
	screen = Screen.PAUSE if paused else Screen.PLAY
	resume_count = 0
	saber.reset()
	if paused:
		Conductor.pause(true)
	else:
		resumed_at = Time.get_ticks_msec()
		resume_step = (Conductor.beats_to_seconds(Conductor.song_beat+1)-Conductor.song_time_sec)*1000/Conductor.rate
		resume_count = 3
		Conductor.sound(Conductor.tick_sound,1,-INF,-7)
	if paused:
		if stage.mode=="arena":
			view.arena.queued_direction = Vector2.ZERO
		move_touch = -1
		touch_axis = Vector2.ZERO
	if not paused and pending_release:
		pending_release = false
		_release(holder)
	_layout()

func _results() -> void:
	judge.finish()
	if stage.mode=="arena" and view.arena.hp>0:
		judge.arena_cleared = judge.arena_total
	judge.stage_clear = judge.duel.won if judge.duel else (view.arena.hp>0 if view.arena else judge.accuracy()>=70)
	if ranked:
		prefs.record(prefs.key(stage),judge,mark_rate)
	palette(stage.theme)
	screen = Screen.RESULTS
	_menu_music()
	_sound(stage,"cheer" if judge.stage_clear else "miss")
	_layout()

func _calibrate() -> void:
	if screen != Screen.SAVED:
		return_screen = screen
	screen = Screen.CALIBRATE
	palette(home)
	samples.clear()
	last_click = -1
	Conductor.global_offset_sec = 0
	var click: AudioStream = stage.sounds.metronome
	var duration: float = 60.0/stage.calibration_bpm
	if click is AudioStreamWAV and click.format == AudioStreamWAV.FORMAT_16_BITS:
		var track: AudioStreamWAV = click.duplicate() as AudioStreamWAV
		var pcm: PackedByteArray = track.data
		pcm.resize(roundi(duration*track.mix_rate)*(4 if track.stereo else 2))
		track.data = pcm
		click = track
	if not click:
		click = StageConfig.silence(duration)
	Conductor.player.volume_db = maxf(-8,Conductor.effects_gain)
	Conductor.start(click,60.0/click.get_length(),4,true)
	_reset_art()
	_layout()

func _tap(input_id: int = 0) -> void:
	var now: float = Conductor.sample()
	if screen == Screen.CALIBRATE:
		var index: int = roundi(Conductor.song_beat)
		if index <= last_click:
			return
		last_click = index
		samples.append((now-Conductor.beats_to_seconds(index))*1000.0)
		if samples.size() == stage.calibration_taps:
			prefs.global_offset_ms = roundf(Preferences.correction(samples))
			prefs.save()
			screen = Screen.SAVED
			_menu_music()
			Conductor.sound(stage.sounds.perfect)
			_layout()
	elif screen == Screen.PLAY:
		if Conductor.song_beat < stage.count_in:
			return
		_expire(now)
		var entry: Dictionary = judge.tap(now)
		if entry.get("event",{}).get("type") == "hold_start":
			holder = input_id
		_react(entry)

func _release(input_id: int) -> void:
	if input_id!=holder or holder<0:
		return
	if screen==Screen.PAUSE:
		pending_release = true
	elif screen==Screen.PLAY:
		holder = -1
		var entry: Dictionary = judge.release(Conductor.sample())
		if not entry.is_empty():
			_react(entry)

func _expire(now: float) -> void:
	for entry: Dictionary in judge.expire(now):
		_react(entry)
	if judge.held.is_empty():
		holder = -1

func _sound(item: StageConfig, effect: String, pitch: float=1.0) -> void:
	if item.category>=3:
		if not prefs.heist_muted or item.id!="stage_12":
			Conductor.sound(item.sounds[effect],1.0,-INF,item.options.get("sfx_db",-7.0))
	else:
		Conductor.sound(item.sounds[effect],pitch)

func _react(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	view.last_event = entry.get("event",{})
	feedback = entry.grade
	timing_error = entry.get("delta_ms",INF)
	feedback_time = Conductor.song_time_sec
	loud = feedback == "perfect" and (entry.get("event",{}).get("big",false) or judge.combo % maxi(1,t.accent_every) == 0)
	var effect: String = feedback
	var kind: String = entry.get("event",{}).get("type","")
	if stage.mode=="saber":
		if feedback in ["miss","half"]:
			effect = "miss"
		elif kind=="twin":
			effect = "chord"
		else:
			effect = "wall" if kind=="wall" else ("arc" if kind=="arc" else "perfect")
		_sound(stage,effect)
		view.call("burst",entry)
		return
	if stage.mode=="brawl":
		effect = "miss" if feedback in ["half","miss"] else ("counter" if kind=="hit" else kind)
		if feedback not in ["half","miss"] and kind in ["hold_start","hold_end"]:
			effect = "hold_tick" if kind=="hold_start" else "release"
		_sound(stage,effect if stage.sounds.has(effect) else "tap")
		return
	if stage.mode=="vault":
		if feedback in ["miss","half"]:
			effect = "miss"
		elif kind=="hold_start":
			latch_at = entry.event.beat+.5
			effect = "hold_tick"
		elif kind=="hold_end":
			effect = "release"
		elif kind=="chord":
			effect = "chord"
		else:
			effect = "double" if entry.event.get("gesture")=="double" else "tap"
		_sound(stage,effect)
		return
	if feedback!="miss" and kind.begins_with("hold"):
		effect = "charge" if kind=="hold_start" else "release"
	if feedback=="half":
		effect = "early"
	elif feedback!="miss" and kind in ["chord","clash"]:
		effect = "chord"
	elif feedback!="miss" and kind in ["left","right"]:
		effect = kind
	Conductor.sound(stage.sounds[effect])

func _schedule(event: Dictionary) -> void:
	if event.type in ["telegraph","feint","phase_change"]:
		var sound_id: String = "cue" if event.type=="telegraph" else ("feint" if event.type=="feint" else "clash")
		Conductor.sound(stage.sounds[sound_id],1,Conductor.beats_to_seconds(event.beat),stage.options.get("sfx_db",-4.0))
		return
	if event.type=="charge":
		Conductor.sound(stage.sounds.cue,1,Conductor.beats_to_seconds(event.beat))
		return
	if event.type=="hazard":
		if last_zap!=event.beat:
			Conductor.sound(stage.sounds.zap,1,Conductor.beats_to_seconds(event.beat))
			last_zap = event.beat
		return
	if event.type not in ["count","cue"]:
		return
	var sound: AudioStream = stage.sounds.metronome if event.type == "count" else stage.sounds[event.get("sound","cue")]
	if event.has("hand"):
		sound = stage.sounds[event.hand]
	Conductor.sound(sound,event.get("pitch",1.0),Conductor.beats_to_seconds(event.beat),stage.options.get("sfx_db",0.0))

func _due(event: Dictionary) -> void:
	if judge and judge.duel:
		judge.duel.cue(event)
	if event.type == "cue":
		view.cue_big = event.get("big", false)
		caller_time = Conductor.beats_to_seconds(event.beat)


func _layout() -> void:
	slide_control = ""
	clear_buttons()
	lobby.visible = screen not in [Screen.PLAY,Screen.PAUSE,Screen.RESULTS]
	lobby.choosing = screen==Screen.SELECT
	world.visible = not lobby.visible
	intro = 0.0
	match screen:
		Screen.TITLE:
			button("play","Play",640,637,271,83,t.primary,46,"play")
			button("cal","Calibrate Audio",331,637,286,67,white,28,"audio")
			button("settings","Settings",930,637,243,67,white,30,"settings")
		Screen.SELECT:
			visible_ids.clear()
			lobby.tab = tab
			for i: int in roster.size():
				var item: StageConfig = roster[i]
				if item.category==tab and ((prefs.filter==4 and item.id in prefs.favorites) or prefs.filter==0 or item.difficulty()==FILTERS[prefs.filter] or (prefs.filter==1 and item.mood=="Normal-Hard")):
					visible_ids.append(i)
			var count: int = visible_ids.size()
			for slot: int in count:
				var columns: int = mini(5,count)
				var row: int = slot/columns
				var across: int = mini(count-row*columns,columns)
				var w: float = minf(478,1180.0/columns)
				var height: float = 204 if tab==0 else 402
				var y: float = 366 if count<=5 else 262+row*215
				button("stage_"+str(visible_ids[slot]),"",640+(-1 if Words.arabic else 1)*(slot%columns-(across-1)*.5)*w,y,204 if tab==0 else w-11,height,white)
			lobby.ids = visible_ids
			for j: int in 5:
				button("tab_"+str(j),"",244+(4-j if Words.arabic else j)*226,53,216,58,white)
			button("title","Title",79,58,102,49,white,22)
			for j: int in FILTERS.size():
				button("filter_"+str(j),FILTERS[j],251+j*139,118,127,39,home.accent if prefs.filter==j else white,19)
			button("random","Surprise Me!",1022,118,231,42,home.primary,22)
			button("favorite","Star",228,623,209,42,white,20,"star")
			button("cut","FULL",449,623,197,42,home.accent,20)
			button("rate","Speed",666,623,200,42,white,20)
			button("relax","No Fail",906,623,245,42,white,20)
			_bar()
		Screen.PLAY:
			if stage.mode=="echo":
				button("assist","Cue Assist  " + ("ON" if prefs.assist else "OFF"),1085,53,190,51,t.secondary if prefs.assist else white,23)
			if stage.id=="stage_12":
				button("mute","SFX OFF" if prefs.heist_muted else "SFX ON",1088,53,146,63,white,27)
			button("pause","Start" if using_pad else "",1226,53,84 if using_pad else 55,56,white,21,"" if using_pad else "pause")
		Screen.PAUSE:
			button("resume","Resume",477,239,253,55,t.primary,29,"play")
			button("retry","Restart",477,314,253,55,white,27)
			button("select","Stage Select",477,389,253,55,white,26)
			button("speed","Speed  "+str(SPEEDS[speed_index])+"x",477,464,253,55,t.accent,25)
			button("timing","Timing  "+("ON" if prefs.timing else "OFF"),477,539,253,55,white,25)
			button("offset","",800,265,319,73,white)
			button("volume","",800,364,319,73,white)
			button("silence","SFX  "+("Muted" if prefs.muted else "On"),800,464,285,55,t.accent,26)
			button("tick","Beat Tick  "+_yes(prefs.tick),800,539,285,55,t.secondary,23)
			if stage.mode=="echo":
				button("assist","Cue Assist  " + _yes(prefs.assist),477,595,236,36,white,20)
		Screen.RESULTS:
			button("retry","Retry",417,589,126,63,t.primary,27)
			button("select","Stages",559,589,134,63,t.secondary,26)
			button("cal","Calibrate",718,589,158,63,white if stage.mode=="vault" else t.accent,26)
			button("title","Title",865,589,110,63,white,26)
		Screen.CALIBRATE:
			button("back","Cancel",640,545,214,64,white)
		Screen.SAVED:
			button("back","Done",531,519,190,66,t.primary)
			button("cal","Again",750,519,190,66,white)
		Screen.SETTINGS:
			for i: int in 3:
				for side: int in [-1,1]:
					button(str(i)+str(side),"",780+side*95,206+i*53,43,41,t.accent,22,"plus" if side>0 else "minus")
			button("assist","Cue Assist  "+_yes(prefs.assist),496,382,263,46,t.secondary,21)
			button("input_lock","Input   "+InputModeManager.NAMES[prefs.input_lock],788,382,268,46,white,20)
			button("pitch","Pitch Lock  "+_yes(prefs.preserve_pitch),496,447,263,46,white,21)
			button("tick","Beat Tick  "+_yes(prefs.tick),788,447,268,46,white,21)
			button("language","Language     العربية" if not Words.arabic else "اللغة     English",640,513,397,51,t.accent,25)
			button("title","Done",640,586,236,54,t.primary)

	if using_pad and screen==Screen.TITLE:
		for item: Choice in buttons:
			item.center.y = 619
	if using_pad and screen!=Screen.PLAY:
		keyboard = true
		selected = 0

func _action(id: String) -> void:
	if id.begins_with("tab_"):
		_change_tab(int(id.right(1)))
		return
	if id.begins_with("stage_"):
		_launch(int(id.get_slice("_",1)))
		return
	if id.begins_with("filter_"):
		_filter(int(id.right(1)))
		return
	match id:
		"language","pitch","tick":
			var focus: int = selected
			if id=="language":
				Words.arabic = not Words.arabic
				prefs.language = "ar" if Words.arabic else "en"
			elif id=="pitch":
				prefs.preserve_pitch = not prefs.preserve_pitch
			else:
				prefs.tick = not prefs.tick
				Conductor.beat_tick = prefs.tick and screen==Screen.PAUSE
				if prefs.tick:
					Conductor.sound(Conductor.tick_sound,1,-INF,-7)
			prefs.save()
			_layout()
			selected = focus
			lobby.queue_redraw()
		"favorite","rate","relax","cut":
			if visible_ids.is_empty():
				return
			focused = clampi(focused,0,visible_ids.size()-1)
			var item: StageConfig = roster[visible_ids[focused]]
			match id:
				"favorite":
					if item.id in prefs.favorites:
						prefs.favorites.erase(item.id)
					else:
						prefs.favorites.append(item.id)
					if prefs.filter==4:
						_change_tab(tab)
				"rate": chosen_rate = (chosen_rate+1)%SPEEDS.size()
				"relax": prefs.relaxed = not prefs.relaxed
				"cut":
					if item.options.has("short_start_sec"):
						prefs.short_cut = not prefs.short_cut
			prefs.save()
			selected = focused
			_bar()
		"random":
			if not visible_ids.is_empty():
				_launch(visible_ids.pick_random())
			else:
				_filter(0)
		"input_lock":
			prefs.input_lock = (prefs.input_lock+1)%4
			input_mode.lock = prefs.input_lock
			_set_pad(input_mode.observe(input_mode.active))
			Words.touch = input_mode.active==3
			prefs.save()
			_layout()
		"speed","timing","silence","offset","volume":
			_tune(id,1)
		"play","select": _select()
		"retry": _play()
		"cal": _calibrate()
		"settings":
			screen = Screen.SETTINGS
			_layout()
		"title": _title()
		"pause": _pause(true)
		"resume": _pause(false)
		"back":
			if return_screen == Screen.RESULTS:
				_results()
			else:
				_title()
		"mute":
			prefs.heist_muted = not prefs.heist_muted
			prefs.save()
			for item: Choice in buttons:
				if item.id=="mute":
					item.caption = "SFX OFF" if prefs.heist_muted else "SFX ON"
		"assist":
			prefs.assist = not prefs.assist
			prefs.save()
			_layout()
		_:
			var step: int = int(id.substr(1))
			match id.left(1):
				"0": prefs.music = clampi(prefs.music + step*10,0,100)
				"1": prefs.effects = clampi(prefs.effects + step*10,0,100)
				"2": prefs.global_offset_ms = clampf(prefs.global_offset_ms + step*5,-500,500)
			_volume()
			if id.left(1) == "1":
				Conductor.sound(stage.sounds.good)
			prefs.save()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event is InputEventMouseMotion and using_pad and slide_control=="":
			return
		event = make_input_local(event)
		if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
			_set_pad(input_mode.observe(3 if event is InputEventScreenTouch else 2))
			Words.touch = input_mode.active==InputModeManager.Mode.TOUCH
		if screen==Screen.PAUSE and _slider_input(event):
			return
	elif event is InputEventKey and event.pressed:
		_set_pad(input_mode.observe(2))
		Words.touch = input_mode.active==InputModeManager.Mode.TOUCH
		if screen==Screen.PAUSE and selected>=0 and event.keycode in [KEY_LEFT,KEY_RIGHT] and buttons[selected].id in ["offset","volume","speed"]:
			_tune(buttons[selected].id,1 if event.keycode==KEY_RIGHT else -1)
			return
	if wipe>0:
		return
	if screen==Screen.PLAY and resume_count>0:
		if event is InputEventKey and event.pressed and event.keycode in [KEY_R,KEY_ESCAPE]:
			if event.keycode==KEY_R:
				_play()
			else:
				_pause(true)
		return
	if screen==Screen.PLAY and stage.mode=="saber":
		if event is InputEventKey:
			if saber.press(event) or event.keycode not in [KEY_R,KEY_ESCAPE]:
				return
		elif event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
			if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed and locate(event.position)>=0:
				pass
			elif saber.pointer(event):
				return
			elif not (event is InputEventScreenTouch or event is InputEventMouseButton):
				return
	if screen==Screen.SELECT and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_C,KEY_V,KEY_S,KEY_N]:
			_action({KEY_C:"cut",KEY_V:"rate",KEY_S:"favorite",KEY_N:"relax"}[event.keycode])
			return
		if event.keycode in [KEY_Q,KEY_E,KEY_TAB]:
			_change_tab(posmod(tab+(-1 if event.keycode==KEY_Q or event.shift_pressed else 1),5))
			return
		if event.keycode in [KEY_F,KEY_R]:
			_action("random" if event.keycode==KEY_R else "filter_"+str((prefs.filter+1)%FILTERS.size()))
			return
		if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			_change_tab(event.keycode-KEY_1)
			return
	if (stage.category==3 or stage.mode=="brawl") and screen in [Screen.PLAY,Screen.PAUSE]:
		if _heist_input(event):
			return
	elif screen==Screen.PLAY and stage.mode not in ["echo","saber"] and _arcade_input(event):
		return
	if event is InputEventKey and not event.pressed:
		_release(event.keycode)
		return
	if event is InputEventMouseMotion:
		hover(event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.keycode
		if code == KEY_ESCAPE:
			match screen:
				Screen.PLAY: _pause(true)
				Screen.PAUSE: _pause(false)
				Screen.RESULTS: _select()
				Screen.CALIBRATE, Screen.SAVED: _action("back")
				_: _title()
		elif code == KEY_R and screen in [Screen.PLAY, Screen.PAUSE, Screen.RESULTS]:
			_play()
		elif code == KEY_A and (screen==Screen.SETTINGS or (stage.mode=="echo" and screen in [Screen.PLAY,Screen.PAUSE])):
			_action("assist")
		elif code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_Z,KEY_X]:
			if screen in [Screen.PLAY,Screen.CALIBRATE]:
				_tap(code)
			else:
				_action(buttons[selected if (keyboard or screen==Screen.SELECT) and selected>=0 else 0].id)
		elif code in [KEY_TAB,KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT] and screen not in [Screen.PLAY,Screen.CALIBRATE]:
			keyboard = true
			var direction: int = -1 if code in [KEY_UP,KEY_LEFT] else 1
			if screen==Screen.SELECT and code!=KEY_TAB:
				if Words.arabic and code in [KEY_LEFT,KEY_RIGHT]:
					direction *= -1
				if code in [KEY_UP,KEY_DOWN]:
					direction *= 5 if visible_ids.size()>5 else 1
				selected = posmod(selected+direction,visible_ids.size()) if selected>=0 and not visible_ids.is_empty() else 0
			else:
				selected = posmod(selected+direction,buttons.size()) if selected>=0 else 0
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		hover(event.position)
		var pointer: int = event.index+1 if event is InputEventScreenTouch else 0
		if event.pressed:
			if screen==Screen.SELECT and event is InputEventScreenTouch and selected>=0 and selected<visible_ids.size() and selected!=focused:
				focused = selected
				_bar()
				pressed = -1
				return
			pressed = selected
			if selected < 0 and (screen!=Screen.PLAY or stage.mode!="saber"):
				_tap(pointer)
		else:
			_release(pointer)
			var clicked: int = pressed
			pressed = -1
			if clicked >= 0 and clicked == selected:
				_action(buttons[clicked].id)

func _process(delta: float) -> void:
	if resume_count>0:
		var left: int = maxi(0,3-floori((Time.get_ticks_msec()-resumed_at)/resume_step))
		if left!=resume_count:
			resume_count = left
			if left>0:
				Conductor.sound(Conductor.tick_sound,1,-INF,-7)
			else:
				Conductor.pause(false)
	if screen==Screen.SELECT:
		_preview(delta)
	if using_pad or pad.nav>=0:
		_navigate(delta)
	if wipe>0:
		var previous: float = wipe
		wipe += minf(delta,.05)*2.25
		if previous<.5 and wipe>=.5:
			_play()
		if wipe>=1:
			wipe = 0
	if lobby.visible:
		if screen==Screen.SELECT and selected!=lobby.focus and selected>=0:
			if selected<visible_ids.size():
				_sound(roster[visible_ids[selected]],"cue",1.25)

		lobby.focus = focused if screen==Screen.SELECT else selected
		lobby.intro = intro
		lobby.queue_redraw()
	animate_buttons(delta)
	intro = minf(1,intro+delta*6)
	var playing: bool = screen in [Screen.PLAY,Screen.PAUSE]
	var beat: float = Conductor.song_beat
	var flash: float = 0
	if playing:
		if screen == Screen.PLAY and resume_count==0:
			if judge.duel and judge.duel.ended and not clip and not prefs.relaxed and beat-judge.duel.finish_beat>=2:
				_results()
				return
			if stage.mode=="vault" and not judge.held.is_empty() and beat>=latch_at and latch_at<judge.held.event.beat:
				if beat-latch_at<.15:
					_sound(stage,"hold_tick")
				latch_at += .5
			if stage.mode=="arena":
				view.arena.advance(beat,_axis())
				if view.arena.hp<=0 and not prefs.relaxed:
					_results()
					return
			_expire(Conductor.song_time_sec)
		next_hit = INF
		next_kind = ""
		next_cue = INF
		for event: Dictionary in stage.events if not view.calls.is_empty() else []:
			if event.type == "cue" and event.beat > beat:
				next_cue = event.beat-beat
				break
		for ni: int in range(judge.cursor,judge.notes.size()):
			var note: Dictionary = judge.notes[ni]
			if not note.done:
				next_hit = maxf(0,note.event.beat-beat)
				next_kind = note.event.type
				break
		flash = maxf(0,1-(Conductor.song_time_sec-feedback_time)/maxf(.01,t.camera_recovery_sec))
		if feedback != "perfect":
			flash *= .37
		if loud:
			flash *= 1.7
	if world.visible and (playing or stage.mode!="vault"):
		var party: bool = screen==Screen.RESULTS and judge.stage_clear
		view.animate(next_cue,next_hit,caller_time,feedback_time,feedback,not judge.held.is_empty(),judge.combo,party,loud)
	var punch: float = flash*t.camera_shake
	if playing and stage.mode=="arena":
		punch = pow(1-fposmod(maxf(0,beat),8)/8,45)*3.1*t.camera_shake
	if stage.mode in ["brawl","vault"]:
		punch = 0
	if playing and Conductor.song_beat>=stage.count_in:
		punch += t.beat_punch*pow(1-Conductor.beat_phase,4)*t.camera_shake
	world.scale = Vector2.ONE*(1+.009*punch)
	world.position = Vector2(640,360)*(1-world.scale.x)+Vector2(0,4*punch*cos(flash*9))
	var bleed: Color = t.background if not lobby.visible else home.background
	if canvas:
		# Evict between frames so every stamp in the current list stays live.
		if prints.size()>4:
			prints.clear()
			canvas.clearPrints()
		paint_transform(Transform2D.IDENTITY)
		paint_rect(Rect2(-256,-200,1792,1120),bleed)
		if lobby.visible:
			lobby.submit_layer()
		elif view:
			view.submit_layer()
			for part: Node in view.get_children():
				if part is PaperSurface and part.visible:
					part.submit_layer()
		submit_layer()
		flush_canvas()
	else:
		canvas_fill.color = bleed
		queue_redraw()

func illustrate() -> void:
	var pulse: float = pow(1-Conductor.beat_phase,3.0)*t.beat_pulse
	match screen:
		Screen.TITLE,Screen.SELECT: pass
		Screen.PLAY:
			if stage.mode=="echo":
				_hud(pulse)
		_:
			paint_rect(Rect2(-260,-160,1800,1040),Color(ink,.42))
			var h: float = 580 if screen == Screen.RESULTS else 554
			var w: float = 704 if screen==Screen.PAUSE else (670 if screen in [Screen.RESULTS,Screen.SETTINGS] else 610)
			if t.panel:
				image(t.panel,640,360,w,h)
			elif world.visible and (stage.mode in ["arena","brawl"] or (stage.mode=="vault" and screen==Screen.RESULTS and stage.id=="stage_12")):
				_folio(w,h)
			else:
				box(640,372,w,h,54,ink)
				box(640,360,w,h,54,white,7)
			if not world.visible or stage.mode in ["echo","drums"]:
				for x: int in [391,889]:
					star(x,148,14+pulse*3,t.primary)
			match screen:
				Screen.PAUSE:
					label("Paused",640,145,61,t.accent,9)
					var hint: String = "View   Restart      /      Menu   Resume" if using_pad else "R   Restart      /      Esc   Resume"
					if bridge.waiting_for_neutral:
						hint = "Reconnect controller and release controls"
					label(hint,640,191,21,ink)
				Screen.SETTINGS:
					label("Settings",640,140,51,t.accent,8)
					for i: int in 3:
						label(["Music","Sound FX","Offset"][i],510,206+i*53,27,ink,0,Color.TRANSPARENT,220)
						label(["%d%%"%prefs.music,"%d%%"%prefs.effects,"%+d ms"%prefs.global_offset_ms][i],780,206+i*53,27,ink,0,Color.TRANSPARENT,131)
				Screen.CALIBRATE, Screen.SAVED: _calibration(pulse)
				Screen.RESULTS: _score(pulse)
	var skin: String = stage.mode if world.visible and (stage.mode!="vault" or stage.id=="stage_12") else "echo"
	if screen==Screen.PAUSE and skin=="vault":
		skin = "brawl"
	if screen==Screen.SELECT and tab!=0:
		for item: StageConfig in roster:
			if item.category==tab:
				palette(item.theme)
				skin = "arena" if tab>=3 else item.mode
				break
	draw_buttons(skin)
	if screen==Screen.PAUSE:
		_draw_slider("offset","Stage offset",265,float(prefs.offsets.get(stage.id,0)),-150,150," ms")
		_draw_slider("volume","SFX volume",364,prefs.effects,0,100,"%")
	if screen in [Screen.PLAY,Screen.PAUSE,Screen.RESULTS]:
		var tags: PackedStringArray = []
		if clip and screen!=Screen.PLAY:
			tags.append(Words.get_text("SHORT"))
		if not ranked:
			tags.append(Words.get_text("PRACTICE")+" "+str(SPEEDS[speed_index])+"x")
		elif mark_rate>=1.15:
			tags.append(Words.get_text("TURBO")+" "+str(mark_rate)+"x")
		if not tags.is_empty():
			var y: int = 97 if screen==Screen.PLAY else (596 if screen==Screen.PAUSE else 84)
			var px: int = 258 if screen==Screen.PLAY else 640
			var space: int = 204 if screen==Screen.PLAY else (348 if tags.size()==2 else 215)
			box(px,y,space,33,17,ink)
			label("   /   ".join(tags),px,y,19,t.accent if ranked else white,0,Color.TRANSPARENT,space-18)
	if screen==Screen.PLAY and prefs.timing and is_finite(timing_error) and Conductor.song_time_sec-feedback_time<.34:
		var micro: String = "ON TIME" if absf(timing_error)<4 else ("EARLY" if timing_error<0 else "LATE")
		label("%s  %+.0f ms"%[micro,timing_error],640,137 if stage.mode=="echo" else 115,21,white,6)
	if screen==Screen.PLAY and resume_count>0:
		paint_rect(Rect2(-160,-140,1600,1000),Color(ink,.38))
		oval(640,348,99,99,white,8)
		arc(640,348,84,-PI/2,-PI/2+TAU*(1-fposmod((Time.get_ticks_msec()-resumed_at)/resume_step,1)),t.primary,11)
		label(str(resume_count),640,344,107,ink)
	if using_pad:
		_pad_prompts()
	if screen==Screen.SELECT:
		palette(home)
	if wipe>0:
		_transition()
func _folio(w: float,h: float) -> void:
	var bounds: Rect2 = Rect2(640-w/2,360-h/2,w,h)
	paint_rect(Rect2(bounds.position+Vector2(10,13),bounds.size),ink)
	paint_rect(bounds,white)
	match stage.mode:
		"arena":
			paint_rect(bounds,ink,false,7)
			for i: int in 18:
				var x: float = bounds.position.x+23+i*30
				poly([Vector2(x,360-h/2+10),Vector2(x+12,360-h/2+10),Vector2(x+2,360-h/2+25),Vector2(x-10,360-h/2+25)],t.primary)
		"brawl":
			paint_rect(bounds.grow(-12),ink,false,3)
			for i: int in 9:
				var p: Vector2 = bounds.position+Vector2(31+i*14,29+(i*13)%17)
				paint_circle(p,1+i%6,t.primary)
		"vault":
			HeistPrint.cut(self,[243,94,932,22,1025,105,291,151],t.primary)
			HeistPrint.cut(self,[235,144,981,46,1004,597,322,677],ink)
			HeistPrint.cut(self,[259,155,969,69,992,584,334,658],white)
			HeistPrint.cut(self,[323,652,1063,568,1015,638,310,684],t.primary)

func _transition() -> void:
	var previous: ThemeConfig = t
	palette(stage.theme)
	var u: float = smoothstep(0,1,wipe)
	if stage.mode=="arena":
		move(640+(u-.5)*3700,360,-.3)
		paint_rect(Rect2(-835,-911,1670,1822),ink)
		for j: int in 5:
			paint_rect(Rect2(-831+38*j,-911,21,1822),t.primary)
		paint_rect(Rect2(-564,-78,1128,156),t.accent)
		label(stage.title.to_upper(),0,-6,93,ink)
		back()
	elif stage.mode=="brawl":
		move(640+(u-.5)*3570,360,-.09)
		for j: int in 81:
			var y: int = j*12-480
			paint_line(Vector2(-802+sin(j*52)*38,y),Vector2(793+sin(j*14)*35,y+12),ink,17)
		label(stage.title,0,-7,76,white)
		paint_rect(Rect2(-72,87,144,9),t.primary)
		back()
	elif stage.mode=="saber":
		move(640+(u-.5)*3900,360,-.13)
		ribbon(0,0,1860,1360,ink)
		for d: int in [-1,1]:
			ribbon(0,d*148,1590,22,t.primary if d<0 else t.secondary)
		label(stage.title,0,0,68,white)
		back()
	elif stage.mode=="vault":
		move(640+(u-.5)*3870,360,-.132)
		HeistPrint.strip(self,1710,1240,ink)
		HeistPrint.strip(self,1620,1110,t.primary)
		for j: int in 9:
			var y: float = j*114-519
			HeistPrint.cut(self,[-811,y,-211,y+60,511,y+73,-817,y+89],ink)
		HeistPrint.spark(self,142,-14,363,.27,white)
		HeistPrint.tape(self,0,0,890,185,-.027,ink,white,stage.title,85 if stage.id!="stage_12" else 118)
		back()
	else:
		var x: float = smoothstep(0,1,wipe)*3100-1530
		box(x+621,360,1550,1130,425,ink)
		box(x+621,360,1490,1090,405,home.accent)
		label(stage.title,x+621,355,81,home.paper,18)
	palette(previous)

func _footer(message: String) -> void:
	box(640,683,maxf(364,f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+48),45,24,ink)
	label(message,640,681,24,white,0,Color.TRANSPARENT,1080)

func _hud(pulse: float) -> void:
	var beat: float = Conductor.song_beat
	var elapsed: float = Conductor.song_time_sec-feedback_time
	var show_grade: bool = elapsed < t.feedback_sec
	var count: bool = beat < stage.count_in
	var listening: bool = _is_call(beat)
	box(145,55,186,55,28,ink)
	label("%d  COMBO" % judge.combo,145,53,29,t.accent if judge.combo>=t.energy_combo else white)
	if count:
		label("Copy " + stage.characters[0].display_name + "!" if current==0 else stage.title,640,80,56,white,9)
		label(str(mini(stage.count_in,stage.count_in-floori(beat))),640,185,105+int(16*pulse),t.accent,12)
		_footer(controls + "    •    "+stage.hint)
		return
	var word: String = t.call_text if listening else t.reply_text
	var color: Color = t.primary if listening else t.secondary
	if next_kind=="hold_start" and next_hit<=stage.prompt_lead_beats:
		listening = false
		color = t.accent
		word = t.hold_text
	if not judge.held.is_empty():
		word = t.release_text if next_hit<t.release_lead_beats else t.charging_text
		color = t.accent
		listening = false
	if next_cue == INF and next_hit == INF:
		word = t.finish_text
		color = t.accent
	move(640,72,-.035 if listening else .035)
	box(0,5,300,79,40,ink)
	box(0,0,300,79,40,color,6)
	label(word,0,-3,48,white if listening else ink,0,Color.TRANSPARENT,271)
	back()
	var age: float = Conductor.song_time_sec-caller_time
	if age < t.cue_burst_sec:
		_burst(view.source.x,view.source.y,age/t.cue_burst_sec,t.accent,1)
	if show_grade:
		var c: Color = _grade_color(feedback)
		move(view.grade_at.x,view.grade_at.y-minf(elapsed*110,24),-.085)
		if t.feedback.get(feedback):
			image(t.feedback[feedback],0,0,244,85)
		else:
			label(feedback.capitalize()+"!",0,0,58,c,12)
		back()
		if feedback != "miss":
			_burst(view.target.x,view.target.y,elapsed/t.feedback_sec,c,1.38 if loud else 1.0)
	if prefs.assist:
		_guide(beat,pulse)
	elif using_pad:
		pad_legend(["A / RT","Right","X / LT","Left","Y","Cue Assist"],682)
	else:
		_footer(controls)

func _is_call(beat: float) -> bool:
	# Keep the previous prompt through its last impact. For fast alternations,
	# preview the incoming turn by at most half the gap.
	var listening: bool = true
	var previous: float = -INF
	for event: Dictionary in stage.events:
		if event.type == "count":
			continue
		if event.beat > beat:
			if event.beat-beat <= minf(stage.prompt_lead_beats,(event.beat-previous)*.5):
				return event.type == "cue"
			break
		previous = event.beat
		listening = event.type == "cue"
	return listening

func _guide(beat: float,pulse: float) -> void:
	# Show both sides in the same time scale, passing the fixed striker.
	box(640,676,632,70,37,ink)
	for i: int in range(floori(beat),floori(beat)+4):
		var x: float = 461+(i-beat)*t.beat_spacing
		if x>367 and x<925:
			oval(x,676,4,4,white)
	for note: Dictionary in judge.notes:
		if note.event.type=="hold_start":
			var a: float = maxf(364,461+(note.event.beat-beat)*t.beat_spacing)
			var b: float = minf(916,461+(note.event.until-beat)*t.beat_spacing)
			if a<b:
				stroke(Vector2(a,676),Vector2(b,676),13,t.accent)
	arc(461,676,21+pulse*3,0,TAU,white,4)
	for event: Dictionary in stage.events:
		var x: float = 461+(event.beat-beat)*t.beat_spacing
		if x<364 or x>916 or event.type == "count":
			continue
		var call: bool = event.type == "cue"
		var token: Texture2D = t.cue_token if call else t.hit_token
		if token:
			image(token,x,676,34,34)
		elif event.type=="hold_end":
			arc(x,676,15,0,TAU,t.accent,6)
		elif event.type=="hold_start":
			box(x,676,32,32,7,t.accent)
			label("H",x,675,22,ink)
		elif call:
			oval(x,676,13,13,t.primary)
		else:
			oval(x,676,16,16,t.secondary)
			oval(x-5,675,2,4,ink)
			oval(x+5,675,2,4,ink)
	poly([Vector2(450,638),Vector2(472,638),Vector2(461,651)],t.accent,3)
	label("Listen",216,681,28,white,5)
	oval(143,683,12,12,t.primary,4)
	label("Hold" if next_kind.begins_with("hold") else "Tap",1112,681,28,white,5)
	oval(1058,683,14,14,t.secondary,4)

func _burst(x: float,y: float,progress: float,c: Color,k: float) -> void:
	for i: int in 11:
		var d: Vector2 = Vector2.from_angle(i*.44-3.8)
		var p: Vector2 = Vector2(x,y)+d*(45+155*sqrt(progress))*k
		p.y += progress*progress*97
		var r: float = (1-progress)*17*k
		if i%2:
			star(p.x,p.y,r,t.accent,progress*2)
		else:
			oval(p.x,p.y,r*.65,r*.65,c)

func _grade_color(grade: String) -> Color:
	match grade:
		"perfect": return t.perfect
		"good": return t.good
		"miss": return t.miss
	return t.borderline

func _calibration(pulse: float) -> void:
	if screen == Screen.SAVED:
		label("Offset saved!",640,194,62,t.secondary,8)
		label("%+d ms"%prefs.global_offset_ms,640,307,92,ink)
		label("Applied to every song",640,402,32,ink)
		return
	label("Calibrate Audio",640,167,54,t.accent,8)
	label("Tap along with the clicks",640,235,34,ink)
	oval(640,336,60+12*pulse,60+12*pulse,t.secondary,6)
	label(str(samples.size()),640,332,65,ink)
	for i: int in stage.calibration_taps:
		oval(640+(i-(stage.calibration_taps-1)*.5)*38,438,13,13,t.primary if i<samples.size() else white,4)
	if using_pad:
		pad_legend(["A","Tap along"],482)
	else:
		label(controls,640,485,25,ink)

func _score(pulse: float) -> void:
	if stage.id=="stage_12":
		_heist_results()
		return
	var grade_color: Color = t.accent if judge.accuracy()>=90 else (t.secondary if judge.accuracy()>=70 else t.miss)
	var k: float = 1-.25*pow(1-intro,3.0)+pulse*.02
	move(640,146,-.04,k,k)
	label(judge.rank(),0,0,83,grade_color,11)
	back()
	if stage.mode=="arena":
		label("%.1f%% rating"%judge.accuracy(),640,245,38,ink)
		label("%02d GRAZES    /    %02d HITS"%[judge.grazes,judge.damage],640,340,32,ink)
		label("SHIELD   %02d"%view.arena.hp,640,433,39,ink)
		paint_rect(Rect2(390,498,500,12),ink)
		paint_rect(Rect2(390,498,5*judge.accuracy(),12),t.primary)
		return
	label("%.1f%%   %s     /     %d   %s"%[judge.accuracy(),Words.get_text("accuracy"),judge.best,Words.get_text("max combo")],640,225,32,ink,0,Color.TRANSPARENT,522)
	for i: int in 4:
		var x: float = 433+138*i
		var key: String = ["perfect","good","early","miss"][i]
		var amount: int = judge.count(key)+(judge.count("late")+judge.count("half") if i==2 else 0)
		box(x,318,124,100,24,_grade_color(key),4)
		label(str(amount),x,298,42,ink)
		label(("Partial" if stage.mode!="echo" else "Early / Late") if i==2 else key.capitalize(),x,341,21,ink)
	label("Early",414,413,25,ink)
	label("On beat",640,413,25,ink)
	label("Late",870,413,25,ink)
	box(640,467,538,56,28,ink)
	box(640,467,526,44,22,t.borderline)
	var limit: float = stage.windows[2]
	for note: Dictionary in judge.notes:
		limit = maxf(limit,stage.windows[2]*note.scale)
	for i: int in 2:
		var width: float = 520*stage.windows[1-i]/limit
		paint_rect(Rect2(640-width/2,445,width,44),t.good if i==0 else t.perfect)
	paint_line(Vector2(640,438),Vector2(640,496),ink,4)
	var index: int = 0
	for item: Dictionary in judge.history:
		if item.grade!="miss" and is_finite(item.delta_ms):
			oval(640+item.delta_ms*260/limit,453+(index%4)*9,5,5,white,3)
			index += 1
	label("-%d ms"%limit,427,520,20,ink)
	label("0 ms",640,520,20,ink)
	label("+%d ms"%limit,853,520,20,ink)

func _change_tab(index: int) -> void:
	_clear_preview()
	focused = 0
	tab = index
	_layout()
	selected = 0
	keyboard = true
	lobby.focus = -1

func _axis() -> Vector2:
	# WebView2 can synthesize pointer movement while a stick is held.
	# The physical stick and D-pad retain control until released.
	if pad.axis()!=Vector2.ZERO:
		return pad.axis()
	var axis: Vector2 = Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return axis if axis!=Vector2.ZERO else touch_axis

func _arcade_input(event: InputEvent) -> bool:
	var touch: bool = event is InputEventScreenTouch
	var hand: int = 0
	var token: int = 0
	var down: bool = false
	if event is InputEventMouseMotion:
		return false
	if event is InputEventScreenDrag:
		if event.index==move_touch:
			touch_axis = (event.position-touch_origin).limit_length(1)
		return true
	if event is InputEventKey:
		if event.keycode in [KEY_ESCAPE,KEY_R]:
			return false
		if event.echo:
			return true
		if stage.mode=="arena":
			if event.pressed and event.keycode in [KEY_SPACE,KEY_SHIFT]:
				Conductor.sample()
				view.arena.advance(Conductor.song_beat,_axis())
				view.arena.dash(Conductor.song_beat,_axis())
			return true
		if event.keycode not in [KEY_Z,KEY_X,KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
			return true
		token = event.keycode
		hand = int(event.keycode in [KEY_X,KEY_D,KEY_RIGHT])
		down = event.pressed
	elif touch or event is InputEventMouseButton:
		if not touch and event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			return true
		down = event.pressed
		if (down and locate(event.position)>=0) or (not down and pressed>=0):
			return false
		token = event.index+100000 if touch else -10-event.button_index
		if stage.mode=="arena":
			if touch and event.position.x<640 and down:
				move_touch = event.index
				touch_origin = event.position
			elif down:
				Conductor.sample()
				view.arena.advance(Conductor.song_beat,_axis())
				view.arena.dash(Conductor.song_beat,_axis())
			elif touch and event.index==move_touch:
				move_touch = -1
				touch_axis = Vector2.ZERO
			return true
		hand = int(event.position.x>=640)
	else:
		return false
	if not down:
		return true
	var now: float = Conductor.sample()
	if Conductor.song_beat<stage.count_in:
		return true
	_expire(now)
	_strike_arcade(now,hand,token,touch)
	return true

func _strike_arcade(now: float,hand: int,_token: int,_touch: bool) -> void:
	_react(judge.strike(now,hand))

# Pointer capture keeps a hold attached to the finger that started it even
# when it slides off the control. A chord still requires two separate downs.
func _heist_input(event: InputEvent) -> bool:
	var token: int
	var hand: int = -1
	var pad: int = -1
	var down: bool
	var pointer: bool = false
	if event is InputEventKey:
		if stage.id=="stage_12" and event.keycode==KEY_M and event.pressed and not event.echo:
			_action("mute")
			return true
		if event.keycode not in [KEY_Z,KEY_LEFT,KEY_A,KEY_X,KEY_RIGHT,KEY_D,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			return false if event.keycode in [KEY_ESCAPE,KEY_R] or screen==Screen.PAUSE else true
		if event.echo:
			return true
		token = event.keycode
		down = event.pressed
		if token not in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			hand = int(token in [KEY_X,KEY_RIGHT,KEY_D])
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		pointer = true
		var touch: bool = event is InputEventScreenTouch
		if not touch and event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			return true
		token = 100000+event.index if touch else 50000+event.button_index
		down = event.pressed
		if down and screen==Screen.PLAY:
			if locate(event.position)>=0:
				return false
			pad = view.pads.pad_at(event.position)
			if pad<0 or (judge.duel and stage.category!=3 and pad==1):
				return true
			hand = int(pad==2 or (not touch and event.button_index==MOUSE_BUTTON_RIGHT))
	else:
		return event is InputEventScreenDrag
	if not down:
		if not view.pads.owners.has(token):
			return false
		view.pads.owners.erase(token)
		_release(token)
		return true
	if screen==Screen.PAUSE:
		return false
	if view.pads.owners.has(token):
		return true
	var now: float = Conductor.sample()
	_expire(now)
	if not pointer:
		pad = 0
		for note: Dictionary in judge.notes:
			if note.done:
				continue
			if note.event.type in ["hold_start","hold_end"]:
				pad = 1
			elif note.event.get("gesture")=="double" or (note.event.type=="chord" and hand==1):
				pad = 2
			break
	view.pads.push(token,pad,now)
	if now<judge.notes.front().time-.15 or now>judge.notes.back().time+.15:
		return true
	if judge.duel and judge.duel.ended:
		return true
	var entry: Dictionary = judge.strike(now,hand,Vector2.ZERO,false,HeistControls.PADS[pad] if pointer else "")
	if entry.get("event",{}).get("type")=="hold_start" and not judge.held.is_empty():
		holder = token
	_react(entry)
	return true

func _heist_results() -> void:
	HeistPrint.tape(self,640,154,409,83,-.083,ink,white,judge.rank().to_upper(),58)
	label("TAKE    %06d"%judge.haul,640,245,51,ink)
	label("%.1f%% ACCURACY      /      %d COMBO"%[judge.accuracy(),judge.best],640,307,30,ink)
	for i: int in 4:
		var amount: int = [judge.count("perfect"),judge.count("good"),
			judge.count("early")+judge.count("late")+judge.count("half"),judge.count("miss")][i]
		var x: int = 430+i*140
		HeistPrint.tape(self,x,381,118,66,-.08,t.primary if i==3 else ink,white,str(amount),39)
		label(["STEAL!","SLICK!","PARTIAL","MISS!"][i],x,443,22,ink)
	paint_rect(Rect2(407,474,466,19),ink)
	paint_line(Vector2(640,466),Vector2(640,499),t.primary,6)
	for item: Dictionary in judge.history:
		if item.grade!="miss" and is_finite(item.delta_ms):
			var x: float = 640+clampf(item.delta_ms/stage.windows[2],-1,1)*229
			paint_line(Vector2(x,477),Vector2(x,490),white,2)
	label("EARLY                          ON BEAT                          LATE",640,518,21,ink)

func _set_pad(value: bool) -> void:
	if value==using_pad:
		return
	using_pad = value
	_enable_tv()
	if value:
		keyboard = true
		if screen!=Screen.PLAY and (selected<0 or (screen==Screen.SELECT and selected>=visible_ids.size())):
			selected = 0
	else:
		pad.nav = -1
	if screen==Screen.TITLE:
		for item: Choice in buttons:
			item.center.y = 619 if value else 637
	if screen==Screen.PLAY:
		for item: Choice in buttons:
			if item.id=="pause":
				item.caption = "Start" if value else ""
				item.icon = "" if value else "pause"
				item.size.x = 84 if value else 55
	lobby.gamepad = value
	if screen==Screen.SELECT:
		_bar()
	if view:
		view.gamepad = value
	controls = "A / X  or  RT / LT" if value else "Space  /  Z  /  Tap"

func _enable_tv() -> void:
	var margin: float = clampf(ProjectSettings.get_setting("parade/tv_margin",.05),0,.12) if using_pad else 0.0
	var scale_factor: float = 1-2*margin
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*scale_factor,0,((Vector2(1280,720) if DisplayServer.get_name()=="headless" else get_viewport_rect().size)-Vector2(1280,720)*scale_factor)*.5)

func _pad_interrupted() -> void:
	if screen==Screen.PLAY:
		_pause(true)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and using_pad and screen==Screen.PLAY:
		_pause(true)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if not bridge.active:
			_pad_input(event)
		get_viewport().set_input_as_handled()

func _pad_input(event: InputEvent) -> void:
	# Integrate the previous direction up to the input edge. A complete
	# press/release between rendered frames must still move the player.
	if screen==Screen.PLAY and stage.mode=="arena" and wipe<=0:
		Conductor.sample()
		view.arena.advance(Conductor.song_beat,_axis())
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y] and screen==Screen.PLAY and stage.mode=="saber":
		if absf(event.axis_value)>.25:
			_set_pad(input_mode.observe(1))
		if wipe<=0 and resume_count==0:
			saber.flick(event.axis,event.axis_value)
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		pad.motion(event)
		if pad.axis().length()>.25:
			_set_pad(input_mode.observe(1))
		_navigate(0)
		return
	var token: int = pad.edge(event)
	if token<0:
		return
	if not pad.down.has(token):
		if screen in [Screen.PLAY,Screen.PAUSE]:
			if view.pads:
				view.pads.owners.erase(token)
			_release(token)
		_navigate(0)
		return
	_set_pad(input_mode.observe(1))
	if wipe>0:
		return
	if screen==Screen.SELECT and (event.is_action("pause") or event.is_action("restart") or event is InputEventJoypadMotion):
		if selected>=0 and selected<visible_ids.size():
			focused = selected
		if event is InputEventJoypadMotion:
			_action("cut" if event.axis==JOY_AXIS_TRIGGER_LEFT else "favorite")
		else:
			_action("rate" if event.is_action("pause") else "relax")
	elif event.is_action("restart") and screen in [Screen.PLAY,Screen.PAUSE,Screen.RESULTS]:
		_play()
	elif event.is_action("pause") and screen in [Screen.PLAY,Screen.PAUSE]:
		_pause(screen==Screen.PLAY)
	elif screen==Screen.PLAY and stage.mode=="saber" and (resume_count>0 or saber.press(event)):
		return
	elif event.is_action("ui_cancel"):
		match screen:
			Screen.PLAY,Screen.PAUSE: _pause(screen==Screen.PLAY)
			Screen.RESULTS: _select()
			Screen.CALIBRATE,Screen.SAVED: _action("back")
			Screen.SETTINGS,Screen.SELECT: _title()
	elif screen==Screen.SELECT and event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_X,JOY_BUTTON_Y]:
		_action("random" if event.button_index==JOY_BUTTON_Y else "filter_"+str((prefs.filter+1)%FILTERS.size()))
	elif screen==Screen.SELECT and (event.is_action("mode_prev") or event.is_action("mode_next")):
		_change_tab(posmod(tab+(-1 if event.is_action("mode_prev") else 1),5))
	elif screen==Screen.PLAY:
		if resume_count==0:
			_pad_play(event,token)
	elif screen==Screen.CALIBRATE:
		if event.is_action("hand_left") or event.is_action("hand_right"):
			_tap(token)
	elif event.is_action("ui_accept"):
		var focus: int = maxi(0,selected)
		var was_settings: bool = screen==Screen.SETTINGS
		_action(buttons[focus].id)
		if was_settings and screen==Screen.SETTINGS:
			selected = focus
	else:
		_navigate(0)

func _navigate(delta: float) -> void:
	var direction: int = pad.direction()
	var changed: bool = direction!=pad.nav
	pad.nav = direction
	if direction<0 or wipe>0 or screen in [Screen.PLAY,Screen.CALIBRATE]:
		return
	pad.repeat_in -= delta
	if not changed and pad.repeat_in>0:
		return
	pad.repeat_in = .32 if changed else .13
	var step: int = -1 if direction%2==0 else 1
	keyboard = true
	if selected<0:
		selected = 0
		return
	if screen==Screen.SELECT:
		if visible_ids.is_empty():
			return
		if Words.arabic and direction<2:
			step *= -1
		if direction>=2 and visible_ids.size()>5:
			step *= 5
		selected = posmod(selected+step,visible_ids.size())
	elif screen==Screen.PAUSE and direction<2 and buttons[selected].id in ["offset","volume","speed"]:
		_tune(buttons[selected].id,step)
	elif screen==Screen.TITLE:
		const ORDER: Array[int] = [1,0,2]
		selected = ORDER[posmod(ORDER.find(selected)+step,3)]
	elif screen==Screen.SETTINGS:
		if direction>=2:
			var row: int = posmod((selected>>1 if selected<10 else selected-5)+step,7)
			selected = row*2+(selected%2) if row<5 else row+5
		elif selected<10:
			selected = selected^1
	else:
		selected = posmod(selected+step,buttons.size())

func _pad_play(event: InputEvent,token: int) -> void:
	if stage.mode=="arena":
		if event.is_action("toggle_assist"):
			view.show_fps = not view.show_fps
		if event.is_action("dash"):
			Conductor.sample()
			view.arena.advance(Conductor.song_beat,_axis())
			view.arena.request_dash(Conductor.song_beat,_axis())
		return
	if stage.mode=="echo" and event.is_action("toggle_assist"):
		_action("assist")
		return
	if stage.id=="stage_12" and event.is_action("toggle_foley"):
		_action("mute")
		return
	if judge.duel:
		var parry: bool = event.is_action("parry")
		if not parry and not event.is_action("counter"):
			return
		var time: float = Conductor.sample()
		_expire(time)
		if time<judge.notes.front().time-.15 or judge.duel.ended:
			return
		var blow: Dictionary = judge.strike(time,int(not parry))
		if blow.get("event",{}).get("type")=="hold_start":
			holder = token
		_react(blow)
		return
	var left: bool = event.is_action("hand_left")
	if not left and not event.is_action("hand_right"):
		return
	if stage.mode=="echo":
		_tap(token)
		return
	var now: float = Conductor.sample()
	if stage.mode=="vault":
		_expire(now)
		var index: int = 1 if event.is_action("vault_hold") else (2 if event.is_action("vault_double") else 0)
		var gesture: String = HeistControls.PADS[index]
		if not event.is_action("vault_tap") and index==0:
			gesture = "slam"
		view.pads.push(token,index,now)
		if now<judge.notes.front().time-.15 or now>judge.notes.back().time+.15:
			return
		var entry: Dictionary = judge.strike(now,int(not left),Vector2.ZERO,false,gesture,true)
		if entry.get("event",{}).get("type")=="hold_start" and not judge.held.is_empty():
			holder = token
		_react(entry)
	elif Conductor.song_beat>=stage.count_in:
		_expire(now)
		_strike_arcade(now,int(not left),token,false)

func _pad_prompts() -> void:
	if screen in [Screen.PAUSE,Screen.RESULTS]:
		# Cover the active game's HUD before drawing the menu controls.
		paint_rect(Rect2(0,651,1280,69),ink)
	match screen:
		Screen.TITLE: pad_legend(["D-Pad","Move","A","Select"],697)
		Screen.RESULTS: pad_legend(["A","Select","B","Stages","View","Retry"],690)
		Screen.PAUSE:
			if stage.mode=="arena":
				pad_legend(["Stick / D-Pad","Move","A / RT / RB","Dash","Y","FPS"],675)
			else:
				pad_legend(["A","Select","B","Resume"],680)
		Screen.SAVED,Screen.SETTINGS: pad_legend(["A","Select","B","Back"],680)
		Screen.CALIBRATE: pad_legend(["B","Cancel"],680)

func _offset() -> float:
	return (stage.offset_ms+clampi(prefs.offsets.get(stage.id,0),-150,150))*.001

func _filter(index: int) -> void:
	prefs.filter = index
	prefs.save()
	_change_tab(tab)

func _tune(id: String,step: int,ratio: float = -1.0) -> void:
	var focus: int = selected
	match id:
		"speed":
			speed_index = posmod(speed_index+step,SPEEDS.size())
			mark_rate = minf(mark_rate,SPEEDS[speed_index])
			judge.rate = SPEEDS[speed_index]
			if speed_index<2:
				ranked = false
		"silence": prefs.muted = not prefs.muted
		"timing": prefs.timing = not prefs.timing
		"volume":
			prefs.effects = roundi(100*ratio) if ratio>=0 else clampi(prefs.effects+5*step,0,100)
		"offset":
			prefs.offsets[stage.id] = roundi(300*ratio)-150 if ratio>=0 else clampi(prefs.offsets.get(stage.id,0)+step, -150,150)
	_volume()
	if id in ["offset","speed"]:
		Conductor.tune(_offset(),SPEEDS[speed_index])
	if ratio<0:
		prefs.save()
		_layout()
		selected = focus

func _slider_input(event: InputEvent) -> bool:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			var at: int = locate(event.position)
			if at>=0 and buttons[at].id in ["volume","offset"]:
				slide_control = buttons[at].id
				selected = at
		elif slide_control!="":
			prefs.save()
			slide_control = ""
			return true
	if slide_control=="":
		return false
	_tune(slide_control,0,clampf((event.position.x-669.0)/262,0,1))
	return true

func _draw_slider(id: String,title: String,y: float,value: float,low: float,high: float,unit: String) -> void:
	var x: float = 669+262*inverse_lerp(low,high,value)
	label(title,737,y-16,22,ink)
	label(str(roundi(value))+unit,884,y-16,22,ink)
	stroke(Vector2(669,y+14),Vector2(931,y+14),7,ink)
	stroke(Vector2(669,y+14),Vector2(x,y+14),5,t.primary)
	oval(x,y+14,11,11,t.accent if selected>=0 and buttons[selected].id==id else white,4)

func _slice(hand: int,direction: String) -> void:
	if not judge or judge.notes.is_empty() or resume_count>0:
		return
	var now: float = Conductor.sample()
	_expire(now)
	view.call("swing",hand,direction)
	if now<judge.notes.front().time-.2*judge.rate or now>judge.notes.back().time+.2*judge.rate:
		_sound(stage,"arc")
		return
	var result: Dictionary = judge.strike(now,hand,Vector2.ZERO,false,"",false,direction)
	# The paired stroke owns one combined impact. Never queue a separate
	# sound between simultaneous edges on the same input packet.
	if not result.is_empty():
		_react(result)

func _clear_preview() -> void:
	Conductor.fade_preview()
	preview_wait = 0
	preview_index = -1
	if preview_item:
		if preview_item!=stage:
			preview_item.release_song()
		preview_item = null

func _preview(delta: float) -> void:
	if wipe>0:
		return
	if selected>=0 and selected<visible_ids.size():
		if focused!=selected:
			focused = selected
			_bar()
		var index: int = visible_ids[selected]
		if preview_index!=index:
			_clear_preview()
			preview_index = index
			preview_wait = .48
	if preview_wait>0 and preview_index>=0:
		preview_wait -= delta
		if preview_wait<=0:
			preview_item = roster[preview_index]
			Conductor.audition(preview_item.music,preview_item.options.get("preview_sec",64*60/preview_item.bpm),prefs.music*.008)

func _yes(value: bool) -> String:
	return Words.get_text("ON" if value else "OFF")

func _bar() -> void:
	var item: StageConfig = null if visible_ids.is_empty() else roster[visible_ids[clampi(focused,0,visible_ids.size()-1)]]
	var controller: bool = using_pad
	for option: Choice in buttons:
		match option.id:
			"favorite":
				var starred: bool = item!=null and item.id in prefs.favorites
				option.color = home.accent if starred else home.paper
				option.caption = ("RT  " if controller else "S  ")+Words.get_text("Starred" if starred else "Star")
			"cut":
				var can_cut: bool = item!=null and item.options.has("short_start_sec")
				option.color = home.accent if can_cut and prefs.short_cut else home.paper
				option.caption = (("LT  " if controller else "C  ") if can_cut else "")+Words.get_text("SHORT" if can_cut and prefs.short_cut else "FULL")
			"rate":
				option.caption = ("Menu  " if controller else "V  ")+str(SPEEDS[chosen_rate])+"×"
				option.color = home.primary if chosen_rate>2 else home.paper
			"relax":
				option.caption = ("View  " if controller else "N  ")+Words.get_text("No Fail")+"  "+_yes(prefs.relaxed)
				option.color = home.secondary if prefs.relaxed else home.paper
