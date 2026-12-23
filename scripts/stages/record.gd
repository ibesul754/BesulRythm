extends StageView
## The five soundtrack sleeves use the same physical touch targets.
var style: String
var chapter: Dictionary
var sparkle_dirs: PackedVector2Array = []
var paper_commands: PackedFloat32Array = []

func setup(stage: StageConfig,roster: Array[StageConfig]) -> void:
	super.setup(stage,roster)
	style = config.options.style
	for i: int in 32:
		sparkle_dirs.append(Vector2.from_angle(i*2.4))

func illustrate() -> void:
	if not judge:
		return
	chapter = config.options.phases[0]
	for section: Dictionary in config.options.phases:
		if section.beat>beat:
			break
		chapter = section
	paint_rect(Rect2(-200,-140,1680,1000),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1450,820)
	else:
		match style:
			"specialist": _channel()
			"memory": _lake()
			"toy": _playset()
	if t.midground:
		image(t.midground,640,274,1280,548)
	_lane()
	ribbon(211,47,380,63,ink)
	label(config.title.to_upper(),211,43,34,white)
	ribbon(574,47,302,56,ink)
	label(chapter.name,574,44,26,t.accent)
	label("%03d  COMBO"%combo,944,48,38,white,8)
	if result!="" and age<.35:
		move(220,316-age*69,-.11)
		var rating: String = result.to_upper()
		if result=="perfect":
			rating = {"specialist":"GROOVY!","toy":"HOP!","memory":"BRILLIANT"}[style]
		label(rating,0,0,54+int(9*hit),t.accent,10)
		back()
	if t.foreground:
		image(t.foreground,640,360,1280,720)

func _channel() -> void:
	move(644,226+7*pulse,.05*sway)
	for i: int in 4:
		var k: float = i*40
		box(0,0,989-k*2,547-k*2,116-k*.32,ink if i%2==0 else white,6)
	box(0,0,705,266,91,t.background,7)
	for i: int in 10:
		var x: float = -610+125*i
		move(x,174+46*sin(i*3+beat),.7*beat+i)
		box(0,0,68,68,5,white if i%2 else t.primary,7)
		box(0,0,33,33,2,ink)
		back()
	for i: int in [-1,1]:
		move(i*221,-1,-i*.14,i*.66,.66)
		if not override_actor(1,pose,Vector2.ZERO,Vector2(220,280)):
			dancer(-sway)
		back()
	move(0,-17-18*hit,.13*hit)
	if not override_actor(0,pose,Vector2.ZERO,Vector2(230,315)):
		dancer(sin(beat*PI)*.97)
	back()
	back()
	for i: int in 54:
		paint_line(Vector2(-90,i*8),Vector2(1380,i*8),Color(ink,.1),2)

func _lake() -> void:
	var energy: float = chapter.energy
	var start: int = commands.size()
	if canvas and not paper_commands.is_empty():
		commands.append_array(paper_commands)
	else:
		for i: int in 96:
			var p: Vector2 = Vector2((i*173)%1420-70,87+(i*163)%210)
			paint_circle(p,1+i%3,Color(white,.2+.13*(i%5)))
		for i: int in 3:
			for j: int in 12:
				var x: float = j*144-200
				var y: float = 147+i*45+58*sin(j*7.4+i*3)
				poly([Vector2(x-84,321),Vector2(x+89,y),Vector2(x+255,321)],Color(t.sky_detail,.22+i*.12))
		if canvas:
			paper_commands = commands.slice(start)
	for i: int in 5:
		var r: float = 89+(5-i)*(10+2*energy)+pulse*2
		oval(749,190,r,r,Color(white,.05))
	if not override_actor(1,pose,Vector2(749,190),Vector2(181,181)):
		oval(749,190,90,90,white)
		oval(767,175,76,77,Color(t.accent,.17))
	paint_rect(Rect2(-130,294,1540,191),t.sky_detail)
	for j: int in 44:
		var y: float = 298+(j*39)%96
		var x: float = 750+sin(j*37+beat*.85)*(69+j*3)
		stroke(Vector2(x-11,y),Vector2(x+29+j*.9,y),2+j%3,Color(t.accent if j%3 else white,.45))
	move(491+27*sin(beat*.23),276+4*sway,.045*sway)
	if not override_actor(0,pose,Vector2.ZERO,Vector2(290,184)):
		cut([-144,9,149,6,91,52,-78,52],ink,5)
		cut([-125,14,128,11,101,23,-95,24],t.primary)
		cut([-38,1,32,-148,57,2],white)
		cut([-38,1,32,-148,23,-19],t.primary)
		cut([38,-109,124,3,58,3],t.accent)
		stroke(Vector2(31,-154),Vector2(45,16),5,ink)
	back()
	for i: int in 5:
		var x: float = i*331+12*sin(i+beat*.1)
		poly([Vector2(x,-40),Vector2(x+152,-40),Vector2(x-50,371),Vector2(x-196,371)],Color(white,.054))
	for i: int in 33:
		move(fposmod(i*137+beat*24,1440)-80, fposmod(i*163+beat*15,405),beat*.75+i)
		oval(0,0,3+i%4,5+4*energy,Color(t.primary,.82))
		back()

