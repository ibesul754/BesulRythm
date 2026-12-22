class_name ArcadeChart
extends RefCounted

const FIELD: Rect2 = Rect2(84,134,1112,511)
const SHAPES: Array[String] = ["laser","ring","saw","wall","burst"]

static func number(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(n)

static func unit(n: Variant) -> bool:
	return number(n) and n>=0 and n<=1

static func valid_event(e: Dictionary, mode: String) -> bool:
	if not number(e.get("beat")) or e.beat<0 or not number(e.get("window_scale",1)) or e.get("window_scale",1)<=0:
		return false
	if not e.get("big",false) is bool or not number(e.get("pitch",1)) or e.get("pitch",1)<=0:
		return false
	if e.get("type")=="count":
		return true
	match mode:
		"vault":
			match e.get("type"):
				"tap","chord": return true
				"hold": return number(e.get("duration")) and e.duration>0
				"double": return number(e.get("spacing",.5)) and e.get("spacing",.5)>0
			return false
		"drums":
			return e.get("type") in ["left","right","chord"] or (e.get("type")=="call" and e.get("hand") in ["left","right","chord"])
		"flow":
			if e.get("type")=="slider":
				if not number(e.get("duration")) or e.duration<=0 or not e.get("path") is Array or e.path.size()<2 or e.path.size()>4:
					return false
				for p: Variant in e.path:
					if not p is Array or p.size()!=2 or not unit(p[0]) or not unit(p[1]):
						return false
				return true
			return unit(e.get("x")) and unit(e.get("y")) and (e.get("type")=="circle" or (e.get("type")=="twin" and unit(e.get("x2")) and unit(e.get("y2"))))
		"arena":
			if e.get("type")!="hazard" or not e.get("shape") is String or e.shape not in SHAPES:
				return false
			for key: String in ["warn","duration","width"]:
				if not number(e.get(key)) or e[key]<=0:
					return false
			if e.shape=="wall":
				return e.get("side") in ["top","bottom","left","right"] and unit(e.get("gap")) and unit(e.get("opening")) and e.opening>.05
			if not unit(e.get("x")) or not unit(e.get("y")):
				return false
			match e.shape:
				"laser": return number(e.get("angle")) and number(e.get("turn",0))
				"saw": return number(e.get("angle")) and number(e.get("turn"))
				"burst": return number(e.get("rays")) and e.rays>=2 and e.rays<=64 and floorf(e.rays)==e.rays
			return true
	return false

static func validate(data: Dictionary) -> String:
	for k: String in ["sync_ms","radius","approach","shield","speed","cooldown","dash_beats"]:
		if not number(data.get(k,1)) or data.get(k,1)<=0:
			return "Bad "+k
	if data.mode not in ["arena","flow","drums","vault"]:
		return "Unknown mode"
	if data.mode in ["flow","vault"] and not data.has("approach"):
		return "Missing approach"
	if data.mode=="vault":
		var threshold: Variant = data.get("fever_combo",12)
		if not number(threshold) or threshold<1 or floorf(threshold)!=threshold:
			return "Invalid fever threshold"
		if not number(data.get("sfx_db",-7)) or data.get("sfx_db",-7)>0:
			return "Invalid effects trim"
		if not data.get("kick_beats",[]) is Array:
			return "Invalid kick list"
		var last_kick: float = -1
		for kick: Variant in data.get("kick_beats",[]):
			if not number(kick) or kick<0 or kick<=last_kick:
				return "Invalid kick"
			last_kick = kick
	if data.mode=="arena":
		for key: String in ["shield","speed","cooldown","dash_beats"]:
			if not data.has(key):
				return "Missing "+key
		if not data.get("boss") is bool or data.shield!=floorf(data.shield):
			return "Invalid arena settings"
	if data.mode in ["arena","vault"]:
		if not data.get("phases") is Array or data.phases.is_empty():
			return "Missing phases"
		var boundary: float = -1
		for phase: Variant in data.phases:
			var value: Variant = phase
			if data.mode=="vault":
				if not phase is Dictionary or not phase.get("name") is String or not unit(phase.get("energy")):
					return "Invalid chapter"
				value = phase.get("beat")
			if not number(value) or value<=boundary:
				return "Invalid phase boundary"
			boundary = value
	var last: float = -1
	var busy: float = -1
	var playable: int = 0
	for e: Variant in data.events:
		if not e is Dictionary or not valid_event(e,data.mode) or e.beat<last:
			return "Invalid or unsorted "+str(data.mode)+" event"
		last = e.beat
		if e.type not in ["call","count"]:
			if data.mode!="arena" and last<=busy:
				return "Overlapping input"
			busy = last
			if e.type in ["slider","hold"]:
				busy += e.duration
			elif e.type=="double":
				busy += e.get("spacing",.5)
			playable += 1
	return "" if playable else "No playable events"

static func point(e: Dictionary,second: bool=false) -> Vector2:
	if e.type=="slider":
		return curve(e,0)
	return FIELD.position+FIELD.size*(Vector2(e.x2,e.y2) if second else Vector2(e.x,e.y))

static func curve(e: Dictionary,u: float) -> Vector2:
	var points: PackedVector2Array = []
	for p: Array in e.path:
		points.append(FIELD.position+FIELD.size*Vector2(p[0],p[1]))
	for depth: int in range(points.size()-1,0,-1):
		for i: int in depth:
			points[i] = points[i].lerp(points[i+1],clampf(u,0,1))
	return points[0]
