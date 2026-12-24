class_name ArenaState
extends RefCounted

const FIELD: Rect2 = Rect2(55,109,1170,534)
const SIZE: float = 11.0
var hero: Vector2 = Vector2(640,475)
var direction: Vector2 = Vector2.RIGHT
var dash_vector: Vector2
var dash_at: float = -INF
var queued_direction: Vector2 = Vector2.ZERO
var first_pending: int = 0
var safe_until: float = -INF
var graze_at: float = -INF
var hurt_at: float = -INF
var time: float = 0
var relaxed: bool = false
var hp: int
var chart: StageConfig
var score: Judgment
var near: Dictionary = {}
var cleared: Dictionary = {}
var trail: Array[Vector2] = []
var sound: Callable

func setup(stage: StageConfig,judge: Judgment) -> void:
	chart = stage
	score = judge
	hp = int(stage.options.shield)

func effect(id: String) -> void:
	if sound.is_valid():
		sound.call(id)

func request_dash(b: float,axis: Vector2) -> void:
	# Keep a press in the last 80 ms of recharge, even between video frames.
	var remaining: float = dash_at+chart.options.cooldown-b
	if remaining>0 and remaining<=chart.options.get("dash_buffer_ms",80)*chart.bpm/60000.0:
		queued_direction = axis.normalized() if axis!=Vector2.ZERO else direction
	else:
		dash(b,axis)

func dash(b: float,axis: Vector2) -> bool:
	if b<dash_at+chart.options.cooldown or (hp<=0 and not relaxed):
		return false
	queued_direction = Vector2.ZERO
	dash_at = b
	dash_vector = axis.normalized() if axis.length_squared()>0 else direction
	safe_until = maxf(safe_until,b+chart.options.dash_beats)
	trail.clear()
	effect("dash")
	return true

static func origin(e: Dictionary) -> Vector2:
	return FIELD.position+Vector2(e.x,e.y)*FIELD.size

static func angle(e: Dictionary,u: float) -> float:
	return deg_to_rad(e.angle+e.get("turn",0.0)*u)

static func bars(e: Dictionary,u: float) -> Array[Rect2]:
	var vertical: bool = e.side in ["left","right"]
	var size: Vector2 = FIELD.size if vertical else Vector2(FIELD.size.y,FIELD.size.x)
	var along: float = (u if e.side in ["left","top"] else 1-u)*size.x-e.width*.5
	var lo: float = clampf(e.gap-e.opening*.5,0,1)*size.y
	var hi: float = clampf(e.gap+e.opening*.5,0,1)*size.y
	var boxes: Array[Rect2] = []
	for r: Rect2 in [Rect2(along,0,e.width,lo),Rect2(along,hi,e.width,size.y-hi)]:
		if vertical:
			boxes.append(Rect2(FIELD.position+r.position,r.size))
		else:
			boxes.append(Rect2(FIELD.position+Vector2(r.position.y,r.position.x),Vector2(r.size.y,r.size.x)))
	return boxes

static func distance(e: Dictionary,u: float,p: Vector2) -> float:
	if e.shape=="wall":
		var best: float = INF
		for r: Rect2 in bars(e,u):
			best = minf(best,p.distance_to(p.clamp(r.position,r.end)))
		return best
	var v: Vector2 = p-origin(e)
	var radius: float = e.width*.5
	match e.shape:
		"diamond": return absf(absf(v.x)+absf(v.y)-(1-u)*850)*.707107-radius
		"ring": return absf(v.length()-u*900)-radius
		"burst":
			var step: float = TAU/e.rays
			return v.distance_to(Vector2.from_angle(roundf(v.angle()/step)*step)*u*1300)-radius
		"laser": return absf(v.cross(Vector2.from_angle(angle(e,u))))-radius
		"saw":
			var arm: Vector2 = Vector2.from_angle(angle(e,u))*435
			return v.distance_to(Geometry2D.get_closest_point_to_segment(v,-arm,arm))-radius
	return INF

func advance(b: float,axis: Vector2) -> void:
	if b<=time or (hp<=0 and not relaxed):
		return
	if axis.length_squared()>0:
		direction = axis.normalized()
	var steps: int = maxi(1,ceili((b-time)*55))
	var dt: float = (b-time)/steps
	for i: int in steps:
		time += dt
		if queued_direction!=Vector2.ZERO and time>=dash_at+chart.options.cooldown:
			dash(dash_at+chart.options.cooldown,queued_direction)
		var dashing: bool = time>=dash_at and time-dash_at<chart.options.dash_beats
		var velocity: Vector2 = dash_vector*1060 if dashing else axis.limit_length()*chart.options.speed
		hero += velocity*dt*60/chart.bpm
		hero = hero.clamp(FIELD.position+Vector2.ONE*SIZE,FIELD.end-Vector2.ONE*SIZE)
		if dashing:
			trail.push_front(hero)
		if trail.size()>18 or (not dashing and not trail.is_empty()):
			trail.pop_back()
		# Beatmaps are ordered. Overlapping hazards can finish out of order.
		for j: int in range(first_pending,chart.events.size()):
			var e: Dictionary = chart.events[j]
			if e.beat>time:
				break
			if e.type!="hazard" or cleared.has(j):
				if j==first_pending:
					first_pending += 1
				continue
			var u: float = (time-e.beat)/e.duration
			if u>1:
				cleared[j] = true
				score.arena_cleared += 1
				continue
			if time<safe_until:
				continue
			var gap: float = distance(e,u,hero)-SIZE
			if gap<=0:
				hp = maxi(0,hp-1)
				score.damage += 1
				hurt_at = time
				safe_until = time+chart.options.get("grace_beats",2.3)
				effect("miss")
				if (hp<=0 and not relaxed):
					return
			elif gap<17 and not near.has(j):
				near[j] = true
				score.grazes += 1
				graze_at = time
				effect("graze")
