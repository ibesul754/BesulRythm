class_name SaberArt
extends RefCounted

static func diamond(p: Paper,x: float,y: float,r: float,c: Color) -> void:
	p.cut([x,y-r,x+r*.64,y,x,y+r,x-r*.64,y],c)

static func rotor(p: Paper,scale: float,turn: float) -> void:
	p.move(0,0,turn,scale,scale)
	for i: int in 3:
		p.move(0,0,i*TAU/3)
		p.cut([-7,9,-20,-58,-5,-104,20,-89,6,9],p.ink)
		p.cut([-10,-67,-5,-85,13,-77,10,-62],p.t.primary)
		p.back()
	p.oval(0,0,19,19,p.t.accent,5)
	p.oval(0,0,6,6,p.white)
	p.back()

static func dial(p: Paper,r: float,turn: float) -> void:
	p.move(0,0,turn,r/100,r/100)
	p.oval(0,0,100,100,p.t.secondary,4)
	p.oval(0,0,93,93,p.ink)
	for i: int in 24:
		p.move(0,0,i*TAU/24)
		p.cut([-10,-92,10,-92,7,-68,-7,-68],p.t.primary if i%2 else p.ink)
		diamond(p,0,-80,5,p.white if i%3 else p.t.secondary)
		p.back()
	p.oval(0,0,66,66,p.ink)
	p.arc(0,0,66,0,TAU,p.t.secondary,3)
	p.arc(0,0,60,0,TAU,p.t.secondary,1)
	p.back()

static func cover(p: Paper,style: String,beat: float,pulse: float) -> void:
	p.move(0,7,-.07,1+pulse*.04,1+pulse*.04)
	match style:
		"verdict":
			p.cut([-117,-70,89,-70,-9,95,-117,95],p.white)
			for i: int in 5:
				p.cut([-108+i*18,-67,-97+i*18,-67,-115+i*18,-28,-126+i*18,-28],p.ink)
			p.cut([-27,48,82,-98,35,-7,74,-15,-49,98,4,27],p.t.primary,4)
			p.arc(1,-5,65,0,TAU,p.t.primary,5)
		"rotor":
			p.oval(0,0,87,87,p.white)
			p.arc(0,0,87,0,TAU,p.t.accent,12)
			rotor(p,.92,beat*.51)
		"street":
			p.oval(0,-5,87,87,p.t.secondary)
			for i: int in 12:
				var y: float = 26+sin(i*3)*19
				p.paint_rect(Rect2(i*16-96,y,17,85-y),p.ink)
			p.cut([-48,-14,48,-14,67,62,-64,62],p.ink)
			p.cut([-36,-7,36,-7,44,17,-43,17],p.t.primary)
			for side: int in [-1,1]:
				p.oval(39*side,38,13,9,p.white)
				p.stroke(Vector2(40*side,41),Vector2(96*side,82),5,p.t.secondary)
		"velvet":
			dial(p,91,beat*.16)
			diamond(p,0,0,50,p.t.secondary)
			diamond(p,0,0,37,p.t.primary)
			p.star(-9,-12,18,p.white,beat*.4)
	p.back()
