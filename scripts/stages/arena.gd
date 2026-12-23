extends StageView

const FIELD: Rect2 = ArenaState.FIELD

var rays: PackedVector2Array = []

func _grid() -> void:
	for x: int in range(0,1280,39):
		paint_line(Vector2(x,109),Vector2(x,644),Color(white,.086),1)
	for y: int in range(109,650,39):
		paint_line(Vector2(0,y),Vector2(1280,y),Color(white,.086),1)
	for i: int in 430:
		var p: Vector2 = Vector2(947+i%30*12,121+floorf(i/30.)*12)
		paint_circle(p,1+i%30*.067,Color(white,.17))

func illustrate() -> void:
	if not arena:
		return
	var boss: bool = config.options.boss
	var phase: int = 0
	for boundary: float in config.options.phases:
		if beat>=boundary:
			phase += 1
	var drop: float = pow(1-fposmod(maxf(beat,0),8)/8,33)
	paint_rect(Rect2(-80,-80,1440,880),ink)
	if t.background_texture:
		image(t.background_texture,640,360,1280,720)
	else:
		stamp("grid"+white.to_html(),Rect2(0,108,1280,540),_grid)
		if config.options.has("style"):
			_emblem(config.options.style,drop)
		elif boss:
			_monolith(phase,drop)
		elif not override_actor(0,"idle",Vector2(640,373),Vector2(437,437)):
			move(640,373,-beat*.065,1+drop*.15,1+drop*.15)
			for i: int in 5:
				move(0,0,.12*i+.1*sway)
				var r: float = 227-i*38
				paint_polyline([Vector2(0,-r),Vector2(.89*r,.5*r),Vector2(-.89*r,.5*r),Vector2(0,-r)],Color(t.primary,.14+i*.04),11,true)
				back()
			back()
	if t.midground:
		image(t.midground,640,360,1280,720)
	for e: Dictionary in config.events:
		if e.type=="hazard" and beat>=e.beat-e.warn and beat<=e.beat+e.duration:
			_hazard(e)
	if drop>.08 or beat-arena.hurt_at<1:
		if rays.is_empty():
			for i: int in 32:
				rays.append(Vector2.from_angle(i*2.4))
		for i: int in 32:
			var v: Vector2 = rays[i]
			var p: Vector2 = (arena.hero if beat-arena.hurt_at<1 else Vector2(640,374))+v*(i*13+53)*(1.4-drop)
			poly([p,p+v*18,p+v.orthogonal()*5],t.primary if i%3 else t.accent)
	paint_rect(Rect2(-165,-110,1610,219),ink)
	paint_rect(Rect2(-165,643,1610,183),ink)
	paint_rect(Rect2(-165,109,220,534),ink)
	paint_rect(Rect2(1225,109,220,534),ink)
	paint_rect(FIELD,white,false,3)
	for i: int in arena.trail.size():
		_diamond(arena.trail[i],13-i*.61,Color(t.accent,.58-i*.03))
	var hero: Vector2 = arena.hero
	if not override_actor(1,"hit" if beat<arena.safe_until else "idle",hero,Vector2(34,34)):
		_diamond(hero,22,ink)
		_diamond(hero,17,white if beat>=arena.safe_until else t.accent)
		_diamond(hero,7,ink)
	arc(hero.x,hero.y,28,-PI*.5,TAU*clampf((beat-arena.dash_at)/config.options.cooldown,.01,1)-PI*.5,t.accent,3)
	if gamepad:
		# Preview the actual next dash direction, including a buffered dash.
		var d: Vector2 = arena.queued_direction if arena.queued_direction!=Vector2.ZERO else arena.direction
		var tip: Vector2 = hero+d*44
		var side: Vector2 = d.orthogonal()*8
		poly([tip,hero+d*32+side,hero+d*32-side],t.accent,2)
	if beat-arena.graze_at<1:
		label("GRAZE +",clampf(hero.x,121,1159),maxf(140,hero.y-51),24,t.accent,6)
	if beat-arena.hurt_at<.65:
		paint_rect(FIELD,t.primary,false,12)
		label("−1",hero.x,minf(610,hero.y+51),30,t.primary,6)
	label(config.title.to_upper(),212,51,41,white)
	label("PHASE  /  %02d"%phase,608,53,26,t.accent)
	if show_fps:
		label("%d FPS    /    %.1f s"%[Engine.get_frames_per_second(),Conductor.song_time_sec],952,53,27,white)
	elif gamepad:
		label("Y   /   FPS",981,53,23,white)
	for i: int in int(config.options.shield):
		var x: int = 58+i*28
		poly([Vector2(x,692),Vector2(x+10,665),Vector2(x+31,665),Vector2(x+21,692)],t.primary if i<arena.hp else t.leaf)
	label("GRAZE   %02d"%judge.grazes,1118,678,24,white)
	var ready: bool = beat>=arena.dash_at+config.options.cooldown
	var status: String = "DASH READY" if ready else "RECHARGING"
	if arena.queued_direction!=Vector2.ZERO:
		status = "DASH QUEUED"
	if gamepad:
		label("STICK / D-PAD    MOVE",430,678,24,white)
		label("A / RT / RB    "+status,795,678,26,t.accent if ready else white)
	else:
		label(config.hint if beat<8 else status,640,679,23,t.accent)
	paint_rect(Rect2(55,709,1170*clampf(Conductor.song_time_sec/config.music.get_length(),0,1),5),t.primary)
	if t.foreground:
		image(t.foreground,640,360,1280,720)

