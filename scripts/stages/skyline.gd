extends StageView

# Integrate the speed boost in beat space, keeping the horizon continuous.
var last_beat: float = 0
var distance: float = 0

func sky() -> void:
	oval(926,316,189+5*pulse,189+5*pulse,t.accent)
	for i: int in 12:
		var x: float = fposmod(i*261-distance*.12,1570)-170
		var y: float = 114+(i*103)%278+6*sway
		stroke(Vector2(x,y),Vector2(x+161,y),26,white)
		stroke(Vector2(x+44,y-24),Vector2(x+123,y-24),33,white)
		stroke(Vector2(x-52,y+26),Vector2(x+49,y+26),9,t.sky_detail)
	for layer: int in 2:
		var tint: Color = t.wood_shadow.lerp(t.background,.35) if layer==0 else t.leaf
		for i: int in 17:
			var x: float = fposmod(i*99-distance*(.21+.31*layer),1683)-166
			var y: float = 313+layer*107+(i*97)%126
			paint_rect(Rect2(x,y,96,407),tint)
			stroke(Vector2(x+22,y),Vector2(x+22,y-32),8,tint)
			for j: int in 12:
				if (j+i)%5:
					box(x+20+(j%3)*26,y+21+floorf(j/3.)*32,13,20,2,Color(t.accent,.69))

func setting() -> void:
	for i: int in 5:
		var x: float = fposmod(i*401-distance,2005)-294
		box(x,674,363,204,6,t.wood_shadow,7)
		box(x,575,389,36,6,t.leaf,7)
		box(x,567,372,9,2,t.sky_detail)

func perform() -> void:
	if beat<last_beat:
		distance = 0
	distance += maxf(0,beat-last_beat)*(116+minf(combo*3,102))
	last_beat = beat
	for i: int in 3:
		move(212+i*107,336-i%2*93-19*sway-33*cue,.12*sway,.69 if i==0 else .54,.69 if i==0 else .54)
		if procedural(0):
			move(-81,11,-.34+sway*.58)
			oval(-37,0,70,31,white,7)
			back()
		actor(0,0,0,1)
		back()
	var leap: float = sin(clampf(age/.42,0,1)*PI)*139 if result!="miss" else 0
	var x: float = 845+wind*23-53*hit+miss*92
	var y: float = 364+wind*23+11*pulse-leap+miss*67
	move(x,y,-.06-.32*miss)
	if procedural(1,true):
		for i: int in [-1,1]:
			var foot: Vector2 = Vector2(64*i*sway,185-absf(sway)*21-miss*60)
			line_art(Vector2(0,128),foot,31,t.wood)
			box(foot.x-8,foot.y,80,35,17,t.primary,6)
		move(83,113,-.55+.18*sway)
		oval(55,0,103,42,t.wood,7)
		oval(130,0,25,30,white)
		back()
		box(0,101,153,121,42,t.leaf,7)
		box(67,115,93,73,16,t.wood_shadow,6)
		box(68,103,93,38,13,t.wood,6)
		line_art(Vector2(-36,96),Vector2(-151-43*hit,69-hit*55),35,t.wood)
		oval(-160-43*hit,67-55*hit,29,29,white,6)
		for i: int in 2:
			var points: PackedVector2Array = []
			for j: int in 23:
				points.append(Vector2(42+j*12,64+i*22+sin(beat*3-j*.45)*j*1.28-1.3*j))
			paint_polyline(points,ink,31,true)
			paint_polyline(points,t.primary,22,true)
		box(0,68,200,49,22,t.primary,6)
	actor(1,0,-22,1.12,.06*sway,true)
	back()
	# Every pigeon toss remains in flight for two beats, including overlapping triples.
	grade_at = Vector2(529,182)
	for launch: float in calls:
		if launch>beat:
			break
		if beat-launch>=2:
			continue
		var flight: float = (beat-launch)*.5
		move(392+flight*289,352+flight*65-sin(flight*PI)*115,.23*sin(flight*TAU))
		if not prop("letter",0,0,96,68):
			box(0,0,96,68,8,white,6)
			paint_polyline([Vector2(-45,-29),Vector2(0,8),Vector2(45,-29)],ink,5,true)
			oval(0,6,10,10,t.primary)
		back()
	if hit>0:
		move(x-168-43*hit,y+67-55*hit,-.35,hit,hit)
		if not prop("letter",0,0,88,56):
			box(0,0,88,56,8,white,5)
			paint_polyline([Vector2(-40,-22),Vector2(0,7),Vector2(40,-22)],ink,4,true)
		back()
	for i: int in 9:
		var a: Vector2 = Vector2(fposmod(i*286-distance*1.4,1430)-150,195+i*39)
		stroke(a,a+Vector2(86,0),4,Color(white,.73))
	if miss>0:
		for i: int in 6:
			oval(x-86-i*31,534+15*sin(i),31*miss,26*miss,white,3)
	source = Vector2(363,339)
	target = Vector2(x-148,y+40)
