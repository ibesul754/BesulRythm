class_name Judgment
extends RefCounted

const DEFAULT_WINDOWS: Array[float] = [45.0, 95.0, 135.0]
var windows: Array[float] = DEFAULT_WINDOWS.duplicate()
var notes: Array[Dictionary] = []
var history: Array[Dictionary] = []
var combo: int = 0
var best: int = 0
var points: float = 0.0
var strays: int = 0

func setup(events: Array[Dictionary], bpm: float, limits: Array[float]) -> void:
	windows = limits
	for event: Dictionary in events:
		if event.type == "hit":
			notes.append({"time": event.beat * 60.0 / bpm, "event": event, "done": false,
				"scale": event.get("window_scale", 1.0)})

func grade(delta_ms: float, scale: float = 1.0) -> String:
	var distance: float = absf(delta_ms) / scale
	if distance <= windows[0] + 0.000001:
		return "perfect"
	if distance <= windows[1] + 0.000001:
		return "good"
	if distance <= windows[2] + 0.000001:
		return "early" if delta_ms < 0 else "late"
	return "miss"

func tap(time: float) -> Dictionary:
	var nearest: Dictionary = {}
	var error: float = INF
	for note: Dictionary in notes:
		if note.done:
			continue
		var distance: float = (time - note.time) * 1000.0
		if absf(distance) < absf(error) and grade(distance, note.scale) != "miss":
			error = distance
			nearest = note
	if nearest.is_empty():
		combo = 0
		strays += 1
		return {"grade": "miss", "stray": true}
	return _record(nearest, grade(error, nearest.scale), error)

func expire(time: float) -> Array[Dictionary]:
	var expired: Array[Dictionary] = []
	for note: Dictionary in notes:
		if not note.done and (time - note.time) * 1000.0 > windows[2] * note.scale + 0.000001:
			expired.append(_record(note, "miss", INF))
	return expired

func _record(note: Dictionary, result: String, delta_ms: float) -> Dictionary:
	note.done = true
	combo = 0 if result == "miss" else combo + 1
	best = maxi(best, combo)
	points += float({"perfect": 1.0, "good": 0.75, "early": 0.4, "late": 0.4, "miss": 0.0}[result])
	var entry: Dictionary = {"grade": result, "delta_ms": delta_ms, "event": note.event}
	history.append(entry)
	return entry

func accuracy() -> float:
	return 100.0 * points / maxi(1, notes.size() + strays)

func rank() -> String:
	return "SUPERB!" if accuracy() >= 90 else ("OK" if accuracy() >= 70 else "Try Again")

func count(kind: String) -> int:
	var total: int = strays if kind == "miss" else 0
	for entry: Dictionary in history:
		if entry.grade == kind:
			total += 1
	return total
