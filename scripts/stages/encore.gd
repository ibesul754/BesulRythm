extends StageView

func sky() -> void:
	for i: int in 64:
		star((i*179)%1280,(i*107)%494,3+i%5+pulse*2,t.accent,beat*.12)
	for i: int in 4:
		var x: float = 171+i*313
		var dx: float = 275*sin(beat*.68+i*2)
		poly([Vector2(x,-10),Vector2(x+dx-171,515),Vector2(x+dx+171,515)],Color(white,.17))
	for side: int in [-1,1]:
		move(640,0,0,side,1)
		for i: int in 5:
			var x: float = 342+i*75
			oval(x,-52,79,115+i*31+8*sway,t.primary,6)
			arc(x,-61,80,.42,PI-.42,t.accent,7)
		back()

func setting() -> void:
	for i: int in 19:
		var x: float = fposmod(i*97-beat*204,1843)-161
		paint_rect(Rect2(x,342+(i*73)%103,83,278),t.leaf)
		stroke(Vector2(x,399),Vector2(x+56,399),5,t.sky_detail)
	box(640,568,1380,216,14,t.primary,8)
	box(640,462,1370,43,12,t.wood_shadow,8)
	for i: int in 27:
		oval(fposmod(i*54-34*beat,1458)-80,461,11,11,white if i%2 else t.accent,3)
	for i: int in 5:
		var x: float = 160+i*240
		box(x,563,185,149,51,t.accent,7)
		box(x,566,160,127,40,t.background,5)
		if combo>i*4 or beat>=final_beat or celebration:
			portrait(cast[i],x,576+6*sway,.48,.18*sway)
		else:
			star(x,563,22+pulse*6,t.accent)
		box(x,629,191,16,6,t.wood,4)

func perform() -> void:
	grade_at = Vector2(529,192)
	var finish: bool = beat>=final_beat or celebration
	var bowing: float = sin(clampf((beat-final_beat)*.5,0,1)*PI) if finish else 0
	actor(0,315,355-36*cue,.92,.16*sway)
	for i: int in [-1,1]:
		move(315+i*70,274,-i*(.82-.91*cue))
		line_art(Vector2.ZERO,Vector2(0,-97),12,t.wood)
		oval(0,-97,19,19,t.accent,5)
		back()
	move(837,409,-.15*bowing)
	if procedural(1,true):
		for i: int in [-1,1]:
			oval(i*51,14,47,19,t.accent,6)
		oval(0,-59,104,104,ink)
		oval(0,-55,64,83,white)
		for i: int in 3:
			oval(0,-69+i*22,6,6,ink)
		move(-71,-78,-.62*hit+.68*wind+(.56 if hold or finish else 0))
		oval(-51,-5,84,28,ink)
		move(-109,-12,-.76-.37*wind)
		if not prop("baton",0,-65,27,141):
			line_art(Vector2.ZERO,Vector2(0,-121),9,white)
			star(0,-123,23,t.accent)
		back()
		back()
		move(95,-75,-.34*sway-(.9 if finish else 0))
		oval(42,0,78,26,ink)
		back()
	actor(1,0,-150+60*bowing+9*pulse,1.04,.12*sway-.25*miss,true)
	back()
	if finish:
		for side: int in [-1,1]:
			move(640+side*609,473,side*.44)
			box(0,0,88,158,19,t.primary,8)
			for j: int in [-1,1]:
				box(0,j*62,103,25,8,t.accent,6)
			star(0,0,23,white)
			back()
	if hit>.0 or finish:
		for i: int in 54:
			var u: float = fposmod(i*.177+beat*.39,1)
			move(640+(-1 if i%2 else 1)*(617-u*(360+i%7*65)),500-(283+i%11*25)*sin(u*PI),i+u*9)
			box(0,0,10,18,2,[t.accent,white,t.primary][i%3])
			back()
	source = Vector2(315,330)
	target = Vector2(675,311)
