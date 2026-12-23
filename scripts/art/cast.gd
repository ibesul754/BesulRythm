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
		"nori","rin":
			var chef: bool = rig=="nori"
			oval(0,-21,102,101,ink)
			oval(0,6,92,81,t.wood if chef else t.blush,7)
			if chef:
				box(0,-85,182,67,18,white,7)
				for j: int in 3:
					oval(-56+j*56,-122-(j%2)*12,51,42,white,7)
				box(0,-107,172,38,16,white)
			else:
				oval(0,-116,36,39,t.leaf,8)
				for d: int in [-1,1]:
					oval(d*78,-47,29,49,ink)
					oval(d*92,10,21,33,t.accent,7)
			box(0,-58,199,35,14,t.primary,6)
			oval(0,-59,21,21,t.accent,5)
			eyes(41,-6,state)
			if chef:
				for d: int in [-1,1]:
					oval(d*21,25,28,12,ink)
			oval(0,46,19,15 if happy else 7,ink)
		"tako":
			for j: int in 5:
				arc(-78+j*39,56+11*sin(j+sway),26,.1,PI,t.primary,29)
			oval(0,-16,94,90,t.primary,8)
			for d: int in [-1,1]:
				oval(d*36,-22,28,38,white,6)
				oval(d*34,-17-8*sway,9,16,ink)
			oval(0,31,36,24,t.blush,6)
			oval(0,31,17,12,ink)
			box(0,-78,171,27,12,white,6)
			oval(0,-78,11,11,t.primary)
		"ponta":
			for d: int in [-1,1]:
				oval(d*68,-68,37,39,ink)
				oval(d*68,-68,22,23,t.blush)
			oval(0,-6,103,84,t.wood,8)
			for d: int in [-1,1]:
				move(d*45,-5,.36*d)
				oval(0,0,46,34,t.leaf)
				oval(0,0,19,21,white)
				oval(3,1,10,14,ink)
				back()
			oval(0,36,53,32,white,6)
			oval(0,14,21,13,ink)
			arc(0,35,14,0,PI,ink,6)
			oval(0,-95,62,13,t.secondary,6)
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

# Angular helmet emblems double as the articulated head layer in duels.
func helmet(style: String,charge: float) -> void:
	if style=="brass":
		for side: int in [-1,1]:
			move(0,0,0,side,1)
			arc(78,-20,49,-1.4,1.6,t.accent,24)
			box(69,-55,28,123,6,t.primary,8)
			box(69,-114,38,14,4,t.accent,6)
			back()
		box(0,-24,160,164,32,t.accent,9)
		box(0,-13,146,110,17,ink)
		for i: int in 5:
			box(-44+i*22,41,17,65,7,t.accent,5)
		oval(0,-82,30,30,white,7)
		stroke(Vector2(0,-81),Vector2(-16+charge*33,-99),6,t.primary)
	elif style=="chase":
		cut([-112,-36,-140,-111,-47,-82,-31,-136,2,-89,110,-130,87,-52,101,-7,53,63,-6,99,-73,55],ink)
		cut([-82,-42,56,-78,20,-31,90,-59,68,37,0,83,-64,45],white)
		cut([-82,-42,-32,-30,-12,40,0,80,-65,46],t.primary)
		cut([-96,-46,0,-19,88,-55,72,1,-14,27,-86,-10],ink)
		cut([-10,48,48,22,17,56],ink)
	else:
		oval(0,-27,91,87,t.leaf,9)
		cut([-81,-30,-124,55,-48,45,0,99,46,47,124,56,85,-32],ink)
		for i: int in [-1,1]:
			move(0,0,0,i,1)
			for j: int in 3:
				cut([56+j*9,-22+j*23,92+j*9,-34+j*23,112+j*9,-7+j*23,69+j*9,1+j*23],t.primary,6)
			cut([0,-38,74,-77,139,-149,108,-61,0,-1],t.accent,7)
			cut([0,19,59,6,36,60,0,84],t.sky_detail,6)
			back()
		oval(0,-52,22,22,t.accent,6)
		oval(0,-52,12,12,ink)
		for j: int in 5:
			stroke(Vector2(-24+12*j,33),Vector2(-20+10*j,51),7,ink)
	for i: int in [-1,1]:
		move(0,-13,0,i,1)
		cut([8,8,62,-11,44,12+charge*5,15,15+charge*4],t.accent if style!="brass" else t.secondary)
		back()

func dancer(step: float,scale_body: float=1.0) -> void:
	move(0,0,.12*step,scale_body,scale_body)
	var hip: Vector2 = Vector2(-19*step,31)
	for side: int in [-1,1]:
		var knee: Vector2 = Vector2(side*47+step*31,90-16*step*side)
		var boot: Vector2 = Vector2(side*77,144-41*maxf(step*side,0))
		stroke(hip,knee,38,ink)
		stroke(knee,boot,26,ink)
		stroke(boot,boot+Vector2(side*29,-3),22,ink)
		var elbow: Vector2 = Vector2(side*94,-32-step*side*53)
		var hand: Vector2 = elbow+Vector2(side*(15+side*step*44),-66)
		stroke(Vector2(side*23,-47),elbow,28,ink)
		stroke(elbow,hand,22,ink)
		stroke(hand,hand+Vector2(side*11,-25),9,ink)
	cut([-56,-63,37,-73,42,0,52,33,hip.x-35,55,-37,-14],ink)
	oval(0,-98,34,41,ink)
	box(-8,-129,69,30,8,ink)
	stroke(Vector2(-57,-116),Vector2(54,-122),9,ink)
	stroke(Vector2(0,-97),Vector2(30,-100),8,white)
	cut([-10,-60,11,-59,4,-46,13,-7,1,7,-6,-45],t.primary)
	back()
