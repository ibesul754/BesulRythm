class_name StageView
extends ParadeCast

var gamepad: bool = false
var show_fps: bool = false

var calls: Array[float] = []
var config: StageConfig
var cast: Array[StageConfig]
var beat: float
var combo: int
var call_age: float
var age: float
var result: String
var pose: String
var wind: float
var prepare: float
var hit: float
var cue: float
var miss: float
var hold: bool
var celebration: bool
var final_beat: float
var cue_big: bool = false
var grade_at: Vector2 = Vector2(640,213)
var target: Vector2 = Vector2(844,414)
var source: Vector2 = Vector2(397,414)

func setup(stage: StageConfig, roster: Array[StageConfig]) -> void:
	config = stage
	cast = roster
	palette(stage.theme)
	final_beat = stage.events.back().beat
	for event: Dictionary in stage.events:
		if event.type=="cue":
			calls.append(event.beat)

func animate(next_call: float, next_note: float, caller_time: float, hit_time: float,
		grade: String, charging: bool, chain: int, party: bool, big: bool) -> void:
	beat = Conductor.song_beat
	pulse = pow(1.0-Conductor.beat_phase,3)*t.beat_pulse
	sway = sin(PI*beat)*t.beat_pulse
	combo = chain
	hold = charging
	celebration = party
	call_age = Conductor.song_time_sec-caller_time
	age = maxf(0,Conductor.song_time_sec-hit_time-(t.hitstop_sec if big else 0.0))
	result = grade
	var impact: float = 1-smoothstep(0,maxf(.05,t.recovery_sec),age)
	miss = impact if grade=="miss" else 0
	hit = impact if grade!="miss" else 0
	cue = 1-smoothstep(0,t.cue_burst_sec,call_age)
	wind = smoothstep(t.windup_beats,0,next_note)
	prepare = smoothstep(t.windup_beats,0,next_call)
	pose = "anticipation" if wind>.05 or hold else "idle"
	if impact>0:
		pose = "miss" if miss>0 else ("hit" if grade=="perfect" else "good")
	if party:
		pose = "celebrate"
	queue_redraw()

func illustrate() -> void:
	paint_rect(Rect2(-122,-122,1524,964),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1304+pulse*7,744+pulse*4)
	else:
		sky()
	if t.midground:
		image(t.midground,640,360-pulse*3,1280,720)
	else:
		setting()
	perform()
	if t.foreground:
		image(t.foreground,640,360+pulse*2,1280,720)
	else:
		front()
	if combo>=t.energy_combo:
		for i: int in 8:
			star(34+173*i,266+90*sin(i*4.2+beat),7+5*pulse,t.accent,sway*.4)

func _state(player: bool) -> String:
	if celebration:
		return "celebrate"
	if player:
		return pose
	return "hit" if cue>0 else ("anticipation" if prepare>.05 else "idle")

func procedural(index: int,player: bool = false) -> bool:
	return config.characters[index].pose(_state(player))==null

func actor(index: int,x: float,y: float,k: float,angle: float = 0.0,player: bool = false) -> void:
	var who: CharacterConfig = config.characters[index]
	var state: String = _state(player)
	var texture: Texture2D = who.pose(state)
	var squash: float = .036*pulse+.13*(hit+miss if player else cue)-.05*(wind if player else prepare)
	move(x,y,angle,k*(1+squash),k*(1-squash))
	if texture:
		var size: Vector2 = texture.get_size()*who.sprite_scale
		paint_texture_rect(texture,Rect2(who.anchor_offset-size*.5,size),false,who.tint)
	else:
		face(who.rig,state)
	back()

func prop(id: String,x: float,y: float,w: float,h: float) -> bool:
	if not t.props.get(id):
		return false
	image(t.props[id],x,y,w,h)
	return true

func sky() -> void:
	pass

func setting() -> void:
	pass

func perform() -> void:
	pass

func front() -> void:
	pass

var judge: Judgment
var arena: ArenaState
var last_event: Dictionary = {}

func bind(run: Judgment) -> void:
	judge = run
	if config.mode=="brawl":
		judge.duel = DuelState.new()
		judge.duel.setup(config)
	if config.category==3 or config.mode=="brawl":
		pads = HeistControls.new()
	if config.mode=="vault":
		judge.fever_threshold = int(config.options.get("fever_combo",12))
	if config.mode=="arena":
		arena = ArenaState.new()
		arena.setup(config,judge)
		arena.sound = play_effect

func play_effect(id: String) -> void:
	Conductor.sound(config.sounds[id])

# Keep the illustrative rig's design size when swapping high-resolution prints.
func override_actor(index: int,state: String,at: Vector2,size: Vector2) -> bool:
	var who: CharacterConfig = config.characters[index]
	var art: Texture2D = who.pose(state)
	if not art:
		return false
	var extent: Vector2 = size*who.sprite_scale
	paint_texture_rect(art,Rect2(at+who.anchor_offset-extent*.5,extent),false,who.tint)
	return true

var pads: HeistControls
