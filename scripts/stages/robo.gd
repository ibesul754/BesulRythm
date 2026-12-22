extends StageView

func gear(x: float,y: float,k: float,speed: float) -> void:
	move(x,y,beat*speed,k,k)
	for i: int in 10:
		move(0,0,i*TAU/10)
		box(0,-95,32,42,6,t.sky_detail)
		back()
	oval(0,0,96,96,t.sky_detail)
	oval(0,0,64,64,t.background)
	for i: int in 5:
		stroke(Vector2.ZERO,Vector2.from_angle(i*TAU/5)*67,21,t.sky_detail)
	oval(0,0,28,28,t.sky_detail)
	oval(0,0,13,13,t.background)
	back()

func sky() -> void:
	for x: int in range(30,1280,78):
		for y: int in range(30,491,78):
			oval(x,y,4,4,t.sky_detail)
	gear(132,259,1.22,.34)
	gear(325,173,.73,-.55)
	gear(1100,254,1.6,-.28)
	gear(877,146,.77,.59)
	box(640,477,1390,54,2,t.leaf,7)
	for i: int in 29:
		box(i*46,476,21,14 if i%4 else 31,6,t.accent if i%4==floori(beat)%4 else t.wood_shadow)

func setting() -> void:
	paint_rect(Rect2(-20,505,1320,250),t.wood)
	for i: int in range(-5,6):
		paint_line(Vector2(640+i*143,505),Vector2(640+i*202,730),t.wood_shadow,4,true)
	for y: int in [575,634]:
		paint_line(Vector2(-20,y),Vector2(1310,y),t.wood_shadow,4,true)

func perform() -> void:
	var push: float = hit*151
	var spring: float = 22*sin(age*39)*hit if age<1 else 0
	var lean: float = 42 if hold else 20*wind
	var x: float = 832+lean-push*.38
	var y: float = 333+9*pulse+spring
	oval(804,589,220,20,Color(t.leaf,.31))
	if procedural(1,true):
		for side: int in [-1,1]:
			oval(x+side*67,546,46,46,t.leaf,7)
			oval(x+side*67,546,26,26,white,5)
			arc(x+side*67,546,17,beat*2,beat*2+3,t.primary,8)
		move(x+125,419,.12*sway)
		line_art(Vector2.ZERO,Vector2(141,0),26,t.accent)
		move(138,0,beat*(4.7 if hold else .29))
		for i: int in [-1,1]:
			oval(0,i*39,35,40,t.accent,7)
			oval(0,i*39,15,18,t.background,5)
		back()
		back()
		box(x,464,217,153,34,t.wood_shadow,8)
		box(x,471,154,68,12,t.leaf,5)
		for i: int in 5:
			box(x-54+i*27,471,18,43,6,t.accent if hold or i<2 else t.secondary)
	actor(1,x,y,1.34,.04*sway-.18*hit+.28*miss,true)
	var dust_x: float = 309-170*hit+29*sway
	oval(dust_x,581,116,13,Color(t.leaf,.25))
	actor(0,dust_x,487-109*cue-54*prepare-66*hit,.91,.28*sway-2*hit)
	actor(0,dust_x-117,538-62*cue,.43,-.3*sway)
	var broom: float = 491+lean*2-push
	if procedural(1,true):
		line_art(Vector2(broom,548),Vector2(x-67,422),24,t.accent)
		oval(x-108,428,37,37,t.primary,7)
	move(broom,546,-.08-.21*hit)
	if not prop("broom",0,0,174,101):
		poly([Vector2(-66,-4),Vector2(66,-4),Vector2(86,42),Vector2(-92,42)],t.accent,6)
		for i: int in range(-3,4):
			stroke(Vector2(i*20,8),Vector2(i*22,37),4,t.wood_shadow)
		box(0,-14,163,40,12,t.primary,7)
	back()
	if miss>0:
		for i: int in 6:
			move(x+cos(i)*185,y+sin(i)*144-74*(1-miss),miss*6)
			box(0,0,15,27,3,t.wood,4)
			box(0,-12,24,12,4,t.leaf,3)
			back()
	target = Vector2(broom,522)
	source = Vector2(dust_x,416)
