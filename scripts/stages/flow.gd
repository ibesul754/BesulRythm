extends StageView

var fibers: PackedVector2Array = []

func setup(stage: StageConfig,roster: Array[StageConfig]) -> void:
	super.setup(stage,roster)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 771
	for i: int in (540 if canvas else 4800):
		var p: Vector2 = Vector2(rng.randf()*1280,rng.randf()*720)
		fibers.append(p)
		fibers.append(p+Vector2(rng.randf_range(1,11),rng.randf_range(-2,2)))

func illustrate() -> void:
	if not judge:
		return
	paint_rect(Rect2(-30,-30,1340,780),t.background)
	if t.background_texture:
		image(t.background_texture,640,360,1280,720)
	else:
		_landscape()
	paint_multiline(fibers,Color(ink,.067),.85)
	if combo>=t.energy_combo:
		for i: int in 78:
			var d: Vector2 = Vector2.from_angle(i*2.4)
			var p: Vector2 = Vector2(640,360)+d*Vector2(690,403)
			poly([p-d.orthogonal()*2,p+d.orthogonal()*2,p-d*(35+87*absf(sin(i*71))+pulse*41)],Color(ink,.35))
	if t.midground:
		image(t.midground,640,360,1280,720)
	var next: Vector2 = Vector2.INF
	for i: int in range(judge.notes.size()-1,-1,-1):
		var note: Dictionary = judge.notes[i]
		var e: Dictionary = note.event
		if note.done or e.beat-beat>config.options.approach:
			continue
		var center: Vector2 = ArcadeChart.point(e)
		if next.is_finite():
			paint_dashed_line(ArcadeChart.curve(e,1) if e.type=="slider" else center,next,Color(ink,.38),2,12)
		next = center
		var closing: float = clampf((e.beat-beat)/config.options.approach,0,1)
		if e.type=="slider":
			var path: PackedVector2Array = []
			for j: int in 49:
				path.append(ArcadeChart.curve(e,j/48.0))
			paint_polyline(path,Color(ink,.85),judge.radius*1.57,true)
			paint_polyline(path,t.background,judge.radius*1.41,true)
			for j: int in 48:
				paint_line(path[j],path[j+1],Color(t.secondary,.83),7+24*sin(PI*j/48.),true)
			brush(path[-1],26,ink)
			if beat>=e.beat:
				center = ArcadeChart.curve(e,(beat-e.beat)/e.duration)
		if e.type=="twin":
			var twin: Vector2 = ArcadeChart.point(e,true)
			paint_line(center,twin,t.primary,6)
			seal(twin,"A" if gamepad else "X",closing,t.primary)
		seal(center,("X" if gamepad else "Z") if e.type=="twin" else str(i%8+1),closing,t.primary if e.type=="twin" else t.secondary)
		if e.type=="slider" and not judge.slider.is_empty() and judge.slider.event==e:
			brush(center,judge.radius*1.32,t.primary)
	if age<t.feedback_sec and not last_event.is_empty():
		var p: Vector2 = ArcadeChart.point(last_event)
		if last_event.type=="slider":
			p = ArcadeChart.curve(last_event,1)
		var u: float = age/t.feedback_sec
		var color: Color = t.secondary if result in ["perfect","good"] else t.primary
		for i: int in 22:
			var v: Vector2 = p+Vector2.from_angle(i*2.4)*sqrt(u)*(56+i*4)
			paint_circle(v,(1-u)*(3+i%8),color)
		move(p.x,p.y-46*u,-.16)
		paint_rect(Rect2(-72,-26,144,52),t.background)
		paint_rect(Rect2(-72,-26,144,52),color,false,5)
		label(result.to_upper(),0,-3,23,color)
		back()
	if t.foreground:
		image(t.foreground,640,360,1280,720)
	stroke(Vector2(48,36),Vector2(48,89),21,t.primary)
	label(config.title,262,56,34,ink)
	label("%02d hit streak"%combo,680,56,24,ink)
	var advice: String = "Hold and trace the moving seal" if config.options.get("landscape")=="river" else "Trace the line     /     Z + X on pairs"
	if gamepad:
		pad_legend(["Stick","Aim","A / X","Tap or hold","X + A","Pairs"],681)
	else:
		label(config.hint if beat<8 else advice,640,680,21,ink,6,t.background)
	paint_line(Vector2(76,710),Vector2(76+1128*clampf(Conductor.song_time_sec/config.music.get_length(),0,1),710),t.primary,5)
	if aim.is_finite():
		oval(aim.x,aim.y,7,7,t.primary,2)
		arc(aim.x,aim.y,15,0,TAU,ink,2)

