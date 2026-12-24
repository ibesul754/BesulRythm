class_name Judgment
extends RefCounted

const DEFAULT_WINDOWS: Array[float] = [45.0, 95.0, 135.0]
var windows: Array[float] = DEFAULT_WINDOWS.duplicate()
var notes: Array[Dictionary] = []
var history: Array[Dictionary] = []
var combo: int = 0
var best: int = 0
var points: float = 0.0
var fever_threshold: int = 0
var clean_chain: int = 0
var haul: int = 0
var fever: bool:
	get:
		return fever_threshold>0 and clean_chain>=fever_threshold
var strays: int = 0
var held: Dictionary = {}
var sync_ms: float = 40.0
var pending: Dictionary = {}
var late_hand: Dictionary = {}
var cursor: int = 0
var duel: DuelState
var rate: float = 1.0
var stage_clear: bool = false
var arena_total: int = 0
var arena_cleared: int = 0
var damage: int = 0
var grazes: int = 0

# Each audible subdivision gets its own signed error, even in a grouped gesture.
static func expand(events: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for event: Dictionary in events:
		var kind: String = event.type
		if kind=="arc" and not event.has("expanded"):
			event = event.duplicate()
			event.expanded = true
			result.append(event)
			var tail: Dictionary = event.duplicate()
			tail.type = "arc_end"
			tail.beat += event.duration
			tail.direction = event.end_direction
			result.append(tail)
			continue
		if kind=="hold":
			var start: Dictionary = event.duplicate()
			start.type = "hold_start"
			var end: Dictionary = event.duplicate()
			end.type = "hold_end"
			end.beat += event.duration
			result.append_array([start,end])
			continue
		var total: int = 2 if kind == "double" else (int(event.get("count",3)) if kind=="burst" else 1)
		for i: int in total:
			var step: Dictionary = event.duplicate()
			if kind in ["tap","single","double","burst"]:
				step.type = "hit"
				step.gesture = kind
				step.part = i
				step.beat += i*float(event.get("spacing",.5))
				step.big = event.get("big",false) and i==total-1
			elif kind == "call":
				step.type = "cue"
			result.append(step)
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.beat < b.beat)
	return result


func setup(events: Array[Dictionary], bpm: float, limits: Array[float], anchors: Array = [],expanded: bool = false) -> void:
	var grid: BeatGrid = BeatGrid.new(bpm,anchors)
	windows = limits
	cursor = 0
	duel = null
	stage_clear = false
	pending = {}
	late_hand = {}
	arena_total = 0
	arena_cleared = 0
	damage = 0
	grazes = 0
	notes.clear()
	history.clear()
	held = {}
	combo = 0
	best = 0
	strays = 0
	points = 0
	clean_chain = 0
	haul = 0
	var start_note: Dictionary = {}
	for event: Dictionary in events if expanded else expand(events):
		if event.type=="hazard":
			arena_total += 1
		if event.type in ["slice","twin","wall","arc","arc_end","hit","hold_start","hold_end","left","right","chord","parry","counter","clash"]:
			notes.append({"time": grid.seconds(event.beat), "event": event, "done": false,
				"scale": event.get("window_scale", 1.0)})
			if event.type == "hold_start":
				start_note = notes.back()
			elif event.type == "hold_end" and not start_note.is_empty():
				start_note.release = notes.back()
				start_note.event.until = event.beat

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
	for index: int in range(cursor,notes.size()):
		var note: Dictionary = notes[index]
		if note.time>time+.5*rate:
			break
		if note.done or note.event.type == "hold_end" or not held.is_empty():
			continue
		var distance: float = (time - note.time) * 1000.0/rate
		if absf(distance) < absf(error) and grade(distance, note.scale) != "miss":
			error = distance
			nearest = note
	if nearest.is_empty():
		combo = 0
		clean_chain = 0
		strays += 1
		return {"grade": "miss", "stray": true}
	if nearest.has("release"):
		held = nearest.release
	return _record(nearest, grade(error, nearest.scale), error)

func release(time: float) -> Dictionary:
	if held.is_empty():
		return {}
	var note: Dictionary = held
	held = {}
	var error: float = (time - note.time)*1000.0/rate
	return _record(note,grade(error,note.scale),error)

func expire(time: float) -> Array[Dictionary]:
	var expired: Array[Dictionary] = []
	for i: int in range(cursor,notes.size()):
		var note: Dictionary = notes[i]
		if note.time>time and not note.has("first"):
			break
		if not note.done and note.has("first") and (time-note.first)*1000.0/rate>sync_ms+.000001:
			expired.append(_timeout_chord(note))
		elif not note.done and not note.has("first") and (time - note.time) * 1000.0/rate > windows[2] * note.scale + 0.000001:
			if note.event.type == "hold_end":
				held = {}
			expired.append(_record(note, "miss", INF))
	return expired

