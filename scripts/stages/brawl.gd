extends StageView

var style: String
var duel: DuelState
var motion: float
var impact: float
var warning: float
var scene_time: float
var particles: PackedVector2Array = []

func setup(stage: StageConfig,roster: Array[StageConfig]) -> void:
	super.setup(stage,roster)
	style = config.options.style
	for i: int in 64:
		particles.append(Vector2.from_angle(i*2.39996))

func illustrate() -> void:
	if not judge or not judge.duel:
		return
	duel = judge.duel
	var finishing: float = clampf((beat-duel.finish_beat)*.5,0,1)
	var slam: bool = last_event.get("type")=="clash" and hit>0
	impact = hit*(1.7 if slam else 1)+finishing
	warning = clampf(beat-duel.intent_at,0,1)*(1-smoothstep(1,1.23,beat-duel.intent_at))
	if duel.ended:
		warning = 0
	scene_time = last_event.beat if slam and age<=.01 else beat
	motion = sin(scene_time*PI)
	paint_rect(Rect2(-200,-140,1680,1000),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1450,820)
	elif style=="chase":
		_panels()
	else:
		_foundry()
	if t.midground:
		image(t.midground,640,300,1280,720)
	if impact>.1 or warning>.5:
		for i: int in 30:
			var d: Vector2 = particles[i]
			var a: Vector2 = Vector2(649,298)
			var r: float = 568-155*impact-70*warning+75*sin(i*11)
			poly([a+d*r,a+d*900+d.orthogonal()*14,a+d*960],white if i%3 else ink)
	if age<.047 and slam:
		paint_rect(Rect2(-90,-65,1460,850),Color(white,.67))
	if finishing<.91 or not duel.won:
		move(876+impact*75-98*warning,289+10*motion-275*finishing*finishing,-.08+.18*impact+finishing,1+.055*pulse,1-.037*pulse)
		if not override_actor(0,"hit" if hit>.1 else ("anticipation" if warning>.15 else "idle"),Vector2.ZERO,Vector2(495,415)):
			_boss()
		back()
	move(321+128*hit-56*miss,331+10*motion,-.11+.18*miss)
	if not override_actor(1,pose,Vector2.ZERO,Vector2(339,330)):
		_hero()
	back()
	if t.foreground:
		image(t.foreground,640,370,1290,735)
	if impact>.02 or miss>.02:
		_burst(Vector2(862,264) if duel.won else Vector2(389 if miss>.05 else 605,295),finishing)
	_hud()
	if duel.ended:
		move(640,301,-.11,1+.23*pulse,1+.23*pulse)
		ribbon(0,0,590,142,ink)
		label("K.O.!" if duel.won else "DOWN!",0,-7,128,t.accent)
		back()

func _foundry() -> void:
	stamp(style+"_forge",Rect2(-120,-85,1520,615),_factory)
	for i: int in 2:
		move(79+i*1071,216,scene_time*.13*(1-2*i))
		arc(0,0,131,0,TAU,ink,26)
		for j: int in 12:
			move(0,0,j*TAU/12)
			paint_rect(Rect2(-17,128,34,36),ink)
			paint_rect(Rect2(-9,8,18,121),ink)
			back()
		back()
	cut([-120,435,1390,377,1390,900,-120,900],t.leaf)
	for i: int in 30:
		var y: float = fposmod(i*171-scene_time*49,390)
		paint_line(Vector2((i*129)%1280,y),Vector2((i*129)%1280+8,y-22),t.accent,4)

func _panels() -> void:
	cut([-100,-70,650,-70,369,527,-100,596],t.accent)
	for i: int in 13:
		for j: int in 6:
			oval(23+i*33+j*4,146+36*j,3+j,3+j,Color(ink,.26))
	for i: int in 18:
		var y: float = fposmod(i*93+scene_time*23,501)
		paint_line(Vector2(454,y+71),Vector2(1440,y-196),t.leaf if i%2 else ink,3+i%7)
	cut([581,0,651,0,404,524,334,524],ink)
	cut([594,0,621,0,375,524,352,524],white)
	move(1056,210,.21+.09*motion)
	label("!!",0,0,233,t.primary,23)
	back()

