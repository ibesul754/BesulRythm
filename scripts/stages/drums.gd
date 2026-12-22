extends StageView

func illustrate() -> void:
	if not judge:
		return
	paint_rect(Rect2(-35,-35,1350,790),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1280,720)
	else:
		oval(640,280,231+pulse*12,231+pulse*12,t.accent)
		for i: int in 6:
			stroke(Vector2(30+i*194,141+(i*73)%183),Vector2(176+i*194,141+(i*73)%183),14,white)
		for i: int in 3:
			var y: int = 201+i*63
			var w: int = 78+34*i
			paint_rect(Rect2(640-w,y,2*w,78),t.wood_shadow)
			for j: int in 5:
				box(640+(j-2)*w*.33,y+40,14,25,3,t.accent)
			poly([Vector2(603,y-47),Vector2(677,y-47),Vector2(640+w+56,y+9),Vector2(584-w,y+9)],t.leaf,6)
		poly([Vector2(0,450),Vector2(306,411),Vector2(398,362),Vector2(900,362),Vector2(965,404),Vector2(1280,445),Vector2(1280,720),Vector2(0,720)],t.leaf)
		for d: int in [-1,1]:
			move(640,0,0,d,1)
			stroke(Vector2(526,55),Vector2(526,504),13,ink)
			for i: int in 69:
				var a: float = 99+16*sin(i*.0975+beat*1.4)
				var x: float = 526-i*3
				paint_line(Vector2(x,a),Vector2(x,a+97-absf(i-34)),t.primary,4)
			star(419,142+12*sway,24,white)
			back()
	if t.midground:
		image(t.midground,640,360,1280,720)
	for i: int in 2:
		var side: int = 1 if i==0 else -1
		move(640-side*405,0,0,side,1)
		_drummer(i)
		back()
	label("%02d  COMBO"%combo,162,57,28,white,7)
	var listening: bool = fposmod(beat,config.beats_per_bar)<config.beats_per_bar*.5
	label("Echo the drums" if beat<config.count_in else ("Listen!" if listening else "Play!"),640,63,53,white,10)
	if age<.36:
		label(result.capitalize()+"!",640,451-85*age,53,t.accent,11)
	box(640,648,1110,97,43,ink)
	label("X / LT   LEFT" if gamepad else "Z   LEFT",190,646,26,white)
	label("RIGHT   A / RT" if gamepad else "RIGHT   X",1083,646,26,white)
	arc(382,647,32,0,TAU,white,5)
	for event: Dictionary in config.events:
		var x: float = 382+(event.beat-beat)*191
		if x<303 or x>977 or event.type=="count":
			continue
		var hand: String = event.get("hand",event.type)
		var call: bool = event.type=="cue"
		var c: Color = t.accent if hand=="chord" else (t.primary if hand=="left" else t.secondary)
		oval(x,647,27,27,ink if call else c)
		arc(x,647,26,0,TAU,c,3)
		var glyph: String = "XA" if gamepad else "ZX"
		if hand!="chord":
			glyph = glyph[0 if hand=="left" else 1]
		label(glyph,x,645,24,c if call else ink)
	label("Hollow = listen     /     Solid = strike     /     Gold = both",640,562,27,white,6)
	if t.foreground:
		image(t.foreground,640,360,1280,720)

func _drummer(i: int) -> void:
	var c: Color = t.primary if i==0 else t.secondary
	var hand: String = "left" if i==0 else "right"
	var action: float = 0
	var ready: float = 0
	for e: Dictionary in config.events:
		if e.beat>beat+.58:
			break
		if e.get("hand",e.type) not in [hand,"chord"]:
			continue
		if e.beat>beat:
			ready = maxf(ready,1-(e.beat-beat)/.58)
		elif e.type=="cue" and beat-e.beat<.44:
			action = 1-(beat-e.beat)/.44
	if last_event.get("type") in [hand,"chord"]:
		action = maxf(action,hit)
	var state: String = "hit" if action>.25 else pose
	move(0,357+8*pulse+19*action,miss*.37+.03*sway,.99+.09*action,1-.11*action)
	if not override_actor(i,state,Vector2.ZERO,Vector2(292,327)):
		box(0,71,193,173,51,c,8)
		for d: int in [-1,1]:
			oval(67*d,145,58,28,ink)
			poly([Vector2(d*41,-124),Vector2(d*93,-183),Vector2(d*87,-77)],t.accent,7)
		oval(0,-47,123,104,c,9)
		oval(8,-23,99,73,white,7)
		box(0,-97,241,37,17,ink)
		star(7,-97,24,t.accent)
		for d: int in [-1,1]:
			if miss>0:
				arc(8+43*d,-41,16,0,TAU,ink,6)
				oval(8+43*d,-41,5,5,ink)
			else:
				oval(8+43*d,-37,10,17,ink)
				stroke(Vector2(8+19*d,-43),Vector2(8+62*d,-61),10,ink)
			oval(8+69*d,-10,16,9,t.blush)
		oval(9,1,20,12+14*action,ink)
		for d: int in [-1,1]:
			move(d*84,39-119*miss,-.63+d*.34+1.91*action-.58*ready+miss*5)
			line_art(Vector2.ZERO,Vector2(0,-131),21,t.wood)
			oval(0,-138,18,23,white,6)
			oval(0,0,33,33,c,7)
			back()
	back()
	move(217,408+9*action,.07*sway,1+.08*action,1-.07*action)
	if not prop("drum",0,0,263,234):
		box(0,0,249,218,70,t.wood_shadow,9)
		for j: int in 7:
			stroke(Vector2(-100+j*30,-89),Vector2(-99+j*30,89),7,ink)
		oval(-40,0,99,115,white,8)
		oval(-40,0,66,77,c,6)
		for j: int in 16:
			oval(-40+83*cos(j*PI/8),98*sin(j*PI/8),5,6,ink)
		star(-40,0,40,white,beat*.08)
	if action>0:
		arc(-40,0,128+(1-action)*73,0,TAU,Color(white,action),9)
		if result=="perfect" and last_event.get("type")=="chord":
			for j: int in 10:
				var v: Vector2 = Vector2.from_angle(j*TAU/10)*(160+40*(1-action))
				star(v.x,v.y,20*action,t.accent)
	back()
