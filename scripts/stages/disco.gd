extends StageView

func sky() -> void:
	for i: int in range(-1,18):
		for j: int in 8:
			if (i+j)%2==0:
				paint_rect(Rect2(81*i,j*81,81,81),Color(white,.24))
	for i: int in 4:
		arc(656,496,257+i*52+pulse*5,PI,TAU,[t.secondary,t.accent,t.primary,white][i],54)
	for x: int in [120,1160]:
		stroke(Vector2(x,-6),Vector2(x,145),7,ink)
		oval(x,177+8*sway,49,49,t.accent,6)
		box(x,144+8*sway,136,57,27,t.leaf,7)

func setting() -> void:
	box(640,488,1400,153,59,t.primary,9)
	for x: int in [159,1121]:
		actor(1,x,375+13*sway,.89,.14*sway)
		box(x,462,141,49,23,t.secondary,6)
	box(640,576,1400,151,12,t.wood,7)
	for i: int in 17:
		paint_rect(Rect2(i*80,595,80,51),white if i%2 else t.wood_shadow)

func perform() -> void:
	if procedural(0,true):
		for s: int in [-1,1]:
			for i: int in 3:
				var end: Vector2 = Vector2(640+s*(123+54*i),524-48*i+26*sway*(i%2)-54*(cue if s<0 else hit))
				line_art(Vector2(640,420),end,49,t.primary)
				oval(end.x,end.y,13,11,t.blush)
	actor(0,640,365+16*pulse,1.46,.096*sway,true)
	move(365,516,0,1,.44)
	for r: int in [174,149,125,99,67]:
		oval(0,0,r,r,ink)
		arc(0,0,r,0,TAU,t.leaf,5)
	oval(0,0,60,60,t.secondary,5)
	oval(0,0,14,14,white)
	arc(0,0,134,beat*3,beat*3+.55,white,19)
	back()
	line_art(Vector2(196,482),Vector2(284,522-43*cue),18,t.accent)
	move(918,528+28*wind-36*hit,.14*wind-.25*hit)
	line_art(Vector2(-161,-31),Vector2(-64,0),23,t.wood_shadow)
	oval(0,0,125,41,ink,6)
	oval(0,-14,124,33,t.leaf,7)
	back()
	grade_at = Vector2(640,174)
	var flip: float = clampf(age/(.43 if result=="miss" else .265),0,1)
	var falling: bool = result=="miss" and flip<1
	var x: float = 918-278*flip if falling else 918+36*sin(PI*flip)
	var y: float = 483+wind*26-242*sin(PI*flip)-(116*flip if falling else 0.0)
	move(x,y,flip*TAU,1,.41+.56*absf(sin(PI*flip)))
	if not prop("pancake",0,0,195,149):
		oval(0,0,101,83,t.wood_shadow,9)
		oval(0,-13,99,72,t.accent,6)
		oval(0,-17,67,46,t.wood)
		box(3,-20,58,35,9,white,5)
	back()
	if result=="perfect" and hit>0:
		for i: int in 10:
			star(918+155*cos(i*.63),y+97*sin(i*.63),19*hit,white)
			oval(x+119*cos(i*.63),y+94*sin(i*.63),8*hit,13*hit,t.wood_shadow)
	target = Vector2(918,446)
	source = Vector2(365,485)
