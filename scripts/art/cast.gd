class_name ParadeCast
extends Paper

# Portraits and stage actors share the same pose slots and silhouettes.
var pulse: float = 0.0
var sway: float = 0.0

func portrait(item: StageConfig, x: float, y: float, k: float, tilt: float = 0) -> void:
	var original: ThemeConfig = t
	palette(item.theme)
	var actor: CharacterConfig = item.characters[1 if item.characters[1].rig in ["robot","fox","penguin"] else 0]
	move(x,y,tilt,k,k)
	var art: Texture2D = actor.portrait if actor.portrait else actor.idle
	if art:
		var size: Vector2 = art.get_size()
		size *= 196.0/maxf(size.x,size.y)
		paint_texture_rect(art,Rect2(-size*.5,size),false,actor.tint)
	else:
		face(actor.rig,"idle")
	back()
	palette(original)

func line_art(a: Vector2,b: Vector2,width: float,c: Color) -> void:
	stroke(a,b,width+10,ink)
	stroke(a,b,width,c)

func eyes(x: float,y: float,state: String, sleepy: bool = false) -> void:
	for d: int in [-1,1]:
		move(d*x,y)
		if state=="miss":
			oval(0,0,17,21,white,4)
			oval(0,1,5,6,ink)
		elif state in ["hit","celebrate"]:
			arc(0,6,12,PI+.08,TAU-.08,ink,7)
		elif sleepy:
			arc(0,-6,13,.22,PI-.22,ink,6)
		else:
			oval(0,0,9,15,ink)
			oval(-2,-6,3,4,white)
		oval(14*d,22,15,7,t.blush)
		back()

func bow(y: float,c: Color) -> void:
	for side: int in [-1,1]:
		move(0,y,0,side,1)
		poly([Vector2(-4,0),Vector2(42,-23),Vector2(42,23)],c,5)
		back()
	oval(0,y,13,13,c,5)