func seal(p: Vector2,s: String,u: float,color: Color) -> void:
	var radius: float = judge.radius
	if not override_actor(1,"idle",p,Vector2.ONE*radius*2):
		oval(p.x,p.y,radius,radius,t.background)
		brush(p,radius,ink)
		brush(p,radius*.82,color)
	label(s,p.x,p.y-4,34,ink)
	arc(p.x,p.y,radius*(1+1.55*u),0,TAU,color,4)

func brush(p: Vector2,r: float,c: Color) -> void:
	if canvas:
		arc(p.x,p.y,r,.05,TAU*.45,c,3)
		arc(p.x,p.y,r,TAU*.44,TAU*.86,c,7)
		arc(p.x,p.y,r-1,TAU*.76,TAU,c,3)
		return
	for j: int in 54:
		var a: float = TAU*j/54
		var v: Vector2 = p+Vector2.from_angle(a)*(r+sin(j*16)*1.15)
		paint_line(v,p+Vector2.from_angle(a+.13)*r,c,2+6*pow(sin(a*.5),2),true)
		if j%3==0:
			paint_line(v+Vector2(1,4),v+Vector2(3,7),Color(c,.6),1)

func _landscape() -> void:
	if config.options.get("landscape")=="coast":
		_coast()
		return
	oval(1004,211,115+pulse*5,115+pulse*5,Color(t.primary,.69))
	for layer: int in 3:
		for i: int in 7:
			var x: float = i*263+layer*41
			var top: float = 207+layer*106+96*sin(i*5.4+layer)
			var c: Color = Color(ink,.055+layer*.026)
			var ridge: PackedVector2Array = []
			for j: int in 61:
				var u: float = j/60.0
				var y: float = lerpf(top,630.0,pow(absf(u*2-1),1.28))
				ridge.append(Vector2(x-237+j*9,y+11*sin(j*.51+i)+4*cos(j*.83)))
			ridge.append(Vector2(x+303,670))
			ridge.append(Vector2(x-237,670))
			poly(ridge,c)
			for j: int in 15:
				paint_line(Vector2(x+21-j*4,top+j*5),Vector2(x-42-j*9,top+92+j*12),c,1.5,true)
	paint_rect(Rect2(0,575,1280,145),t.background)
	for i: int in 138:
		var p: Vector2 = Vector2(fposmod(i*381+beat*3,1380)-100,575+(i*23)%141)
		paint_line(p,p+Vector2(39+i%56,0),Color(t.secondary,.17),1+i%2)
	for i: int in 2:
		move(976+148*i,614+32*i+4*sway,1.05+i*.44)
		if not override_actor(0,pose,Vector2.ZERO,Vector2(52,109)):
			oval(0,0,14,34,t.secondary)
			oval(0,-16,13,13,t.primary)
			poly([Vector2(0,22),Vector2(-16,55),Vector2(15,50)],t.secondary)
			oval(8,-18,3,4,ink)
			arc(0,0,45+pulse*9,2.2,6,Color(t.secondary,.41),2)
		back()
	for i: int in 3:
		move(25+i*38,741,-.25+i*.18)
		for j: int in 6:
			var p: Vector2 = Vector2(0,-j*114)
			stroke(p,p-Vector2(0,102),13-i*2,Color(ink,.8))
			for side: int in [-1,1]:
				poly([p,p+Vector2(53*side,-47),p+Vector2(103*side,-54+sway*6),p+Vector2(64*side,-21)],Color(ink,.75))
		back()

func _coast() -> void:
	oval(242,265,166+pulse*4,166+pulse*4,Color(t.primary,.78))
	for i: int in 9:
		var p: Vector2 = Vector2(33+i*31,310+i*13)
		paint_line(p,p+Vector2(400,0),t.background,3+i*2)
	for layer: int in 4:
		var points: PackedVector2Array = []
		for i: int in 137:
			var x: float = i*10
			var y: float = 412+layer*67+28*sin(i*.081+beat*.22+layer)+18*cos(i*.21+layer)
			points.append(Vector2(x,y))
		paint_polyline(points,Color(t.secondary,.46),7,true)
		for j: int in 12:
			for i: int in points.size():
				points[i].y += 6+sin(i*.235+layer)
			paint_polyline(points,Color(ink,.17),2,true)
	for i: int in 3:
		move(855+i*139+9*sway,165+sin(i*2)*62,-.21+i*.08,.88-i*.11,.88-i*.11)
		if not override_actor(0,pose,Vector2.ZERO,Vector2(183,115)):
			var wing: float = 78+21*sway
			poly([Vector2(-113,-30),Vector2(-9,7),Vector2(97,-wing),Vector2(15,40),Vector2(-17,29)],ink)
			poly([Vector2(-9,7),Vector2(97,-wing),Vector2(2,28)],t.sky_detail)
			stroke(Vector2(4,27),Vector2(-59,4),8,ink)
			oval(-61,4,9,6,t.primary)
			poly([Vector2(-66,1),Vector2(-107,4),Vector2(-66,7)],ink)
		back()
