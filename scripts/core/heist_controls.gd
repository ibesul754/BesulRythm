class_name HeistControls
extends RefCounted

# Both the renderer and input path use the same landscape design coordinates.
const PADS: Array[String] = ["tap","hold","double"]
const CENTERS: Array[Vector2] = [Vector2(637,626),Vector2(880,626),Vector2(1123,626)]
const ANGLE: float = -.092
var owners: Dictionary[int,int] = {}
var strike_time: Array[float] = [-INF,-INF,-INF]

func pad_at(p: Vector2) -> int:
	for i: int in CENTERS.size():
		var q: Vector2 = (p-CENTERS[i]).rotated(-ANGLE)
		if absf(q.y)<=71 and absf(q.x+.15*q.y)<=117:
			return i
	return -1

func push(token: int, pad: int, now: float) -> void:
	owners[token] = pad
	strike_time[pad] = now

func pressure(index: int,now: float) -> float:
	var bounce: float = 1-smoothstep(.016,.146,now-strike_time[index])
	return maxf(.57 if owners.values().has(index) else 0.0,bounce)