func _diamond(p: Vector2,r: float,c: Color) -> void:
	poly([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)],c)

func _monolith(phase: int,drop: float) -> void:
	move(640,375,beat*.08+phase*.46,1+.23*drop,1+.23*drop)
	if not override_actor(0,"idle",Vector2.ZERO,Vector2(310,390)):
		for i: int in range(4,0,-1):
			paint_rect(Rect2(-90-i*10,-133-i*15,180+20*i,266+30*i),Color(t.primary,.15),false,4)
		paint_rect(Rect2(-92,-148,184,296),t.leaf)
		poly([Vector2(-92,-148),Vector2(92,-148),Vector2(-92,148)],t.sky_detail)
		for i: int in 5:
			paint_rect(Rect2(-79,69+i*13,153,5),ink)
		_diamond(Vector2.ZERO,77,ink)
		_diamond(Vector2.ZERO,54+8*pulse,t.primary)
		_diamond(Vector2.ZERO,24,t.accent)
	back()

func _hazard(e: Dictionary) -> void:
	var u: float = maxf(0,(beat-e.beat)/e.duration)
	var warning: bool = beat<e.beat
	var charge: float = 1-maxf(0,e.beat-beat)/e.warn
	var c: Color = Color(t.accent,.44+.55*charge) if warning else t.primary
	var w: float = 2+charge*3 if warning else e.width
	if e.shape=="wall":
		for r: Rect2 in ArenaState.bars(e,u):
			paint_rect(r,c,not warning,4 if warning else -1)
			if warning:
				var vector: Vector2 = (FIELD.get_center()-r.get_center()).normalized()
				paint_line(r.get_center(),r.get_center()+vector*105,c,4)
		return
	var p: Vector2 = ArenaState.origin(e)
	match e.shape:
		"diamond":
			var r: float = (1-u)*850
			if warning:
				r = 551+41*(1-charge)
			var verts: PackedVector2Array = [p+Vector2(r,0),p+Vector2(0,r),p-Vector2(r,0),p-Vector2(0,r),p+Vector2(r,0)]
			paint_polyline(verts,c,w,true)
			paint_polyline(verts,white,2,true)
		"laser","saw":
			var d: Vector2 = Vector2.from_angle(ArenaState.angle(e,u))
			var length: float = 1370 if e.shape=="laser" else 435
			paint_line(p-d*length,p+d*length,c,w,true)
			if warning:
				paint_dashed_line(p-d*length,p+d*length,white,2,24)
				for side: int in [-1,1]:
					paint_line(p-d*length+side*d.orthogonal()*e.width*.5,p+d*length+side*d.orthogonal()*e.width*.5,c,1)
			elif e.shape=="saw":
				for i: int in range(-16,17):
					_diamond(p+d*26*i,15,white if i%3==0 else c)
			else:
				paint_line(p-d*length,p+d*length,white,4)
		"ring":
			paint_arc(p,maxf(1,83*(1-charge) if warning else u*900),0,TAU,144,c,w,true)
		"burst":
			for i: int in int(e.rays):
				var d: Vector2 = Vector2.from_angle(i*TAU/e.rays)
				if warning:
					paint_line(p+d*12,p+d*118,c,3)
				else:
					var bullet: Vector2 = p+d*u*1300
					_diamond(bullet,w*.65,c)
					_diamond(bullet,w*.26,white)

func _emblem(style: String,drop: float) -> void:
	if override_actor(0,"idle",Vector2(640,374),Vector2(435,435)):
		return
	move(640,374,0,1+.13*drop,1+.13*drop)
	match style:
		"vector":
			for j: int in 9:
				var x: float = fposmod(beat*59+j*166,1494)-747
				move(x,0)
				cut([-235,-327,-181,-327,46,0,-181,327,-235,327,-9,0],Color(t.primary,.19))
				back()
		"lattice":
			for i: int in 9:
				move(0,0,PI*.25+i*.12+beat*.046)
				var r: float = 60+22*i
				paint_rect(Rect2(-r,-r,2*r,2*r),Color(t.secondary if i%2 else t.primary,.15),false,7)
				back()
		"eclipse":
			for j: int in 27:
				move(0,0,TAU*j/27+beat*.08)
				cut([-13,129,44,140,0,227+35*sin(j+beat)],Color(t.primary,.45))
				back()
			oval(0,0,153,153,t.accent)
			oval(16*sin(beat*.31),-13,145,145,ink)
			arc(0,0,173,beat*.14,beat*.14+3.9,t.primary,8)
	back()
