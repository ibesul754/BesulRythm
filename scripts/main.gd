extends PaperMenu

enum Screen { TITLE, PLAY, PAUSE, RESULTS, CALIBRATE, SAVED, SETTINGS }

@onready var world: Node2D = $Stage
@onready var garden: Garden = $Stage/Garden
@onready var caller: Bunny = $Stage/Caller
@onready var bunny: Bunny = $Stage/Player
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

func _ready() -> void:
	Input.use_accumulated_input = false
	stage = StageConfig.open(ProjectSettings.get_setting("mambo/stage_path","res://beatmaps/stage_01.json"))
	prefs.restore()
	palette(stage.theme)
	garden.palette(t)
	caller.setup(stage,0)
	bunny.setup(stage,1)
	Conductor.lookahead_sec = stage.lookahead_ms*.001
	Conductor.event_triggered.connect(_schedule)
	Conductor.event_due.connect(_due)
	Conductor.song_finished.connect(_results)
	_title()

func _volume() -> void:
	Conductor.player.volume_db = linear_to_db(maxf(.00001,prefs.music*.01))
	Conductor.effects_gain = linear_to_db(maxf(.00001,prefs.effects*.01))

func _menu_music() -> void:
	_volume()
	Conductor.global_offset_sec = prefs.global_offset_ms*.001
	Conductor.start(stage.menu,stage.menu_bpm,stage.beats_per_bar,true)
	_reset_art()

func _reset_art() -> void:
	bunny.strike("",-INF)
	caller.strike("",-INF)
	feedback_time = -INF
	caller_time = -INF
	next_cue = INF
	next_hit = INF

func _title() -> void:
	screen = Screen.TITLE
	_menu_music()
	_layout()

func _play() -> void:
	screen = Screen.PLAY
	judge = Judgment.new()
	judge.setup(stage.events,stage.bpm,stage.windows)
	_volume()
	Conductor.global_offset_sec = prefs.global_offset_ms*.001
	Conductor.start(stage.music,stage.bpm,stage.beats_per_bar,false,stage.events,stage.offset_ms*.001)
	_reset_art()
	_layout()

func _pause(paused: bool) -> void:
	screen = Screen.PAUSE if paused else Screen.PLAY
	Conductor.pause(paused)
	_layout()

func _results() -> void:
	judge.expire(INF)
	screen = Screen.RESULTS
	_menu_music()
	Conductor.sound(stage.sounds.cheer if judge.accuracy() >= 70 else stage.sounds.miss)
	_layout()

func _calibrate() -> void:
	if screen != Screen.SAVED:
		return_screen = screen
	screen = Screen.CALIBRATE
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

func _tap() -> void:
	var now: float = Conductor.sample()
	if screen == Screen.CALIBRATE:
		var index: int = roundi(Conductor.song_beat)
		if index <= last_click:
			return
		last_click = index
		samples.append((now-Conductor.beats_to_seconds(index))*1000.0)
		bunny.strike("hit",now)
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
		_react(judge.tap(now))

func _expire(now: float) -> void:
	for entry: Dictionary in judge.expire(now):
		_react(entry)

func _react(entry: Dictionary) -> void:
	feedback = entry.grade
	feedback_time = Conductor.song_time_sec
	loud = feedback == "perfect" and (entry.event.get("big",false) or judge.combo % maxi(1,t.accent_every) == 0)
	var state: String = "hit" if feedback == "perfect" else ("miss" if feedback=="miss" else "good")
	bunny.strike(state,feedback_time,loud)
	Conductor.sound(stage.sounds[feedback])

func _schedule(event: Dictionary) -> void:
	if event.type == "hit":
		return
	var sound: AudioStream = stage.sounds.metronome if event.type == "count" else stage.sounds.cue
	Conductor.sound(sound,event.get("pitch",1.0),Conductor.beats_to_seconds(event.beat))

func _due(event: Dictionary) -> void:
	if event.type == "cue":
		caller_time = Conductor.beats_to_seconds(event.beat)
		caller.strike("hit",caller_time,event.get("big",false))

