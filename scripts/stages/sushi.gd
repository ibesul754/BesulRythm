extends StageView

func sky() -> void:
	for i: int in 22:
		paint_rect(Rect2(i*66-70,-80,7,587),t.sky_detail)
	paint_rect(Rect2(-95,-60,1470,187),t.leaf)
	for i: int in 10:
		move(i*144-8,97,.03*sway)
		box(0,0,142,146,11,t.leaf,5)
		oval(0,15,32,22,white)
		cut([18,14,47,-7,47,35],white)
		oval(-12,11,4,4,ink)
		back()
	for i: int in [-1,1]:
		move(640+i*540,193,.12*sway)
		box(0,0,102,169,46,t.primary,7)
		for j: int in 7:
			paint_line(Vector2(-44,-57+19*j),Vector2(44,-57+19*j),ink,3)
		box(0,-83,68,24,6,ink)
		box(0,83,68,24,6,ink)
		back()

func perform() -> void:
	for i: int in 2:
		var x: float = 366+i*539
		var a: float = cue if i==0 else hit
		box(x,462,282,226,101,white if not i else t.primary,9)
		actor(i,x,357+24*a,1.31,.05*sway+miss*.27*i,i==1)
		line_art(Vector2(x-66,449),Vector2(x-141,478-22*a),44,t.wood if not i else t.primary)
		move(x+115,443-87*(prepare if not i else wind)+35*a,.37+.42*a)
		box(0,0,119,32,9,t.leaf,6)
		box(-120,13,136,74,10,white,7)
		paint_line(Vector2(-181,31),Vector2(-68,31),t.secondary,8)
		oval(16,0,29,30,t.wood if not i else t.primary,6)
		back()
		move(x,511-152*a,a*3)
		_roll()
		back()
	box(640,560,1510,72,10,t.wood,8)
	paint_rect(Rect2(-114,584,1550,266),t.leaf)
	for i: int in 9:
		var x: float = fposmod(i*198-beat*61,1782)-246
		oval(x,640,86,19,white,6)
		move(x,608-5*pulse,0,.74,.74)
		_roll()
		back()
	for j: int in mini(combo/2,5):
		move(640,508-j*49-9*pulse,.06*sin(j+beat))
		_roll()
		back()

func _roll() -> void:
	box(0,0,110,55,22,white,5)
	box(0,-17,125,36,14,t.primary,6)
	for j: int in 4:
		stroke(Vector2(-46+25*j,-28),Vector2(-32+25*j,-10),5,t.blush)
	box(0,-3,26,58,2,ink)
