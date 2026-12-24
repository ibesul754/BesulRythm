class_name ArcadeChart
extends RefCounted

const SHAPES: Array[String] = ["laser","ring","saw","wall","burst","diamond"]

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
		"saber":
			var dirs: Array[String] = ["left","right","up","down"]
			match e.get("type"):
				"wall": return e.get("direction") in ["left","right"]
				"twin": return e.get("left") in dirs and e.get("right") in dirs
				"slice","arc":
					if not number(e.get("hand")) or not number(e.get("lane")) or e.hand!=floorf(e.hand) or e.lane!=floorf(e.lane) or e.hand<0 or e.hand>1 or e.lane<0 or e.lane>3 or e.get("direction") not in dirs:
						return false
					if int(e.lane)/2!=int(e.hand):
						return false
					return e.type=="slice" or (e.get("end_direction") in dirs and number(e.get("duration")) and e.duration>0)
			return false
		"vault":
			match e.get("type"):
				"tap","chord","call": return true
				"hold": return number(e.get("duration")) and e.duration>0
				"double": return number(e.get("spacing",.5)) and e.get("spacing",.5)>0
			return false
		"drums":
			return e.get("type") in ["left","right","chord"] or (e.get("type")=="call" and e.get("hand") in ["left","right","chord"])
		"brawl":
			match e.get("type"):
				"parry","counter","clash","feint": return true
				"telegraph": return e.get("action") in ["parry","counter","clash","double","hold"]
				"phase_change": return number(e.get("phase")) and e.phase>=1
				"hold": return number(e.get("duration")) and e.duration>0
				"double": return number(e.get("spacing",.5)) and e.get("spacing",.5)>0
			return false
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
	for k: String in ["sync_ms","boss_hp","approach","shield","speed","cooldown","dash_beats"]:
		if not number(data.get(k,1)) or data.get(k,1)<=0:
			return "Bad "+k
	if data.mode not in ["arena","brawl","drums","vault","saber"]:
		return "Unknown mode"
	if data.mode in ["brawl","vault","saber"] and not data.has("approach"):
		return "Missing approach"
	if data.mode=="saber" and data.get("style") not in ["verdict","rotor","street","velvet"]:
		return "Unknown tunnel style"
	if data.mode in ["vault","saber"]:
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
	if data.mode=="brawl":
		if not data.has("boss_hp") or not data.has("shield") or not number(data.get("finisher_bonus",0)) or data.get("finisher_bonus",0)<0:
			return "Missing fighter health"
	if data.mode=="arena":
		for key: String in ["shield","speed","cooldown","dash_beats"]:
			if not data.has(key):
				return "Missing "+key
		if not data.get("boss") is bool or data.shield!=floorf(data.shield):
			return "Invalid arena settings"
	if data.mode in ["arena","vault","saber"]:
		if not data.get("phases") is Array or data.phases.is_empty():
			return "Missing phases"
		var boundary: float = -1
		for phase: Variant in data.phases:
			var value: Variant = phase
			if data.mode in ["vault","saber"]:
				if not phase is Dictionary or not phase.get("name") is String or not unit(phase.get("energy")):
					return "Invalid chapter"
				value = phase.get("beat")
			if not number(value) or value<=boundary:
				return "Invalid phase boundary"
			boundary = value
	if data.has("tempo_map"):
		if not data.tempo_map is Array or data.tempo_map.size()<2:
			return "Tempo anchors missing"
		var prior: Vector2 = Vector2(-1,-1)
		for mark: Variant in data.tempo_map:
			if not mark is Dictionary or not number(mark.get("beat")) or not number(mark.get("second")) or mark.beat<=prior.x or mark.second<=prior.y:
				return "Invalid tempo anchor"
			prior = Vector2(mark.beat,mark.second)
	var finisher: bool = false
	var last: float = -1
	var busy: float = -1
	var playable: int = 0
	for e: Variant in data.events:
		if not e is Dictionary or not valid_event(e,data.mode) or e.beat<last:
			return "Invalid or unsorted "+str(data.mode)+" event"
		last = e.beat
		if e.type not in ["call","count","telegraph","phase_change","feint"]:
			if finisher:
				return "Notes after finisher"
			if e.get("finisher",false):
				if e.type!="clash":
					return "Only a clash can finish a duel"
				finisher = true
			if data.mode!="arena" and last<=busy:
				return "Overlapping input"
			busy = last
			if e.type in ["hold","arc"]:
				busy += e.duration
			elif e.type=="double":
				busy += e.get("spacing",.5)
			playable += 1
	if data.mode=="brawl" and not finisher:
		return "Duel needs a final clash"
	return "" if playable else "No playable events"