func _layout() -> void:
	clear_buttons()
	intro = 0.0
	match screen:
		Screen.TITLE:
			button("play","Play",640,385,290,82,t.primary,46,"play")
			button("cal","Calibrate Audio",640,481,272,65,white,28,"audio")
			button("settings","Settings",640,562,238,65,white,29,"settings")
		Screen.PLAY:
			button("assist","Cue Assist  " + ("ON" if prefs.assist else "OFF"),1085,53,190,51,t.secondary if prefs.assist else white,23)
			button("pause","",1225,53,55,55,white,24,"pause")
		Screen.PAUSE:
			button("resume","Resume",640,297,300,70,t.primary,37,"play")
			button("retry","Restart",640,384,300,64,t.accent)
			button("assist","Cue Assist  " + ("ON" if prefs.assist else "OFF"),640,466,300,64,t.secondary)
			button("title","Title",640,548,300,64,white)
		Screen.RESULTS:
			button("retry","Retry",447,589,164,66,t.primary,32)
			button("cal","Calibrate",640,589,190,66,t.accent,30)
			button("title","Title",833,589,164,66,white)
		Screen.CALIBRATE:
			button("back","Cancel",640,545,214,64,white)
		Screen.SAVED:
			button("back","Done",531,519,190,66,t.primary)
			button("cal","Again",750,519,190,66,white)
		Screen.SETTINGS:
			for i: int in 3:
				for side: int in [-1,1]:
					button(str(i)+str(side),"",787+side*102,241+i*79,51,51,t.accent,24,"plus" if side>0 else "minus")
			button("assist","Cue Assist  " + ("ON" if prefs.assist else "OFF"),640,482,308,62,t.secondary)
			button("title","Done",640,567,236,62,t.primary)

func _action(id: String) -> void:
	match id:
		"play","retry": _play()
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
	if event is InputEventMouseMotion:
		hover(event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.keycode
		if code == KEY_ESCAPE:
			match screen:
				Screen.PLAY: _pause(true)
				Screen.PAUSE: _pause(false)
				Screen.CALIBRATE, Screen.SAVED: _action("back")
				_: _title()
		elif code == KEY_R and screen in [Screen.PLAY, Screen.PAUSE, Screen.RESULTS]:
			_play()
		elif code == KEY_A and screen in [Screen.PLAY, Screen.PAUSE, Screen.SETTINGS]:
			_action("assist")
		elif code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_Z,KEY_X]:
			if screen in [Screen.PLAY,Screen.CALIBRATE]:
				_tap()
			else:
				_action(buttons[selected if keyboard and selected>=0 else 0].id)
		elif code in [KEY_TAB,KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT] and screen not in [Screen.PLAY,Screen.CALIBRATE]:
			keyboard = true
			var direction: int = -1 if code in [KEY_UP,KEY_LEFT] else 1
			selected = posmod(selected+direction,buttons.size()) if selected>=0 else 0
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		hover(event.position)
		if event.pressed:
			pressed = selected
			if selected < 0:
				_tap()
		else:
			var clicked: int = pressed
			pressed = -1
			if clicked >= 0 and clicked == selected:
				_action(buttons[clicked].id)

