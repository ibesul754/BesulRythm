class_name ParadePad
extends RefCounted

# Preserve physical edges, including trigger releases during a paused sustain.
const DIRECTIONS: Array[StringName] = [&"ui_left",&"ui_right",&"ui_up",&"ui_down"]
const TOKEN_BASE: int = 200000
var stick: Vector2 = Vector2.ZERO
var digital: Vector2 = Vector2.ZERO
var down: Dictionary[int,bool] = {}
var nav: int = -1
var repeat_in: float = 0
func axis() -> Vector2:
	if digital!=Vector2.ZERO:
		return digital.normalized()
	return stick.normalized()*clampf((stick.length()-.25)/.75,0,1)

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
