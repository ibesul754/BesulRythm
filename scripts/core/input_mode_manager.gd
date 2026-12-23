class_name InputModeManager
extends RefCounted

enum Mode { AUTO, GAMEPAD, KEYBOARD, TOUCH }
const NAMES: Array[String] = ["AUTO (Stable)","XBOX GAMEPAD","KEYBOARD","TOUCH"]
const DEBOUNCE: int = 1150
var lock: int = 0
var active: int = Mode.KEYBOARD
var switched: int = -DEBOUNCE

# Input stays live on every device. Only the displayed prompts are locked.
func observe(device: int, now: int = Time.get_ticks_msec()) -> bool:
	if lock!=Mode.AUTO:
		active = lock
	elif device!=active and now-switched>=DEBOUNCE:
		switched = now
		active = device
	return active==Mode.GAMEPAD
