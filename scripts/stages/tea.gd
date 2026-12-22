extends StageView

func sky() -> void:
	oval(856,154,89+pulse*2,89+pulse*2,t.accent)
	for i: int in 13:
		var h: float = 117+(i*71)%128
		paint_rect(Rect2(i*110-24,472-h,104,h),t.sky_detail)
		for j: int in 4:
			box(i*110+7+36*(j%2),505-h+47*floorf(j*.5),18,28,3,t.leaf if (i+j)%3 else t.accent)
	for i: int in 100:
		var x: float = (i*283)%1290
		var y: float = fposmod(i*137+beat*(126+i%4*25),510)
		stroke(Vector2(x,y),Vector2(x-6,y+17),3,Color(white,.49))
		if y>460:
			oval(x,477,6+(y-460)*.68,4,t.sky_detail,1)

func setting() -> void:
	for x: int in [35,460,888,1245]:
		box(x,237,31,537,6,t.wood_shadow,6)
	for x: int in [125,1155]:
		move(x,191+5*sway)
		stroke(Vector2(0,-210),Vector2(0,-45),7,ink)
		oval(0,0,76,76,Color(t.accent,.18))
		oval(0,0,45,54,t.accent,6)
		box(0,-40,93,24,12,t.leaf,6)
		stroke(Vector2(-22,-10),Vector2(-22,10),8,white)
		back()
	box(640,565,1370,175,4,t.wood,7)
	for i: int in 31:
		var pos: Vector2 = Vector2(i*41,502+(i*31)%136)
		stroke(pos,pos+Vector2(66,0),4,Color(t.wood_shadow,.47))

func perform() -> void:
	var breath: float = 6*sin(PI*beat)
	var sip: float = clampf(.44*wind+hit,0,1)
	if procedural(0,true):
		box(359,459,289,192,71,white,8)
		box(359,481,206,156,38,t.secondary,7)
	actor(0,365+35*sip,343+breath+18*cue-21*miss,1.46,.055*sway+.14*cue,true)
	if procedural(0,true):
		oval(478+4*sip,514-77*sip,48,32,white,6)
		oval(234,514,48,32,white,6)
	# The frog raises the lid as the spout tips down.
	move(875,456+breath,-.12*cue)
	if not prop("pot",0,0,418,230):
		arc(142,-5,71,0,TAU,ink,32)
		arc(142,-5,71,0,TAU,t.secondary,19)
		poly([Vector2(-93,46),Vector2(-180,5),Vector2(-226,-94),Vector2(-177,-86),Vector2(-125,-46),Vector2(-87,-48)],t.secondary,8)
		oval(0,0,155,116,t.secondary,9)
		oval(-6,-8,139,93,t.secondary.lerp(white,.2))
		box(0,104,160,22,10,t.leaf,6)
		for i: int in 5:
			var v: Vector2 = Vector2.from_angle(i*TAU/5)*22
			oval(v.x,v.y+22,17,17,white)
		oval(0,22,14,14,t.accent)
		oval(0,-89,105,25,t.leaf,7)
	actor(1,0,-113-30*cue,.9,0)
	move(0,-183-38*cue-16*hit,.11*sway-.29*cue)
	oval(0,0,101,19,t.secondary,7)
	oval(0,-19,23,16,t.accent,5)
	back()
	back()
	if cue>0:
		stroke(Vector2(644,366+breath+31*cue),Vector2(620,376+152*cue),11,t.accent)
	move(605-162*sip,559-115*sip,.43*sip+.66*miss)
	if not prop("cup",0,0,152,100):
		oval(0,22,90,19,white,6)
		box(0,-12,125,89,34,t.leaf,6)
		oval(0,-47,61,14,t.accent,5)
		star(0,-7,16,white)
	back()
	for i: int in 3:
		var path: PackedVector2Array = []
		for j: int in 28:
			path.append(Vector2(568-162*sip+i*29+11*sin(beat*2+j*.27+i),490-j*5-108*sip))
		paint_polyline(path,Color(white,.63-.49*sip),6,true)
	if miss>0:
		for i: int in 10:
			oval(594+(i-5)*48*(1-miss),504-sin(PI*miss)*(96+i%3*46),10,14,t.accent,3)
	target = Vector2(601-120*sip,483-58*sip)
	source = Vector2(803,332)
