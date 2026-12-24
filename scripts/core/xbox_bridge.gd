class_name XboxBridge
extends RefCounted

# Windows.Gaming.Input button flags in the order sent by the WebView2 host.
const BUTTONS: Array[JoyButton] = [JOY_BUTTON_START,JOY_BUTTON_BACK,JOY_BUTTON_A,
	JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]
const AXES: Array[JoyAxis] = [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y,JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]
var callback: JavaScriptObject
var send: Callable
var mask: int = 0
var axes: Array[float] = [0,0,0,0,0,0]
var active: bool = false
signal interrupted
var waiting_for_neutral: bool = false

func attach(receiver: Callable) -> void:
	send = receiver
	if OS.has_feature("web"):
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		if window.BesulRythmXbox==true:
			active = true
			callback = JavaScriptBridge.create_callback(read)
			window.beatPad = callback
			window.chrome.webview.postMessage("ready")

func read(values: Array) -> void:
	if values.size()==5:
		values = values+[0,0]
	if values.size()!=7:
		return
	var buttons: int = int(values[0])
	if buttons<0:
		if waiting_for_neutral:
			return
		waiting_for_neutral = true
		interrupted.emit()
		# Release held actions only after the song is paused.
		values = [0,0,0,0,0,0,0]
		buttons = 0
	elif waiting_for_neutral:
		# The button that wakes a controller must not resume or restart.
		if buttons!=0 or Vector2(values[1],values[2]).length()>.22 or Vector2(values[5],values[6]).length()>.25 or maxf(values[3],values[4])>.25:
			return
		waiting_for_neutral = false
	# The trigger axes come after stick and digital direction edges.
	for i: int in [0,1,4,5]:
		_axis(i,float(values[i+1]))
	# Apply all directions before any dash in the same hardware reading.
	for i: int in [6,7,8,9,0,1,2,3,4,5,10,11]:
		if (buttons^mask)&(1<<i):
			var change: InputEventJoypadButton = InputEventJoypadButton.new()
			change.button_index = BUTTONS[i]
			change.pressed = (buttons&(1<<i))!=0
			send.call(change)
	for i: int in [2,3]:
		_axis(i,float(values[i+1]))
	mask = buttons


func _axis(i: int,value: float) -> void:
	if value==axes[i]:
		return
	axes[i] = value
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.axis = AXES[i]
	motion.axis_value = value
	send.call(motion)