func _process(delta: float) -> void:
	animate_buttons(delta)
	intro = minf(1,intro+delta*6)
	var playing: bool = screen in [Screen.PLAY,Screen.PAUSE]
	var title: bool = screen == Screen.TITLE
	var scale_factor: float = 1.05 if playing else (.97 if title else .82)
	caller.position = Vector2(276 if playing else (173 if title else 110),570)
	bunny.position = Vector2(1280-caller.position.x,570)
	caller.scale = Vector2.ONE*scale_factor
	bunny.scale = caller.scale
	var beat: float = Conductor.song_beat
	var flash: float = 0
	if playing:
		if screen == Screen.PLAY:
			_expire(Conductor.song_time_sec)
		next_hit = INF
		next_cue = INF
		for event: Dictionary in stage.events:
			if event.type == "cue" and event.beat > beat:
				next_cue = event.beat-beat
				break
		for note: Dictionary in judge.notes:
			if not note.done:
				next_hit = maxf(0,note.event.beat-beat)
				break
		flash = maxf(0,1-(Conductor.song_time_sec-feedback_time)/maxf(.01,t.camera_recovery_sec))
		if feedback != "perfect":
			flash *= .37
		if loud:
			flash *= 1.7
	garden.lanterns = not playing
	garden.energy = playing and judge.combo >= t.energy_combo
	var party: bool = screen == Screen.RESULTS and judge.accuracy()>=70
	caller.animate(next_cue,party)
	bunny.animate(next_hit,party)
	garden.queue_redraw()
	var punch: float = flash*t.camera_shake
	world.scale = Vector2.ONE*(1+.009*punch)
	world.position = Vector2(640,360)*(1-world.scale.x)+Vector2(0,4*punch*cos(flash*9))
	queue_redraw()

func _draw() -> void:
	var pulse: float = pow(1-Conductor.beat_phase,3.0)*t.beat_pulse
	match screen:
		Screen.TITLE: _logo(pulse)
		Screen.PLAY: _hud(pulse)
		_:
			draw_rect(Rect2(0,0,1280,720),Color(ink,.29))
			var h: float = 580 if screen == Screen.RESULTS else 548
			var w: float = 670 if screen == Screen.RESULTS else 610
			if t.panel:
				image(t.panel,640,360,w,h)
			else:
				box(640,372,w,h,54,ink)
				box(640,360,w,h,54,t.background,7)
			for x: int in [391,889]:
				star(x,148,14+pulse*3,t.primary)
			match screen:
				Screen.PAUSE:
					label("Paused",640,181,76,t.accent,9)
					label("R   Restart      /      Esc   Resume",640,235,23,ink)
				Screen.SETTINGS:
					label("Settings",640,155,62,t.accent,8)
					for i: int in 3:
						label(["Music","Sound FX","Offset"][i],510,241+i*79,32,ink)
						label(["%d%%"%prefs.music,"%d%%"%prefs.effects,"%+d ms"%prefs.global_offset_ms][i],787,241+i*79,27,ink)
				Screen.CALIBRATE, Screen.SAVED: _calibration(pulse)
				Screen.RESULTS: _score(pulse)
	draw_buttons()

func _logo(pulse: float) -> void:
	var bounce: float = 1+pulse*.039
	move(640,180,-.048+.009*sin(PI*Conductor.song_beat),bounce,1-pulse*.025)
	if t.logo:
		image(t.logo,0,0,600,306)
	else:
		var parts: PackedStringArray = stage.title.to_upper().split(" ",false,1)
		for row: int in parts.size():
			var s: String = parts[row]
			var fs: int = 151 if row==0 else 146
			var length: float = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
			var k: float = minf(1,568/maxf(1,length))
			move(0,(row*119-68 if parts.size()>1 else -20),0,k,1)
			label(s,0,11,fs,ink,31,white)
			label(s,0,-3,fs,ink,32,white)
			label(s,0,10,fs,ink,19)
			label(s,0,0,fs,t.wood_shadow,17)
			label(s,0,-6,fs,t.primary if row==0 else t.accent,10)
			back()
	back()
	for side: int in [-1,1]:
		move(640,0,0,side,1)
		star(300,109,22+pulse*6,t.leaf,.12)
		star(349,153,14+pulse*2,t.primary)
		move(371,73+pulse*8,-.3)
		oval(0,0,14,10,ink)
		stroke(Vector2(10,-1),Vector2(10,-42),7,ink)
		stroke(Vector2(10,-42),Vector2(30,-24),9,ink)
		back()
		back()
	_footer("Space  /  Enter  /  Tap to play")

func _footer(message: String) -> void:
	box(640,683,maxf(364,f.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+48),45,24,ink)
	label(message,640,681,24,white)

