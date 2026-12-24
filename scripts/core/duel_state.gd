class_name DuelState
extends RefCounted

var relaxed: bool = false
var hp: int
var maximum: int
var bonus: int
var hearts: int
var phase: int = 1
var won: bool = false
var ended: bool = false
var finish_beat: float = INF
var feint_at: float = -INF
var incoming: String = ""
var intent_at: float = -INF

func setup(stage: StageConfig) -> void:
	maximum = int(stage.options.boss_hp)
	hp = maximum
	bonus = int(stage.options.get("finisher_bonus",0))
	hearts = int(stage.options.shield)

func cue(event: Dictionary) -> void:
	match event.type:
		"phase_change": phase = int(event.phase)
		"feint": feint_at = event.beat
		"telegraph":
			incoming = event.action
			intent_at = event.beat

func resolve(event: Dictionary,grade: String) -> void:
	if ended:
		return
	if grade in ["half","miss"]:
		hearts = maxi(0,hearts-1)
	else:
		var power: int = 1
		match event.type:
			"clash": power = 9
			"counter","hit": power = 3
			"hold_start","hold_end": power = 2
		if event.get("finisher",false):
			power += bonus
		if grade in ["early","late"]:
			power = maxi(1,power/2)
		hp = maxi(0 if event.get("finisher",false) else 1,hp-power)
	won = hp==0
	ended = not relaxed and (won or hearts==0 or event.get("finisher",false))
	if ended:
		finish_beat = event.beat
