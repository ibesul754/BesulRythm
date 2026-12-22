extends StageView

@onready var garden: Garden = $Garden
@onready var caller: Bunny = $Caller
@onready var bunny: Bunny = $Player

func setup(stage: StageConfig,roster: Array[StageConfig]) -> void:
	super.setup(stage,roster)
	garden.palette(t)
	garden.lanterns = false
	caller.setup(stage,0)
	bunny.setup(stage,1)
	caller.position = Vector2(276,570)
	bunny.position = Vector2(1004,570)
	caller.scale = Vector2.ONE*1.05
	bunny.scale = caller.scale
	target = Vector2(784,435)
	source = Vector2(496,435)

func illustrate() -> void:
	garden.energy = combo>=t.energy_combo
	garden.queue_redraw()

func animate(next_call: float,next_note: float,caller_time: float,hit_time: float,
		grade: String,charging: bool,chain: int,party: bool,big: bool) -> void:
	super.animate(next_call,next_note,caller_time,hit_time,grade,charging,chain,party,big)
	caller.strike("hit",caller_time,cue_big)
	bunny.strike("hit" if grade=="perfect" else ("miss" if grade=="miss" else "good"),hit_time,big)
	caller.animate(next_call,party)
	bunny.animate(next_note,party)
