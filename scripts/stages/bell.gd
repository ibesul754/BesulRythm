extends StageView

func illustrate() -> void:
	paint_rect(Rect2(-140,-125,1560,980),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1400,798)
	else:
		oval(640,287,189,189,t.accent)
		for i: int in 6:
			var x: float = i*304-135
			var y: float = 206+i%3*55
			poly([Vector2(x-331,608),Vector2(x,y),Vector2(x+331,608)],t.sky_detail)
			poly([Vector2(x-75,y+92),Vector2(x,y),Vector2(x+87,y+105),Vector2(x-5,y+64)],white)
		for j: int in 12:
			var x: float = fposmod(j*137-beat*22,1620)-170
			oval(x,94+27*sin(j*6.6+beat),124,76,t.leaf)
		if cue>.6 or hit>.65:
			cut([627,131,688,131,635,219,694,209,584,338,619,248,566,252],white)
	paint_rect(Rect2(-95,538,1470,301),t.leaf)
	if t.midground:
		image(t.midground,640,343,1280,720)
	for side: int in [-1,1]:
		var hand: String = "left" if side<0 else "right"
		var power: float = hit if last_event.get("type") in [hand,"chord"] else 0
		for e: Dictionary in config.events:
			if e.beat>beat:
				break
			if e.type=="cue" and e.hand in [hand,"chord"]:
				power = maxf(power,1-(beat-e.beat)*2.6)
		var x: int = 640+side*193
		move(x,99,side*(.04*sway+.22*power))
		stroke(Vector2(0,-42),Vector2(0,73),18,ink)
		oval(0,153,107,120,t.wood_shadow,9)
		cut([-105,119,-134,296,134,296,105,119],t.wood,9)
		for j: int in 3:
			box(0,134+j*65,229+j*17,19,5,t.accent,6)
		box(0,298,297,51,22,t.accent,8)
		oval(0,200,31,31,t.wood_shadow,7)
		star(0,200,19,t.accent)
		if power>.12:
			for j: int in 6:
				star(-160+63*j,349+32*power+23*sin(j),17*power,white)
		back()
		var index: int = int(side>0)
		var px: float = 640+side*447
		box(px,472,199,175,76,t.primary if side<0 else t.secondary,8)
		actor(index,px,344+20*power,1.1,.09*sway+.19*miss,true)
		line_art(Vector2(px,461),Vector2(px-side*(96+47*power),392-49*power),27,t.wood_shadow)
		oval(px-side*(96+47*power),392-49*power,43,42,t.primary if side<0 else t.secondary,8)
	label("%02d  COMBO"%combo,144,53,29,white,7)
	label("Listen!" if fposmod(beat,4)<2 or beat<4 else "Ring!",640,70,61,white,9)
	box(640,627,1164,103,49,ink)
	label("X / LT" if gamepad else "Z",154,626,31,white)
	label("A / RT" if gamepad else "X",1126,626,31,white)
	arc(306,627,38,0,TAU,white,5)
	for e: Dictionary in config.events:
		var x: float = 306+(e.beat-beat)*196
		if x<232 or x>1038 or e.type=="count":
			continue
		var hand: String = e.get("hand",e.type)
		var c: Color = t.accent if hand=="chord" else (t.primary if hand=="left" else t.secondary)
		var text: String = "XA" if gamepad else "ZX"
		if hand!="chord":
			text = text[0 if hand=="left" else 1]
		oval(x,627,32,32,ink if e.type=="cue" else c)
		arc(x,627,31,0,TAU,c,4)
		label(text,x,624,26,c if e.type=="cue" else ink)
	label("Hollow   Listen      /      Solid   Ring      /      Gold   Both",640,545,25,white,6)
	if age<.26:
		label(result.capitalize()+"!",640,417-95*age,55,t.accent,8)
	if t.foreground:
		image(t.foreground,640,360,1280,720)