func _boss() -> void:
	cut([-151,-25,96,-27,207,124,120,210,-137,195,-190,71],ink)
	for side: int in [-1,1]:
		move(0,0,0,side,1)
		cut([12,57,136,15,181,106,132,160,20,110],t.primary,10)
		cut([31,85,152,49,136,72,30,107],t.accent)
		var punch: float = warning if side<0 else .2
		move(186+74*punch,39+23*motion-.4*warning,-.2+.21*motion)
		if style=="brass":
			for i: int in 3:
				oval(24+i*49,-73+i*31,64,64,t.accent,9)
				oval(24+i*49,-73+i*31,46,46,ink)
				oval(24+i*49,-73+i*31,26,26,t.primary)
		else:
			for i: int in 3:
				cut([-79,10+i*34,-64,-43+i*34,63,-61+i*34,98,-7+i*34],t.primary if i%2 else t.leaf,8)
		back()
		back()
	move(-26,-55+16*warning,.04*motion,1.1,1.1)
	helmet(style,warning)
	back()
	move(-204-62*warning,85-82*warning,.35-1.25*warning+impact*.55)
	if style=="iron":
		stroke(Vector2(57,45),Vector2(-108,-66),26,ink)
		cut([-56,-51,-354,-241,-412,-311,-49,-87],white,7)
		stroke(Vector2(-104,-22),Vector2(-30,-119),17,t.accent)
		if warning>.5:
			arc(0,0,380,-2.66,-1.45,white,11)
	else:
		for j: int in 4:
			box(-72+38*j,0,45,118,17,t.primary if style=="chase" else t.accent,9)
		box(17,42,117,55,21,t.secondary,9)
	oval(0,0,33,33,ink)
	back()

func _hero() -> void:
	cut([13,-43,-246,-126,-185,-64,-282,-38,-80,-15],ink)
	cut([0,-42,-217,-110,-162,-60,-237,-42,-60,-27],t.primary)
	cut([-60,3,-171,156,26,149,81,74,52,0],ink)
	cut([-17,0,-83,135,-27,99,72,63,41,-7],t.secondary)
	oval(0,-64,83,88,ink)
	cut([-86,-79,-107,-169,-17,-139,62,-178,92,-99,53,-120,-47,-97],ink)
	cut([-42,-91,97,-77,65,-9,27,13,-28,-29],white)
	cut([-27,-74,51,-56,85,-70,62,-37,28,-38],ink)
	oval(49,-50,8,8,t.primary)
	move(119,60,1.09*hit-.24*wind)
	stroke(Vector2(-123,1),Vector2(55,-22),48,ink)
	cut([14,-29,104,-212,163,-271,43,-9],t.secondary,8)
	stroke(Vector2(16,-31),Vector2(147,-250),7,white)
	if hit>.1:
		arc(0,0,284,-1.78,.17,t.accent,18)
	oval(25,-7,39,39,ink)
	back()

func _burst(at: Vector2,u: float) -> void:
	for i: int in (64 if duel.won else 25):
		var d: Vector2 = particles[i]
		var p: Vector2 = at+d*(51+maxf(u,age)*((i%6)*115+433))
		var r: float = maxf(2,29*(impact+miss)*(1-u))
		poly([p+d*r*3,p+d.orthogonal()*r*.33,p-d*r,p-d.orthogonal()*r*.33],t.accent if i%3 else white)