func _playset() -> void:
	for i: int in 6:
		var x: float = fposmod(253*i-19*beat,1600)-160
		var y: float = 116+(i*149)%90
		for j: int in 2:
			box(x,y+j*8,146,34,6,t.sky_detail if j else white)
		box(x-9,y-21,85,35,5,white)
		box(x,y-46,46,20,2,white)
	for i: int in 7:
		var x: float = fposmod(i*219-48*beat,1560)-140
		var h: float = 93+(i%3)*43
		box(x,411,242,h*2,103,t.leaf,5)
		box(x-19,397,191,h*2-16,90,t.secondary)
		box(x-59,443-h,21,48,10,Color(white,.58))
	for i: int in 15:
		var x: float = fposmod(i*99-82*beat,1470)-90
		var y: float = 363-11*pulse*(i%2)
		var c: Color = t.accent if i%4==0 else t.primary
		move(x,y)
		box(0,0,96,70,4,c,6)
		paint_rect(Rect2(-42,-29,84,9),Color(white,.57))
		if i%4:
			for k: int in [-1,1]:
				paint_line(Vector2(k*14,k*27),Vector2(k*14,0),ink,4)
			paint_line(Vector2(-44,0),Vector2(44,0),ink,5)
		else:
			star(0,1,18,white)
		back()
	for i: int in 2:
		var u: float = cue if i==0 else hit
		move(436+i*373,254-82*u-24*absf(sway),u*.22,1+.1*pulse,1-.1*pulse)
		if not override_actor(i,pose if i else _state(false),Vector2.ZERO,Vector2(132,131)):
			for side: int in [-1,1]:
				box(side*39,54,54,29,11,ink)
				box(side*32,-52,22,34,5,white,5)
			box(0,0,118,99,21,t.accent if i else t.primary,8)
			box(0,-2,97,61,14,white,5)
			for side: int in [-1,1]:
				box(side*25,-4,14,30 if u<.5 else 8,6,ink)
			if u>.1:
				star(63,-65,22,white,u)
		back()
	label("COPY!" if fposmod(beat,8)>=4 else "WATCH!",637,178,36,white,9)

func _lane() -> void:
	var speed: float = 1040/config.options.approach
	var target_x: int = 199
	paint_rect(Rect2(-157,392,1610,445),ink)
	paint_rect(Rect2(-110,391,1500,7),t.accent)
	paint_rect(Rect2(-110,526,1500,4),white)
	for i: int in 6:
		var step: float = target_x+(i-fposmod(beat,1))*speed
		paint_line(Vector2(step,399),Vector2(step,523),Color(white,.22),3)
	for i: int in range(judge.cursor,judge.notes.size()):
		var n: Dictionary = judge.notes[i]
		var e: Dictionary = n.event
		var x: float = target_x+(e.beat-beat)*speed
		if x>1380:
			break
		if n.done:
			continue
		if e.type=="hold_start" or (e.type=="hold_end" and not judge.held.is_empty()):
			var last: float = target_x+(e.get("until",e.beat)-beat)*speed
			var first: float = target_x if e.type=="hold_end" else x
			stroke(Vector2(first,460),Vector2(last,460),36,t.primary)
			stroke(Vector2(first,460),Vector2(last,460),7,white)
		if e.type=="hold_end":
			oval(x,460,19,30,t.accent,5)
			continue
		var both: bool = e.type=="chord"
		var pair: bool = e.get("gesture")=="double"
		var radius: float = 43 if both else 36
		if style=="toy":
			box(x,460,radius*2,72,9,t.accent if both else white,5)
		elif style=="memory":
			move(x,460,.785)
			box(0,0,59,59,11,t.accent if both else white,5)
			back()
		else:
			oval(x,460,radius,radius,t.accent if both else white,4)
			arc(x,460,radius-7,0,TAU,ink,2)
		var glyph: String = "A" if gamepad else "TAP"
		if both:
			glyph = "AX" if gamepad else "ZX"
		elif pair:
			glyph = "X" if gamepad else "x2"
		elif e.type=="hold_start":
			glyph = "RT" if gamepad else "HOLD"
		label(glyph,x,458,30 if gamepad or glyph.length()<3 else 17,ink)
	arc(target_x,460,51+hit*5,0,TAU,t.accent,7)
	if hit>0:
		for i: int in 17:
			var p: Vector2 = Vector2(target_x,460)+sparkle_dirs[i]*(69+age*330)
			star(p.x,p.y,2+hit*10,t.accent if i%2 else white,age)
	if gamepad:
		label("A   TAP       RT   HOLD       X   DOUBLE       LT + RT   CHORD",640,609,38,white)
		label("STRIKE ON THE RING",640,666,23,t.accent)
	else:
		label("Z / X   TAP      SPACE   HOLD",259,592,25,white)
		label("Z + X   /   TAP + DOUBLE",259,641,24,t.accent)
		for i: int in 3:
			var p: Vector2 = HeistControls.CENTERS[i]
			var force: float = pads.pressure(i,Conductor.song_time_sec)
			var c: Color = t.accent if force>.1 else white
			move(p.x,p.y+7*force,0,1,1-.1*force)
			if style=="specialist":
				ribbon(0,0,211,103,c)
			else:
				box(0,0,218,107,12 if style=="toy" else 53,c)
			label(["TAP","HOLD","DOUBLE"][i],0,-4,29,ink)
			if i==1 and hold:
				var progress: float = 1-(judge.held.event.beat-beat)/judge.held.event.duration
				paint_rect(Rect2(-79,23,158*clampf(progress,0,1),8),t.primary)
			back()
