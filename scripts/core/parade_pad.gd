class_name ParadePad
extends RefCounted

# Preserve physical edges, including trigger releases during a paused sustain.
const DIRECTIONS: Array[StringName] = [&"ui_left",&"ui_right",&"ui_up",&"ui_down"]
const TOKEN_BASE: int = 200000
var stick: Vector2 = Vector2.ZERO
var digital: Vector2 = Vector2.ZERO
var down: Dictionary[int,bool] = {}
var velocity: Vector2 = Vector2.ZERO
var nav: int = -1
var repeat_in: float = 0
var speed: float = ProjectSettings.get_setting("parade/cursor_speed",2100.0)
var snap: float = ProjectSettings.get_setting("parade/cursor_snap",1.65)

func axis() -> Vector2:
	if digital!=Vector2.ZERO:
		return digital.normalized()
	return stick.normalized()*clampf((stick.length()-.22)/.78,0,1)

func direction() -> int:
	var v: Vector2 = axis()
	if v.length()<(.32 if nav>=0 else .5):
		return -1
	if absf(v.x)>absf(v.y):
		return 0 if v.x<0 else 1
	return 2 if v.y<0 else 3

func motion(event: InputEventJoypadMotion) -> void:
	if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		stick[event.axis] = event.axis_value

func edge(event: InputEvent) -> int:
	var index: int
	var active: bool
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			return -1
		index = TOKEN_BASE+32+event.axis
		active = event.axis_value>=(.25 if down.has(index) else .55)
	else:
		index = TOKEN_BASE+event.button_index
		active = event.pressed
	if active==down.has(index):
		return -1
	if active:
		down[index] = true
	else:
		down.erase(index)
	for i: int in DIRECTIONS.size():
		if event.is_action(DIRECTIONS[i]):
			digital += [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][i]*(1 if active else -1)
	return index

func aim(p: Vector2,delta: float,judge: Judgment,beat: float,lead: float) -> Vector2:
	var input: Vector2 = axis()
	velocity = velocity.lerp(input*speed,1-exp(-48*delta))
	var next: Vector2 = p+velocity*minf(delta,.05)
	# Only attract to a visible, playable seal. A held slider follows its moving
	# center while the player keeps contact, with stick input for corrections.
	if not judge.slider.is_empty():
		var e: Dictionary = judge.slider.event
		var rail: Vector2 = ArcadeChart.curve(e,(beat-e.beat)/e.duration)
		velocity = Vector2.ZERO
		return rail+input*judge.radius*.58
	for note: Dictionary in judge.notes:
		if note.done:
			continue
		var e: Dictionary = note.event
		if e.beat-beat>lead:
			break
		var target: Vector2 = ArcadeChart.point(e)
		if e.type=="twin":
			var other: Vector2 = ArcadeChart.point(e,true)
			if p.distance_squared_to(other)<p.distance_squared_to(target):
				target = other
		var distance: float = p.distance_to(target)
		if distance<judge.radius*snap and (target-p).dot(input)>=-judge.radius*.32:
			next = next.lerp(target,1-exp(-52*delta))
			velocity *= .4
		break
	return next.clamp(ArcadeChart.FIELD.position,ArcadeChart.FIELD.end)