func _record(note: Dictionary, result: String, delta_ms: float) -> Dictionary:
	note.done = true
	while cursor<notes.size() and notes[cursor].done:
		cursor += 1
	if duel:
		duel.resolve(note.event,result)
	combo = 0 if result in ["miss","half"] else combo + 1
	best = maxi(best, combo)
	var credit: float = float({"perfect": 1.0, "good": 0.75, "early": 0.4, "late": 0.4, "miss": 0.0, "half": 0.5}[result])
	points += credit
	clean_chain = clean_chain+1 if result in ["perfect","good"] else 0
	if fever_threshold>0:
		haul += roundi(credit*100)*(2 if fever else 1)
	var entry: Dictionary = {"grade": result, "delta_ms": delta_ms, "event": note.event}
	history.append(entry)
	return entry

func accuracy() -> float:
	if arena_total>0:
		return clampf(100.0*(arena_cleared-damage+minf(grazes*.12,damage*.5))/arena_total,0,100)
	return 100.0 * points / maxi(1, notes.size() + strays)

func rank() -> String:
	if duel and not duel.won:
		return "Try Again"
	return "SUPERB!" if accuracy() >= 90 else ("OK" if accuracy() >= 70 else "Try Again")

func count(kind: String) -> int:
	var total: int = strays if kind == "miss" else 0
	for entry: Dictionary in history:
		if entry.grade == kind:
			total += 1
	return total

func _timeout_chord(note: Dictionary) -> Dictionary:
	pending = {}
	late_hand = note
	return _record(note,"half",note.error)

func strike(time: float, hand: int, _position: Vector2 = Vector2.ZERO, _touch: bool = false, pad: String = "", trigger_chord: bool = false, direction: String = "") -> Dictionary:
	if not held.is_empty():
		return {}
	if not pending.is_empty():
		if hand<0 or (pad=="hold" and not trigger_chord):
			return {}
		var spread: float = (time-pending.first)*1000.0/rate
		if spread > sync_ms+.000001:
			return _timeout_chord(pending)
		if hand!=pending.hand:
			if pending.event.type=="twin" and not _matches(pending.event,hand,direction):
				var failed: Dictionary = pending
				pending = {}
				return _record(failed,"miss",(time-failed.time)*1000/rate)
			var chord: Dictionary = pending
			pending = {}
			var err: float = (time-chord.time)*1000.0/rate
			var worst: float = err if absf(err)>absf(chord.error) else chord.error
			var tier: String = grade(worst,chord.scale)
			return _record(chord,tier if tier in ["perfect","good"] else "half",worst)
		return {}
	var nearest: Dictionary = {}
	var delta_ms: float = INF
	for index: int in range(cursor,notes.size()):
		var note: Dictionary = notes[index]
		if note.time>time+.5*rate:
			break
		if note.done or note.event.type=="hold_end":
			continue
		var d: float = (time-note.time)*1000/rate
		if absf(d)>=absf(delta_ms) or grade(d,note.scale)=="miss":
			continue
		delta_ms = d
		nearest = note
	# The late half of one chord cannot also break the combo as a stray.
	if not late_hand.is_empty() and hand!=late_hand.hand:
		var gap: float = absf(time-late_hand.time)*1000/rate
		if gap<absf(delta_ms) and gap<=windows[2]*late_hand.scale:
			late_hand = {}
			return {}
	if nearest.is_empty():
		combo = 0
		clean_chain = 0
		strays += 1
		return {"grade":"miss","stray":true}
	var event: Dictionary = nearest.event
	if not _matches(event,hand,direction):
		return _record(nearest,"miss",delta_ms)
	# The controller's right trigger doubles as a slam hand. Touch HOLD
	# remains exclusively a sustain, including on a pending second edge.
	if event.type in ["chord","clash","twin"] and (hand<0 or (pad=="hold" and not trigger_chord)):
		return _record(nearest,"miss",delta_ms)
	if pad!="" and event.type not in ["chord","clash","twin"]:
		var expected: String = "hold" if event.type=="hold_start" else ("double" if event.type=="counter" else event.get("gesture","tap"))
		if pad!=expected:
			return _record(nearest,"miss",delta_ms)
	if nearest.has("release"):
		held = nearest.release
	if event.type in ["chord","clash","twin"]:
		pending = nearest
		pending.first = time
		pending.error = delta_ms
		pending.hand = hand
		return {}
	if duel and event.get("gesture")=="double" and hand!=1:
		return _record(nearest,"miss",delta_ms)
	if (event.type in ["left","parry"] and hand!=0) or (event.type in ["right","counter"] and hand!=1):
		return _record(nearest,"miss",delta_ms)
	return _record(nearest,grade(delta_ms,nearest.scale),delta_ms)

func finish() -> void:
	expire(INF)

func _matches(event: Dictionary, hand: int, direction: String) -> bool:
	if event.type=="twin":
		return hand in [0,1] and (direction in ["quick","heavy"] or direction==(event.left if hand==0 else event.right))
	if event.type=="wall":
		return direction==event.direction or (direction=="quick" and hand==int(event.direction=="right"))
	if event.type in ["slice","arc","arc_end"]:
		return hand==event.hand and direction in [event.direction,"quick"]
	return true
