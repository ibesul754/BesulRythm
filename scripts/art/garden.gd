class_name Garden
extends Paper

var lanterns: bool = true
var energy: bool = false
var beat: float = 0.0
var pulse: float = 0.0
var sway: float = 0.0

func illustrate() -> void:
	beat = Conductor.song_beat
	pulse = pow(1.0-Conductor.beat_phase, 4.0)*t.beat_pulse
	sway = sin(beat*PI)*t.beat_pulse
	paint_rect(Rect2(-40,-40,1360,800),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1310+pulse*10,740+pulse*6)
	else:
		_sky()
	if t.midground:
		image(t.midground,640,360-pulse*4,1280,720)
	else:
		_hills()
	if t.foreground:
		image(t.foreground,640,360+pulse*3,1280,720)
	else:
		_deck()

func _sky() -> void:
	move(640,397,sway*.008)
	for i: int in 26:
		var a: float = i*TAU/26
		poly([Vector2.ZERO,Vector2.from_angle(a)*980,Vector2.from_angle(a+.111)*980],
			t.sky_detail.lerp(t.accent,.24 if energy else .0))
	back()
	oval(640,340,164+pulse*10,164+pulse*10,t.primary.lerp(t.accent,.28))
	for side: float in [-1.0,1.0]:
		move(640,0,0,side,1)
		for i: int in 3:
			move(260+150*i + 7*sway, 299-83*i+4*pulse,0,.73+i*.21,.73+i*.21)
			stroke(Vector2(-100,0),Vector2(107,0),24,white)
			stroke(Vector2(-54,-24),Vector2(63,-24),24,white)
			stroke(Vector2(-79,23),Vector2(15,23),11,white)
			stroke(Vector2(40,23),Vector2(65,23),11,white)
			back()
		if lanterns:
			_lantern(582,64,1.02)
			_lantern(487,20,.69)
		for i: int in 4:
			star(248+i*95,55+(i%3)*70,9+3*pulse,t.primary if i%2 else t.leaf,sway*.18)
		back()

func _lantern(x: float,y: float,k: float) -> void:
	move(x,y+3*pulse,sway*.05,k,k)
	stroke(Vector2(0,-120),Vector2(0,-35),5,ink)
	stroke(Vector2(0,36),Vector2(0,70),4,ink)
	box(0,65,11,21,4,t.primary,2)
	box(0,0,49,101,9,ink)
	box(0,0,73,89,31,t.primary,5)
	for i: int in range(-2,3):
		stroke(Vector2(-31,i*12),Vector2(31,i*12),2,t.wood_shadow)
	stroke(Vector2(-20,-22),Vector2(-20,10),6,t.blush)
	oval(0,0,13,13,t.background)
	oval(0,0,7,7,t.primary)
	back()

func _hills() -> void:
	move(640,390+pulse*4)
	poly([Vector2(-370,125),Vector2(-55,-109),Vector2(46,-109),Vector2(355,125)],t.secondary)
	poly([Vector2(-55,-109),Vector2(46,-109),Vector2(355,125),Vector2(120,125)],t.leaf.lerp(t.secondary,.43))
	poly([Vector2(-55,-109),Vector2(46,-109),Vector2(141,-37),Vector2(67,-57),
		Vector2(45,-27),Vector2(-8,-57),Vector2(-45,-21),Vector2(-65,-54),Vector2(-144,-43)],white)
	back()
	for side: float in [-1.0,1.0]:
		move(640,0,0,side,1)
		for i: int in range(5,0,-1):
			var x: float = i*138-55
			var y: float = 561-26*i + 5*pulse
			oval(x,y,147,119,t.secondary.lerp(t.leaf, .17*(5-i)))
			for j: int in 3:
				arc(x,y-27,27+11*j,PI,TAU,Color(white,.25),4)
		back()

func _deck() -> void:
	move(0,4*pulse)
	paint_rect(Rect2(-30,497,1340,280),t.wood)
	paint_rect(Rect2(-30,504,1340,144),t.accent.lerp(t.background,.56))
	for i: int in range(-5,6):
		paint_line(Vector2(640+i*141,504),Vector2(640+i*184,650),Color(t.wood_shadow,.26),3,true)
	for i: int in 23:
		var x: float = i*58
		var y: float = 514+(i*73)%126
		stroke(Vector2(x,y),Vector2(x+35+(i*19)%38,y),4,Color(t.wood,.56))
	paint_rect(Rect2(-30,648,1340,110),t.leaf)
	paint_rect(Rect2(-30,646,1340,8),ink)
	paint_rect(Rect2(-30,654,1340,6),t.secondary)
	for row: int in 2:
		for i: int in range(-1,18):
			var x: float = i*80+row*40
			oval(x,709+row*27,40,40,t.leaf)
			for r: int in [12,23,34]:
				arc(x,709+row*27,r,PI,TAU,Color(t.secondary,.65),4)
	back()