func face(rig: String,state: String) -> void:
	var miss: bool = state=="miss"
	var happy: bool = state in ["hit","celebrate"]
	match rig:
		"cat","fox","bunny":
			var cat: bool = rig=="cat"
			var fox: bool = rig=="fox"
			var fur: Color = white if cat else (t.wood if fox else t.accent)
			for side: int in [-1,1]:
				move(0,0,side*(.15 if miss else .0),side,1)
				if rig=="bunny":
					line_art(Vector2(33,-41),Vector2(54,-130),44,fur)
					stroke(Vector2(33,-49),Vector2(54,-124),17,t.wood)
				else:
					var tip: Vector2 = Vector2(89,-131 if miss else -107)
					poly([Vector2(16,-59),tip,Vector2(98,-5)],t.leaf if cat and side<0 else t.wood,7)
					poly([Vector2(41,-59),tip+Vector2(-10,28),Vector2(83,-30)],t.blush)
				back()
			oval(0,0,107,83,fur,8)
			if cat:
				move(-49,-40,-.45)
				oval(0,0,42,31,t.leaf)
				back()
				oval(42,-47,36,26,t.wood)
				for s: int in [-1,1]:
					for y: int in [8,24]:
						stroke(Vector2(80*s,y),Vector2(118*s,y*1.35),4,ink)
			elif fox:
				for s: int in [-1,1]:
					move(40*s,39,-s*.31)
					oval(0,0,54,27,white)
					back()
				oval(0,42,46,36,white)
				oval(-19,-72,79,35,t.leaf,6)
				box(-1,-51,172,20,10,t.leaf,5)
				box(-6,-80,43,26,5,white,4)
				paint_polyline([Vector2(-26,-90),Vector2(-6,-77),Vector2(14,-90)],ink,3,true)
			else:
				box(0,-48,190,30,14,t.primary,5)
				oval(0,-48,22,22,white,4)
				oval(0,-48,12,12,t.primary)
			eyes(43,6,state,cat)
			if fox or rig=="bunny":
				for s: int in [-1,1]:
					stroke(Vector2(s*32,-10),Vector2(s*54,-19),7,ink)
			oval(0,22,10,7,ink)
			if happy or miss:
				oval(0,42,14,14,ink)
				oval(0,48,9,5,t.blush)
			else:
				arc(-10,29,10,0,PI,ink,5)
				arc(10,29,10,0,PI,ink,5)
		"frog":
			oval(0,0,95,59,t.secondary,7)
			for s: int in [-1,1]:
				oval(s*53,-43,39,39,t.secondary,7)
				oval(s*53,-43,29,30,white)
				oval(s*53,-43,13,18,ink)
				oval(s*53-4,-51,5,6,white)
				oval(s*66,7,13,7,t.blush)
			arc(0,-11,37,.33,PI-.33,ink,7)
		"octopus":
			for s: int in [-1,1]:
				line_art(Vector2(44*s,36),Vector2(87*s,76+pulse*14),38,t.primary)
			arc(0,-9,95,PI,TAU,ink,19)
			arc(0,-9,95,PI,TAU,t.secondary,8)
			oval(0,-4,95,91,t.primary,8)
			oval(-34,-64,23,9,t.blush)
			for s: int in [-1,1]:
				box(s*96,-9,36,77,17,t.accent,7)
				box(s*112,-10,15,53,7,t.secondary,4)
				box(s*43,-12,81,55,23,ink)
				stroke(Vector2(s*43-12,-5),Vector2(s*43+5,-26),7,white)
				stroke(Vector2(s*43+3,-5),Vector2(s*43+19,-25),4,white)
			stroke(Vector2(-80,-27),Vector2(80,-27),9,ink)
			oval(0,39,34,25,t.blush,6)
			oval(0,40,19,13 if not happy else 7,ink)
		"toast":
			box(0,14,162,135,36,t.wood,8)
			box(0,-42,196,83,40,t.wood,8)
			box(0,6,135,128,26,t.background)
			box(0,-41,166,55,24,t.background)
			eyes(34,0,state)
			arc(0,16,22,0,PI,ink,6)
		"robot":
			stroke(Vector2.ZERO,Vector2(19*sway,-111),8,ink)
			oval(19*sway,-111,15,15,t.primary,6)
			box(0,0,244,81,22,t.wood_shadow,7)
			box(0,3,202,164,43,t.primary,8)
			box(0,-7,175,112,34,t.leaf,6)
			for s: int in [-1,1]:
				oval(s*42,-10,33,33,ink)
				arc(s*42,-10,25,0,TAU,t.secondary,7)
				if miss:
					for a: float in [-1.,1.]:
						stroke(Vector2(s*42-12,-10-a*12),Vector2(s*42+12,-10+a*12),6,t.accent)
				else:
					var center: Vector2 = Vector2(s*42,-10)
					stroke(center,center+Vector2.from_angle(-1.5+s*(pulse+.35))*18,6,t.accent)
					oval(s*42,-10,6,6,white)
			for i: int in 5:
				box(-35+i*17,65,9,16,4,ink)
			box(-36,-70,55,6,3,white)
		"dust":
			for layer: int in 2:
				for i: int in 10:
					var p: Vector2 = Vector2.from_angle(TAU*i/10)*62
					oval(p.x,p.y,39-layer*7,39-layer*7,ink if layer==0 else white)
			oval(0,0,69,69,white)
			eyes(35,-3,state)
			oval(0,17,10,14,ink)
		"pigeon":
			oval(-8,0,92,86,t.sky_detail,8)
			oval(9,10,80,71,white)
			eyes(34,-10,state)
			poly([Vector2(-13,5),Vector2(82,22),Vector2(-11,46)],t.accent,6)
			stroke(Vector2(-9,25),Vector2(73,23),4,ink)
			arc(-16,9,27,1.4,2.8,ink,6)
			box(-16,-71,160,32,12,t.leaf,6)
			box(36,-56,112,14,7,t.leaf,5)
			star(-15,-71,14,t.accent)
		"drum":
			box(0,0,176,127,19,t.primary,7)
			oval(0,56,88,24,t.accent,7)
			oval(0,-53,90,30,white,7)
			eyes(34,8,state)
			arc(0,12,19,0,PI,ink,5)
		"penguin":
			oval(0,0,95,91,ink,8)
			for s: int in [-1,1]:
				oval(32*s,9,51,64,white)
			eyes(34,3,state)
			poly([Vector2(-32,26),Vector2(0,9),Vector2(32,26),Vector2(0,50)],t.accent,5)
			stroke(Vector2(-27,26),Vector2(28,26),4,ink)
			move(-19,-79,-.15)
			box(0,-28,116,81,13,t.leaf,6)
			box(0,-13,112,20,3,t.primary)
			oval(0,2,86,13,t.accent,6)
			star(0,-23,20,t.accent)
			back()
			bow(78,t.primary)
