class_name SaberInput
extends RefCounted

const DIRECTIONS: Array[String] = ["up","down","left","right"]
const KEYS: Array[Key] = [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
const PAD: Array[JoyButton] = [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_B]
var sticks: Array[Vector2] = [Vector2.ZERO,Vector2.ZERO]
var ready: Array[bool] = [true,true]
var fingers: Dictionary = {}
var stroke: Callable

func _init(receiver: Callable) -> void:
	stroke = receiver

func reset() -> void:
	fingers.clear()
	sticks = [Vector2.ZERO,Vector2.ZERO]
	ready = [true,true]

static func direction(v: Vector2) -> String:
	if absf(v.y)>absf(v.x):
		return "up" if v.y<0 else "down"
	return "left" if v.x<0 else "right"

func flick(axis: int,value: float) -> void:
	var hand: int = axis/2
	sticks[hand][axis%2] = value
	var size: float = sticks[hand].length()
	if size<.29:
		ready[hand] = true
	elif ready[hand] and size>.65:
		ready[hand] = false
		stroke.call(hand,direction(sticks[hand]))

static func action(index: int) -> String:
	return ("slice_left_" if index<4 else "slice_right_")+DIRECTIONS[index%4]

func press(event: InputEvent) -> bool:
	var index: int = -1
	if event is InputEventJoypadButton:
		if event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			var right: bool = event.button_index==JOY_BUTTON_RIGHT_SHOULDER
			stroke.call(int(right),"right" if right else "left")
			return true
	elif event is InputEventJoypadMotion:
		stroke.call(int(event.axis==JOY_AXIS_TRIGGER_RIGHT),"heavy")
		return true
	elif event is InputEventKey:
		if not event.pressed or event.echo:
			return true
		if event.keycode in [KEY_Q,KEY_E,KEY_Z,KEY_X]:
			stroke.call(int(event.keycode in [KEY_E,KEY_X]),"quick")
			return true
	for i: int in 8:
		if event.is_action(action(i)):
			index = i
			break
	if index<0:
		return false
	stroke.call(index/4,DIRECTIONS[index%4])
	return true

func pointer(event: InputEvent) -> bool:
	var id: int = event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else -1
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed:
			fingers[id] = {"start":event.position,"hand":int(event.position.x>=640),"last":""}
			return true
		if fingers.has(id):
			fingers.erase(id)
			return true
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and fingers.has(id):
		var data: Dictionary = fingers[id]
		var v: Vector2 = event.position-data.start
		if v.length()>=35:
			var dir: String = direction(v)
			if dir!=data.last:
				stroke.call(data.hand,dir)
				data.last = dir
			data.start = event.position
		return true
	return false