func _hud() -> void:
	ribbon(560,48,1160,78,ink)
	var bars: float = 436*duel.hp/duel.maximum
	if bars>0:
		ribbon(1097-bars*.5,65,bars,18,t.primary)
	for i: int in duel.hearts:
		var w: float = 404.0/config.options.shield
		ribbon(51+i*w,64,w-3,18,t.secondary)
	label("GUARD  /  "+str(duel.hearts),171,30,24,white)
	label("ROUND  %02d"%duel.phase,553,44,34,t.accent)
	label(config.title.to_upper(),921,29,29,white)
	var decoy: bool = beat-duel.feint_at<.7
	if age<.34 or decoy:
		move(558,212-78*minf(age,.35),-.14)
		var word: String = "FEINT" if decoy else ("BREAK!" if last_event.get("type")=="clash" else "CLANG!")
		if last_event.get("type") in ["counter","hit"] and not decoy:
			word = "SLASH!"
		if result in ["miss","half"] and not decoy:
			word = "OUCH!"
		label(word,0,0,72,t.accent if not decoy else white,15)
		back()
	elif warning>.01:
		label(duel.incoming.to_upper(),554,178,49,white,10)
	paint_rect(Rect2(-113,417,1550,435),ink)
	paint_line(Vector2(0,419),Vector2(1280,419),white,5)
	for i: int in 8:
		var x: float = 234+(i-fposmod(beat,1))*224
		paint_line(Vector2(x,426),Vector2(x,526),Color(white,.21),3)
	ribbon(234,476,98,103,white)
	ribbon(234,476,86,92,ink)
	label("%02d"%combo,83,468,46,t.accent)
	label("CHAIN",83,505,19,white)
	for i: int in range(judge.cursor,judge.notes.size()):
		var n: Dictionary = judge.notes[i]
		var x: float = 234+(n.event.beat-beat)*224
		if x>1370:
			break
		if n.done:
			continue
		var kind: String = n.event.type
		var joint: bool = kind=="clash"
		var counter: bool = kind in ["counter","hit"]
		var glyph: String = ("X" if counter else "A") if gamepad else ("X" if counter else "Z")
		if kind=="hold_start":
			stroke(Vector2(x,476),Vector2(x+n.event.duration*224,476),19,t.accent)
		elif kind=="hold_end" and not judge.held.is_empty():
			stroke(Vector2(234,476),Vector2(x,476),19,t.accent)
		if joint:
			glyph = "AX" if gamepad else "ZX"
		elif kind.begins_with("hold"):
			glyph = "RT" if gamepad else "SPC"
		ribbon(x,476,82,77,t.accent if joint else (t.primary if counter else t.secondary))
		label(glyph,x,474,37,white if counter else ink,4 if counter else 0)
	if gamepad:
		label("A / LT    PARRY          X / RB / RT    COUNTER          A + X    CLASH",640,601,36,white)
		label("LT + RT    CLASH" + ("       RT    HOLD" if config.category==3 else ""),640,657,25,t.accent)
	else:
		label("Z   PARRY     X   COUNTER",255,583,33,white)
		label("Z + X   /   TAP + DOUBLE" if config.category==3 else "BOTH   /   CLASH",255,636,29,t.accent)
		for i: int in 3:
			if i==1 and config.category!=3:
				label("+",880,620,56,white)
				continue
			var center: Vector2 = HeistControls.CENTERS[i]
			var y: float = center.y+7*pads.pressure(i,Conductor.song_time_sec)
			ribbon(center.x,y,213,107,[t.secondary,white,t.primary][i])
			if config.category==3:
				label(["TAP","HOLD","DOUBLE"][i],center.x,y-12,32,ink if i<2 else white)
			else:
				label("Z" if i==0 else "X",center.x,y-12,32,ink if i<2 else white)
			label(["PARRY","SUSTAIN","COUNTER"][i],center.x,y+23,18,ink if i<2 else white)

func _factory() -> void:
	oval(474,220,231,231,t.accent)
	for i: int in 13:
		var x: float = i*121-89
		var y: float = 148+(i*79)%240
		paint_rect(Rect2(x,y,91,380),t.sky_detail)
		paint_rect(Rect2(x+7,y-100,33,125),t.sky_detail)
		for j: int in 3:
			paint_rect(Rect2(x+9+j*25,y+14,12,68),t.accent)
	for i: int in 8:
		paint_line(Vector2(i*231-390,480),Vector2(i*231-177,-30),t.leaf,28)
