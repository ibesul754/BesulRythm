class_name Bunny
extends Paper

var config: CharacterConfig
var leader: bool
var fur: Color
var jacket: Color
var state: String = "idle"
var wind: float = 0.0
var age: float = 10.0
var big: bool = false
var party: bool = false
var _response: String = ""
var _at: float = -INF
var _beat: float
var _bop: float

func setup(stage: StageConfig, index: int) -> void:
	palette(stage.theme)
	config = stage.characters[index]
	leader = index == 0
	fur = t.accent if leader else white
	jacket = t.primary if leader else t.secondary

func strike(result: String, time: float, accent: bool = false) -> void:
	_at = time
	_response = result
	big = accent

func animate(until: float, celebrating: bool) -> void:
	_beat = Conductor.song_beat
	_bop = pow(1.0-Conductor.beat_phase,3.0)*t.beat_pulse
	party = celebrating
	wind = smoothstep(t.windup_beats,0.0,until) if until >= 0.0 else 0.0
	age = maxf(0.0,Conductor.song_time_sec-_at-(t.hitstop_sec if big else 0.0))
	state = "celebrate" if party else ("anticipation" if wind > .02 else "idle")
	if age < t.recovery_sec and not party:
		state = _response
	queue_redraw()

func illustrate() -> void:
	var progress: float = clampf(age/maxf(.01,t.recovery_sec),0,1)
	var impact: float = 1.0-smoothstep(.16,.9,progress)
	var squash: float = (1-progress)*cos(progress*TAU)*(.36 if big else .21)
	var jump: float = -absf(sin(_beat*PI))*23.0 if party else 0.0
	var sign_x: float = 1 if leader else -1
	var spring: float = squash + .037*_bop - .058*wind
	move(0,0,0,sign_x,1)
	oval(25,6,144+_bop*6,19,Color(t.wood_shadow,.32))
	oval(210,20,101,17,Color(t.wood_shadow,.32))
	back()
	var tex: Texture2D = config.pose(state)
	move(0,jump,sign_x*(.055*impact-.041*wind),1+spring,1-spring)
	if tex:
		var size: Vector2 = tex.get_size()*config.sprite_scale
		paint_texture_rect(tex,Rect2(config.anchor_offset-Vector2(size.x/2,size.y),size),false,config.tint)
	else:
		move(0,0,0,sign_x,1)
		_body()
		move(-9*wind+5*impact,-204,.027*sin(_beat*PI)+.07*wind)
		_head()
		back()
		back()
	back()
	move(0,0,0,sign_x,1)
	if not tex:
		var angle: float = lerpf(-.87-.27*wind+.044*_bop,.13,impact)
		if state == "miss":
			angle = .29 * impact - .81*(1-impact)
		_mallet(angle,jump)
	_mortar(impact if state != "miss" else 0.0)
	back()

func _body() -> void:
	oval(-94,-58,31,31,fur,6)
	for x: float in [-60.0,60.0]:
		oval(x,-12,42,22,fur,6)
	box(0,-86,175,153,63,jacket,7)
	poly([Vector2(-79,-125),Vector2(10,-55),Vector2(77,-128),Vector2(69,-146),Vector2(9,-95),Vector2(-70,-149)],white,5)
	box(0,-52,173,29,10,ink)
	box(0,-52,163,7,3,t.accent)
	oval(-55,-85,12,12,white)
	oval(-55,-85,6,6,jacket)