func _hud(pulse: float) -> void:
	var beat: float = Conductor.song_beat
	var elapsed: float = Conductor.song_time_sec-feedback_time
	var show_grade: bool = elapsed < t.feedback_sec
	var count: bool = beat < stage.count_in
	var listening: bool = _is_call(beat)
	box(145,55,186,55,28,ink)
	label("%d  COMBO" % judge.combo,145,53,29,t.accent if garden.energy else white)
	if count:
		label("Copy " + stage.characters[0].display_name + "!",640,80,56,white,9)
		label(str(mini(stage.count_in,stage.count_in-floori(beat))),640,185,105+int(16*pulse),t.accent,12)
		_footer(controls + "    •    Repeat the rhythm")
		return
	var word: String = t.call_text if listening else t.reply_text
	var color: Color = t.primary if listening else t.secondary
	if next_cue == INF and next_hit == INF:
		word = t.finish_text
		color = t.accent
	move(640,72,-.035 if listening else .035)
	box(0,5,300,79,40,ink)
	box(0,0,300,79,40,color,6)
	label(word,0,-3,48,white if listening else ink)
	back()
	var age: float = Conductor.song_time_sec-caller_time
	if age < t.cue_burst_sec:
		_burst(496,435,age/t.cue_burst_sec,t.accent,1)
	if show_grade:
		var c: Color = _grade_color(feedback)
		move(640,213-minf(elapsed*110,24),-.085)
		if t.feedback.get(feedback):
			image(t.feedback[feedback],0,0,244,85)
		else:
			label(feedback.capitalize()+"!",0,0,58,c,12)
		back()
		if feedback != "miss":
			_burst(784,435,elapsed/t.feedback_sec,c,1.38 if loud else 1.0)
	if prefs.assist:
		_guide(beat,pulse)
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
	arc(461,676,21+pulse*3,0,TAU,white,4)
	for event: Dictionary in stage.events:
		var x: float = 461+(event.beat-beat)*t.beat_spacing
		if x<364 or x>916 or event.type == "count":
			continue
		var call: bool = event.type == "cue"
		var token: Texture2D = t.cue_token if call else t.hit_token
		if token:
			image(token,x,676,34,34)
		elif call:
			oval(x,676,13,13,t.primary)
		else:
			oval(x,676,16,16,t.secondary)
			oval(x-5,675,2,4,ink)
			oval(x+5,675,2,4,ink)
	poly([Vector2(450,638),Vector2(472,638),Vector2(461,651)],t.accent,3)
	label("Listen",216,681,28,white,5)
	oval(143,683,12,12,t.primary,4)
	label("Tap",1112,681,28,white,5)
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
	label(controls,640,485,25,ink)

func _score(pulse: float) -> void:
	var grade_color: Color = t.accent if judge.accuracy()>=90 else (t.secondary if judge.accuracy()>=70 else t.miss)
	var k: float = 1-.25*pow(1-intro,3.0)+pulse*.02
	move(640,146,-.04,k,k)
	label(judge.rank(),0,0,83,grade_color,11)
	back()
	label("%.1f%% accuracy    /    %d max combo"%[judge.accuracy(),judge.best],640,225,32,ink)
	for i: int in 4:
		var x: float = 433+138*i
		var key: String = ["perfect","good","early","miss"][i]
		var amount: int = judge.count(key)+(judge.count("late") if i==2 else 0)
		box(x,318,124,100,24,_grade_color(key),4)
		label(str(amount),x,298,42,ink)
		label("Early / Late" if i==2 else key.capitalize(),x,341,21,ink)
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
		draw_rect(Rect2(640-width/2,445,width,44),t.good if i==0 else t.perfect)
	draw_line(Vector2(640,438),Vector2(640,496),ink,4)
	var index: int = 0
	for item: Dictionary in judge.history:
		if is_finite(item.delta_ms):
			oval(640+item.delta_ms*260/limit,453+(index%4)*9,5,5,white,3)
			index += 1
	label("-%d ms"%limit,427,520,20,ink)
	label("0 ms",640,520,20,ink)
	label("+%d ms"%limit,853,520,20,ink)