func _head() -> void:
	var surprised: bool = state == "miss"
	for side: float in [-1.0,1.0]:
		move(side*39,-67,side*(.23+.04*_bop+(.61 if surprised else 0))-.09*wind)
		var length: float = 113 if leader else 133
		stroke(Vector2.ZERO,Vector2(0,-length),65,ink)
		stroke(Vector2.ZERO,Vector2(0,-length),52,fur)
		stroke(Vector2(0,-20),Vector2(0,-length+9),23,t.wood if leader else t.blush)
		back()
	# Tied hachimaki, with tails fluttering behind the cheek.
	move(-94,-34,.08*sin(_beat*PI))
	for angle: float in [-.4,.58]:
		move(0,0,angle)
		poly([Vector2.ZERO,Vector2(-49,-18),Vector2(-68,15),Vector2(-15,14)],jacket,6)
		back()
	back()
	oval(0,0,116,99,ink,5)
	oval(-4,23,117,76,ink)
	oval(0,0,112,95,fur)
	oval(-4,23,110,70,fur)
	if leader:
		oval(9,36,72,51,t.background)
	# Notched festival headband.
	poly([Vector2(-111,-37),Vector2(-89,-69),Vector2(-29,-77),Vector2(47,-76),
		Vector2(91,-65),Vector2(111,-34),Vector2(48,-44),Vector2(-41,-45)],jacket,6)
	oval(-104,-45,19,19,jacket,5)
	oval(11,-60,23,23,white,4)
	oval(11,-60,13,13,t.primary)
	for side: float in [-1.0,1.0]:
		move(11+side*45,6,0,side,1)
		oval(22,23,20,11,t.blush if not leader else t.primary.lerp(t.accent,.28))
		for dx: float in [18.,26.]:
			stroke(Vector2(dx,20),Vector2(dx-3,25),2.7,white)
		if surprised:
			oval(0,0,20,24,white,4)
			oval(-3,2,5,7,ink)
		elif state in ["hit","celebrate"]:
			arc(0,7,15,PI+.16,TAU-.16,ink,8)
		elif state == "anticipation" or leader:
			stroke(Vector2(-12,-5),Vector2(11,-15),9,ink)
			oval(-1,3,7,10,ink)
		else:
			oval(-4,0,10,16,ink)
			oval(-6,-6,3,4,white)
		back()
	if surprised:
		oval(10,38,17,26,ink)
		oval(10,50,11,9,t.blush)
		star(-111,-94,20,t.primary)
	elif state in ["hit","celebrate","good"] or (not leader and state=="idle"):
		oval(11,32,20,21,ink)
		oval(11,40,14,9,t.primary)
	else:
		arc(0,21,11,0,PI,ink,5)
		arc(22,21,11,0,PI,ink,5)
	oval(11,15,7,5,ink)
	if state == "anticipation":
		for i: int in 3:
			move(95,-107,.4+i*.42)
			stroke(Vector2(0,-16),Vector2(0,-41),8,ink)
			back()

func _mallet(angle: float, jump: float) -> void:
	move(84,-107+jump,angle)
	if t.mallet:
		image(t.mallet,48,0,238,130)
	else:
		stroke(Vector2(-65,0),Vector2(145,0),30,ink)
		stroke(Vector2(-65,0),Vector2(145,0),18,t.wood)
		box(129,0,80,131,14,t.wood,7)
		box(106,-8,12,83,6,t.background)
		box(151,0,14,111,6,t.wood_shadow)
		for y: float in [-39.,39.]:
			box(129,y,78,13,4,ink)
			box(129,y,69,5,1,t.accent)
		for y: float in [-16.,8.]:
			stroke(Vector2(128,y),Vector2(128,y+13),4,t.wood_shadow)
	oval(-44,0,28,27,fur,6)
	oval(20,0,27,26,fur,6)
	back()

func _mortar(impact: float) -> void:
	move(209,20,0,1+.075*impact,1-.13*impact-.018*_bop)
	if t.mortar:
		image(t.mortar,0,-67,186,163)
		back()
		return
	box(0,-48,154,101,24,t.wood_shadow,7)
	box(0,-49,133,89,19,t.wood)
	for x: float in [-51.,-32.,32.,51.]:
		stroke(Vector2(x,-67),Vector2(x,-21),4,t.wood_shadow)
	box(0,-48,162,30,6,jacket,6)
	oval(0,-48,27,27,white,5)
	for i: int in 5:
		var p: Vector2 = Vector2.from_angle(i*TAU/5-PI/2)*10
		oval(p.x,-48+p.y,8,8,jacket)
	oval(0,-48,6,6,t.accent)
	oval(0,-95,88,26,ink,6)
	oval(0,-95,85,22,t.wood)
	oval(0,-96,73,15,t.wood_shadow)
	var lift: float = sin(PI*impact)*24
	oval(0,-102-lift,62+9*impact,33-20*impact+lift,white,5)
	oval(-32,-111-lift,8,4,t.background)
	box(0,-86,180,24,11,t.wood,6)
	stroke(Vector2(-74,-87),Vector2(-22,-87),5,t.background)
	back()
